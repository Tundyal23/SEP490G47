using CareNest_API.Data;
using CareNest_API.DTOs.Booking;
using CareNest_API.DTOs.Communication;
using CareNest_API.Models;
using CareNest_API.Repositories;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;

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
            "GetActiveBookingForCareRequestAsync" => AlreadyBooked(),
            _ => throw new Exception(method.Name)
        });
        async Task<BookingRecord> LockedOperation(object?[] args)
        {
            Assert.Equal(familyUserId, args[0]);
            insideLock = true;
            try { return await ((Func<Task<BookingRecord>>)args[1]!)(); }
            finally { insideLock = false; }
        }
        Task<BookingRecord?> AlreadyBooked()
        {
            checkedInsideLock = insideLock;
            return Task.FromResult<BookingRecord?>(new BookingRecord
            {
                CareApplicationId = Guid.NewGuid()
            });
        }

        var service = new BookingService(repository, null!, null!, null!, null!,
            NullLogger<BookingService>.Instance);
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
            "GetActiveBookingForPairAsync" => AlreadyBooked(),
            _ => throw new Exception(method.Name)
        });
        async Task<BookingRecord> LockedOperation(object?[] args)
        {
            Assert.Equal(familyUserId, args[0]);
            insideLock = true;
            try { return await ((Func<Task<BookingRecord>>)args[1]!)(); }
            finally { insideLock = false; }
        }
        Task<BookingRecord?> AlreadyBooked()
        {
            checkedInsideLock = insideLock;
            return Task.FromResult<BookingRecord?>(new BookingRecord
            {
                CareApplication = new CareApplication
                {
                    CareRequest = new CareRequest { ModerationNote = null }
                }
            });
        }

        var service = new BookingService(repository, null!, null!, null!, null!,
            NullLogger<BookingService>.Instance);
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

    [Theory]
    [InlineData(false, false)]
    [InlineData(true, false)]
    [InlineData(false, true)]
    public async Task ApplicationBookingAndMessagesAreSavedUnderTheLockThenPublishedAfterCommit(
        bool failNotificationPublish, bool failMessageBroadcast)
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
            Id = Guid.NewGuid(), Name = "Mẫu hợp đồng", Version = "1",
            Content = "Hai bên thỏa thuận thực hiện công việc chăm sóc theo lịch và mức giá đã xác nhận trong đơn đặt lịch."
        };
        var insideLock = false;
        var bookingSaved = false;
        BookingRecord? savedBooking = null;
        var bookingSaveCount = 0;
        var notificationSaveCount = 0;
        var messageSaveCount = 0;
        var notificationSaved = false;
        var notificationPublished = false;
        var messageSaved = false;
        var messagePublished = false;
        var repository = Proxy<IBookingRepository>.Make((method, args) => method.Name switch
        {
            "WithFamilyBookingLockAsync" => LockedOperation(args!),
            "GetFamilyProfileAsync" => Task.FromResult<FamilyProfile?>(family),
            "GetApprovedApplicationForFamilyAsync" => Task.FromResult<CareApplication?>(application),
            "GetActiveBookingForCareRequestAsync" => Task.FromResult(savedBooking),
            "GetDefaultActiveContractTemplateAsync" => Task.FromResult<ContractTemplate?>(template),
            "AddBooking" => CaptureBooking(args!),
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
        object? CaptureBooking(object?[] args)
        {
            Assert.True(insideLock);
            savedBooking = (BookingRecord)args[0]!;
            return null;
        }
        Task Save()
        {
            Assert.True(insideLock);
            bookingSaved = true;
            bookingSaveCount++;
            return Task.CompletedTask;
        }
        var notifications = Proxy<INotificationService>.Make((method, _) => method.Name switch
        {
            "SaveNotificationAsync" => SaveNotification(),
            "PublishPersistedNotificationAsync" => PublishNotification(),
            _ => throw new Exception(method.Name)
        });
        Task<Guid> SaveNotification()
        {
            Assert.True(insideLock);
            Assert.True(bookingSaved);
            notificationSaved = true;
            notificationSaveCount++;
            return Task.FromResult(Guid.NewGuid());
        }
        Task PublishNotification()
        {
            Assert.False(insideLock);
            Assert.True(notificationSaved);
            notificationPublished = true;
            if (failNotificationPublish)
                throw new InvalidOperationException("Realtime notification unavailable");
            return Task.CompletedTask;
        }
        var communication = Proxy<ICommunicationService>.Make((method, _) => method.Name switch
        {
            "GetOrCreateConversationAsync" => GetConversation(),
            "SendMessageAsync" => SaveMessage(),
            "BroadcastPersistedMessageAsync" => BroadcastMessage(),
            _ => throw new Exception(method.Name)
        });
        Task<ConversationDto> GetConversation()
        {
            Assert.True(insideLock);
            return Task.FromResult(new ConversationDto { Id = Guid.NewGuid() });
        }
        Task<MessageDto> SaveMessage()
        {
            Assert.True(insideLock);
            Assert.True(notificationSaved);
            messageSaved = true;
            messageSaveCount++;
            return Task.FromResult(new MessageDto { Id = Guid.NewGuid() });
        }
        Task BroadcastMessage()
        {
            Assert.False(insideLock);
            Assert.True(messageSaved);
            messagePublished = true;
            if (failMessageBroadcast)
                throw new InvalidOperationException("Realtime chat unavailable");
            return Task.CompletedTask;
        }
        var avatarResolver = Proxy<IAvatarUrlResolver>.Make((method, _) => method.Name == "Resolve"
            ? null
            : throw new Exception(method.Name));
        var service = new BookingService(repository, notifications, communication, avatarResolver, null!,
            NullLogger<BookingService>.Instance);

        var request = new CreateBookingRequest
        {
            CareApplicationId = application.Id,
            StartDate = DateOnly.FromDateTime(DateTime.UtcNow.AddDays(1)),
            EndDate = DateOnly.FromDateTime(DateTime.UtcNow.AddDays(2)),
            AgreedRate = 100000,
            ScheduleSlots = [new ContractScheduleSlotRequest { DayOfWeek = 1, TimeSlot = 0 }]
        };
        var booking = await service.CreateAsync(familyUserId, request);
        var replay = await service.CreateAsync(familyUserId, request);

        Assert.True(bookingSaved);
        Assert.True(notificationSaved);
        Assert.True(notificationPublished);
        Assert.True(messageSaved);
        Assert.True(messagePublished);
        Assert.Equal(careRequest.Id, booking.CareRequestId);
        var contract = Assert.Single(savedBooking!.Contracts);
        Assert.Equal("Family Test", contract.FamilyNameSnapshot);
        Assert.Equal("Caregiver Test", contract.CaregiverNameSnapshot);
        Assert.Equal(request.StartDate, contract.StartDateSnapshot);
        Assert.Equal(request.EndDate, contract.EndDateSnapshot);
        Assert.Equal(request.AgreedRate, contract.AgreedRateSnapshot);
        Assert.Contains("Gia đình: Family Test", contract.ContractContent);
        Assert.Contains("Người chăm sóc: Caregiver Test", contract.ContractContent);
        Assert.Contains("Mức lương: 100000/giờ", contract.ContractContent);
        Assert.Equal(booking.Id, replay.Id);
        Assert.Equal(1, bookingSaveCount);
        Assert.Equal(1, notificationSaveCount);
        Assert.Equal(1, messageSaveCount);
    }

    [Fact]
    public async Task DirectHireRetryReturnsTheExistingBookingWithoutDuplicatingEvents()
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
        var elder = new ElderProfile { Id = Guid.NewGuid(), FamilyProfileId = family.Id };
        var contact = new ContactRequest
        {
            Id = Guid.NewGuid(), CaregiverProfileId = caregiver.Id,
            CaregiverProfile = caregiver, Message = "Cần chăm sóc tại nhà"
        };
        var template = new ContractTemplate
        {
            Id = Guid.NewGuid(), Name = "Mẫu hợp đồng", Version = "1",
            Content = "Hợp đồng giữa gia đình {{FamilyName}} và người chăm sóc {{CaregiverName}}, thời gian {{StartDate}} đến {{EndDate}}, mức lương {{Rate}}. Hai bên cam kết thực hiện lịch chăm sóc đã thỏa thuận."
        };
        var insideLock = false;
        BookingRecord? savedBooking = null;
        var bookingSaveCount = 0;
        var notificationSaveCount = 0;
        var messageSaveCount = 0;
        var repository = Proxy<IBookingRepository>.Make((method, args) => method.Name switch
        {
            "WithFamilyBookingLockAsync" => LockedOperation(args!),
            "GetFamilyProfileAsync" => Task.FromResult<FamilyProfile?>(family),
            "GetAcceptedContactRequestForFamilyAsync" => Task.FromResult<ContactRequest?>(contact),
            "GetElderProfileForFamilyAsync" => Task.FromResult<ElderProfile?>(elder),
            "GetActiveBookingForPairAsync" => Task.FromResult(savedBooking),
            "GetDefaultActiveContractTemplateAsync" => Task.FromResult<ContractTemplate?>(template),
            "AddCareRequest" => CaptureCareRequest(),
            "AddBooking" => CaptureBooking(args!),
            "SaveChangesAsync" => Save(),
            _ => throw new Exception(method.Name)
        });
        async Task<BookingRecord> LockedOperation(object?[] args)
        {
            insideLock = true;
            try { return await ((Func<Task<BookingRecord>>)args[1]!)(); }
            finally { insideLock = false; }
        }
        object? CaptureCareRequest()
        {
            Assert.True(insideLock);
            return null;
        }
        object? CaptureBooking(object?[] args)
        {
            Assert.True(insideLock);
            savedBooking = (BookingRecord)args[0]!;
            return null;
        }
        Task Save()
        {
            Assert.True(insideLock);
            bookingSaveCount++;
            return Task.CompletedTask;
        }
        var notifications = Proxy<INotificationService>.Make((method, _) => method.Name switch
        {
            "SaveNotificationAsync" => SaveNotification(),
            "PublishPersistedNotificationAsync" => PublishNotification(),
            _ => throw new Exception(method.Name)
        });
        Task<Guid> SaveNotification()
        {
            Assert.True(insideLock);
            notificationSaveCount++;
            return Task.FromResult(Guid.NewGuid());
        }
        Task PublishNotification()
        {
            Assert.False(insideLock);
            return Task.CompletedTask;
        }
        var communication = Proxy<ICommunicationService>.Make((method, _) => method.Name switch
        {
            "GetOrCreateConversationAsync" => GetConversation(),
            "SendMessageAsync" => SaveMessage(),
            "BroadcastPersistedMessageAsync" => BroadcastMessage(),
            _ => throw new Exception(method.Name)
        });
        Task<ConversationDto> GetConversation()
        {
            Assert.True(insideLock);
            return Task.FromResult(new ConversationDto { Id = Guid.NewGuid() });
        }
        Task<MessageDto> SaveMessage()
        {
            Assert.True(insideLock);
            messageSaveCount++;
            return Task.FromResult(new MessageDto { Id = Guid.NewGuid() });
        }
        Task BroadcastMessage()
        {
            Assert.False(insideLock);
            return Task.CompletedTask;
        }
        var avatarResolver = Proxy<IAvatarUrlResolver>.Make((method, _) => method.Name == "Resolve"
            ? null
            : throw new Exception(method.Name));
        var service = new BookingService(repository, notifications, communication, avatarResolver, null!,
            NullLogger<BookingService>.Instance);

        var request = new CreateDirectHireBookingRequest
        {
            ElderProfileId = elder.Id,
            CareType = 1,
            Description = "Cần chăm sóc tại nhà",
            StartDate = DateOnly.FromDateTime(DateTime.UtcNow.AddDays(1)),
            EndDate = DateOnly.FromDateTime(DateTime.UtcNow.AddDays(2)),
            AgreedRate = 100000,
            ScheduleSlots = [new ContractScheduleSlotRequest { DayOfWeek = 1, TimeSlot = 0 }]
        };
        var first = await service.CreateDirectHireAsync(familyUserId, contact.Id, request);
        var retry = await service.CreateDirectHireAsync(familyUserId, contact.Id, request);

        Assert.Equal(first.Id, retry.Id);
        Assert.Equal(1, bookingSaveCount);
        Assert.Equal(1, notificationSaveCount);
        Assert.Equal(1, messageSaveCount);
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
