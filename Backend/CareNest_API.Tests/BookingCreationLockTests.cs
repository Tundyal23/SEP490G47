using CareNest_API.Data;
using CareNest_API.DTOs.Booking;
using CareNest_API.DTOs.Communication;
using CareNest_API.Models;
using CareNest_API.Repositories;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Tests;

public class BookingCreationLockTests
{
    [Fact]
    public async Task ApplicationBookingRechecksForAnExistingBookingInsideTheLock()
    {
        var familyUserId = Guid.NewGuid();
        var careRequestId = Guid.NewGuid();
        var applicationId = Guid.NewGuid();
        var insideLock = false;
        var checkedInsideLock = false;
        var repository = Proxy<IBookingRepository>.Make((method, args) => method.Name switch
        {
            "WithFamilyBookingLockAsync" => LockedOperation(args!),
            "GetFamilyProfileAsync" => Task.FromResult<FamilyProfile?>(new FamilyProfile { UserId = familyUserId }),
            "GetApprovedApplicationForFamilyAsync" => Task.FromResult<CareApplication?>(new CareApplication
            {
                Id = applicationId,
                CareRequestId = careRequestId,
                CareRequest = new CareRequest { Id = careRequestId }
            }),
            "HasActiveBookingForCareRequestAsync" => AlreadyBooked(),
            _ => throw new Exception(method.Name)
        });
        async Task<BookingRecord> LockedOperation(object?[] args)
        {
            Assert.Equal(familyUserId, args[0]);
            insideLock = true;
            try { return await ((Func<Task<BookingRecord>>)args[1]!)(); }
            finally { insideLock = false; }
        }
        Task<bool> AlreadyBooked()
        {
            checkedInsideLock = insideLock;
            return Task.FromResult(true);
        }

        var service = new BookingService(repository, null!, null!, null!, null!);
        await Assert.ThrowsAsync<InvalidOperationException>(() => service.CreateAsync(familyUserId, new CreateBookingRequest
        {
            CareApplicationId = applicationId
        }));
        Assert.True(checkedInsideLock);
    }

    [Fact]
    public async Task DirectHireRechecksTheFamilyCaregiverPairInsideTheLock()
    {
        var familyUserId = Guid.NewGuid();
        var caregiverProfileId = Guid.NewGuid();
        var elderId = Guid.NewGuid();
        var insideLock = false;
        var checkedInsideLock = false;
        var repository = Proxy<IBookingRepository>.Make((method, args) => method.Name switch
        {
            "WithFamilyBookingLockAsync" => LockedOperation(args!),
            "GetFamilyProfileAsync" => Task.FromResult<FamilyProfile?>(new FamilyProfile
            {
                Id = Guid.NewGuid(), UserId = familyUserId
            }),
            "GetAcceptedContactRequestForFamilyAsync" => Task.FromResult<ContactRequest?>(new ContactRequest
            {
                CaregiverProfileId = caregiverProfileId
            }),
            "GetElderProfileForFamilyAsync" => Task.FromResult<ElderProfile?>(new ElderProfile { Id = elderId }),
            "HasActiveBookingForPairAsync" => AlreadyBooked(),
            _ => throw new Exception(method.Name)
        });
        async Task<BookingRecord> LockedOperation(object?[] args)
        {
            Assert.Equal(familyUserId, args[0]);
            insideLock = true;
            try { return await ((Func<Task<BookingRecord>>)args[1]!)(); }
            finally { insideLock = false; }
        }
        Task<bool> AlreadyBooked()
        {
            checkedInsideLock = insideLock;
            return Task.FromResult(true);
        }

        var service = new BookingService(repository, null!, null!, null!, null!);
        await Assert.ThrowsAsync<InvalidOperationException>(() => service.CreateDirectHireAsync(
            familyUserId, Guid.NewGuid(), new CreateDirectHireBookingRequest
            {
                ElderProfileId = elderId,
                CareType = 1,
                AgreedRate = 100000,
                ScheduleSlots = [new ContractScheduleSlotRequest { DayOfWeek = 1, TimeSlot = 0 }]
            }));
        Assert.True(checkedInsideLock);
    }

    [Fact]
    public async Task ApplicationBookingIsSavedUnderTheLockAndNotifiedAfterItIsReleased()
    {
        var familyUserId = Guid.NewGuid();
        var caregiverUserId = Guid.NewGuid();
        var family = new FamilyProfile
        {
            Id = Guid.NewGuid(), UserId = familyUserId,
            User = new User { Id = familyUserId, FirstName = "Family", LastName = "Test" }
        };
        var caregiver = new CaregiverProfile
        {
            Id = Guid.NewGuid(), UserId = caregiverUserId,
            User = new User { Id = caregiverUserId, FirstName = "Caregiver", LastName = "Test" }
        };
        var careRequest = new CareRequest
        {
            Id = Guid.NewGuid(), FamilyProfileId = family.Id,
            FamilyProfile = family, Title = "Chăm sóc tại nhà"
        };
        var application = new CareApplication
        {
            Id = Guid.NewGuid(), CareRequestId = careRequest.Id,
            CareRequest = careRequest, CaregiverProfileId = caregiver.Id,
            CaregiverProfile = caregiver
        };
        var template = new ContractTemplate
        {
            Id = Guid.NewGuid(), Name = "Mẫu hợp đồng", Version = "1", Content = "{{FamilyName}} - {{CaregiverName}}"
        };
        var insideLock = false;
        var bookingSaved = false;
        var notificationSent = false;
        var repository = Proxy<IBookingRepository>.Make((method, args) => method.Name switch
        {
            "WithFamilyBookingLockAsync" => LockedOperation(args!),
            "GetFamilyProfileAsync" => Task.FromResult<FamilyProfile?>(family),
            "GetApprovedApplicationForFamilyAsync" => Task.FromResult<CareApplication?>(application),
            "HasActiveBookingForCareRequestAsync" => Task.FromResult(false),
            "GetDefaultActiveContractTemplateAsync" => Task.FromResult<ContractTemplate?>(template),
            "AddBooking" => CaptureBooking(),
            "SaveChangesAsync" => Save(),
            _ => throw new Exception(method.Name)
        });
        async Task<BookingRecord> LockedOperation(object?[] args)
        {
            Assert.Equal(familyUserId, args[0]);
            insideLock = true;
            try { return await ((Func<Task<BookingRecord>>)args[1]!)(); }
            finally { insideLock = false; }
        }
        object? CaptureBooking()
        {
            Assert.True(insideLock);
            return null;
        }
        Task Save()
        {
            Assert.True(insideLock);
            bookingSaved = true;
            return Task.CompletedTask;
        }
        var notifications = Proxy<INotificationService>.Make((method, _) => method.Name switch
        {
            "createNotification" => Notify(),
            _ => throw new Exception(method.Name)
        });
        Task Notify()
        {
            Assert.False(insideLock);
            Assert.True(bookingSaved);
            notificationSent = true;
            return Task.CompletedTask;
        }
        var communication = Proxy<ICommunicationService>.Make((method, _) => method.Name switch
        {
            "GetOrCreateConversationAsync" => Task.FromResult(new ConversationDto { Id = Guid.NewGuid() }),
            "SendMessageAsync" => Task.FromResult(new MessageDto { Id = Guid.NewGuid() }),
            "BroadcastPersistedMessageAsync" => Task.CompletedTask,
            _ => throw new Exception(method.Name)
        });
        var avatarResolver = Proxy<IAvatarUrlResolver>.Make((method, _) => method.Name == "Resolve"
            ? null
            : throw new Exception(method.Name));
        var service = new BookingService(repository, notifications, communication, avatarResolver, null!);

        var booking = await service.CreateAsync(familyUserId, new CreateBookingRequest
        {
            CareApplicationId = application.Id,
            StartDate = DateOnly.FromDateTime(DateTime.UtcNow.AddDays(1)),
            EndDate = DateOnly.FromDateTime(DateTime.UtcNow.AddDays(2)),
            AgreedRate = 100000,
            ScheduleSlots = [new ContractScheduleSlotRequest { DayOfWeek = 1, TimeSlot = 0 }]
        });

        Assert.True(bookingSaved);
        Assert.True(notificationSent);
        Assert.Equal(careRequest.Id, booking.CareRequestId);
    }

    [Fact]
    [Trait("Category", "SqlIntegration")]
    public async Task ConcurrentCreationChecksForOneFamilyAreSerializedAcrossContexts()
    {
        var connectionString = Environment.GetEnvironmentVariable("CARENEST_TEST_SQL_CONNECTION");
        if (string.IsNullOrWhiteSpace(connectionString)) return;

        var options = new DbContextOptionsBuilder<CareNestDbContext>()
            .UseSqlServer(connectionString)
            .Options;
        await using var firstContext = new CareNestDbContext(options);
        await using var secondContext = new CareNestDbContext(options);
        var firstRepository = new BookingRepository(firstContext);
        var secondRepository = new BookingRepository(secondContext);
        var familyUserId = Guid.NewGuid();
        var firstEntered = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var createdCount = 0;

        async Task<bool> CheckThenCreateAsync(bool first)
        {
            if (first) firstEntered.SetResult();
            if (Volatile.Read(ref createdCount) != 0) return false;
            await Task.Delay(350);
            Interlocked.Increment(ref createdCount);
            return true;
        }

        var firstTask = firstRepository.WithFamilyBookingLockAsync(familyUserId,
            () => CheckThenCreateAsync(first: true));
        await firstEntered.Task.WaitAsync(TimeSpan.FromSeconds(10));
        var secondTask = secondRepository.WithFamilyBookingLockAsync(familyUserId,
            () => CheckThenCreateAsync(first: false));

        var results = await Task.WhenAll(firstTask, secondTask);
        Assert.Equal(new[] { true, false }, results);
        Assert.Equal(1, createdCount);
    }
}
