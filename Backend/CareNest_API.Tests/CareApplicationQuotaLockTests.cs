using CareNest_API.Data;
using CareNest_API.DTOs.CareApplication;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Tests;

public class CareApplicationQuotaLockTests
{
    [Fact]
    public async Task TwoDifferentApplicationsCompetingForOneRemainingSlotAllowOnlyOne()
    {
        var userId = Guid.NewGuid();
        var profile = Caregiver(userId);
        var quotaLock = new SemaphoreSlim(1, 1);
        var usedSlots = 4;
        var saved = 0;
        var insideLock = false;
        var repository = Proxy<ICareApplicationRepository>.Make((method, args) => method.Name switch
        {
            "WithCaregiverApplicationLockAsync" => LockedOperation(args!),
            "GetCaregiverProfileWithUserAsync" => Task.FromResult<CaregiverProfile?>(profile),
            "HasApprovedCertificateAsync" or "HasApprovedHealthCertificateAsync" => Task.FromResult(true),
            "GetCareRequestForApplyAsync" => Task.FromResult<CareRequest?>(OpenRequest((Guid)args![0]!)),
            "GetExistingApplicationAsync" => Task.FromResult<CareApplication?>(null),
            "CountMonthlyApplicationsAsync" => Count(),
            "AddApplication" => CaptureApplication(),
            "SaveChangesAsync" => Save(),
            _ => throw new Exception(method.Name)
        });
        async Task<(ApplyCareRequestResult, string?, string?)> LockedOperation(object?[] args)
        {
            Assert.Equal(userId, args[0]);
            await quotaLock.WaitAsync();
            insideLock = true;
            try
            {
                return await ((Func<Task<(ApplyCareRequestResult, string?, string?)>>)args[1]!)();
            }
            finally
            {
                insideLock = false;
                quotaLock.Release();
            }
        }
        Task<int> Count()
        {
            Assert.True(insideLock);
            return Task.FromResult(usedSlots);
        }
        object? CaptureApplication()
        {
            Assert.True(insideLock);
            return null;
        }
        async Task Save()
        {
            Assert.True(insideLock);
            await Task.Delay(75);
            usedSlots++;
            saved++;
        }
        var service = Service(repository);

        var results = await Task.WhenAll(
            service.ApplyAsync(userId, Guid.NewGuid()),
            service.ApplyAsync(userId, Guid.NewGuid()));

        Assert.Single(results, result => result.IsSuccess);
        Assert.Single(results, result => result.ErrorCode == "MONTHLY_LIMIT_REACHED");
        Assert.Equal(1, saved);
        Assert.Equal(5, usedSlots);
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task ReapplyingWithdrawnApplicationUsesTheSlotOnlyWhenItWasFromAnEarlierMonth(bool sameMonth)
    {
        var userId = Guid.NewGuid();
        var profile = Caregiver(userId);
        var monthStart = new DateTime(DateTime.UtcNow.Year, DateTime.UtcNow.Month, 1, 0, 0, 0, DateTimeKind.Utc);
        var originalCreatedAt = sameMonth ? monthStart : monthStart.AddDays(-1);
        var existing = new CareApplication
        {
            Id = Guid.NewGuid(), Status = (int)CareApplicationStatus.Withdrawn,
            CreatedAt = originalCreatedAt
        };
        var countCalls = 0;
        var saveCalls = 0;
        var repository = Proxy<ICareApplicationRepository>.Make((method, args) => method.Name switch
        {
            "WithCaregiverApplicationLockAsync" =>
                ((Func<Task<(ApplyCareRequestResult, string?, string?)>>)args![1]!)(),
            "GetCaregiverProfileWithUserAsync" => Task.FromResult<CaregiverProfile?>(profile),
            "HasApprovedCertificateAsync" or "HasApprovedHealthCertificateAsync" => Task.FromResult(true),
            "GetCareRequestForApplyAsync" => Task.FromResult<CareRequest?>(OpenRequest((Guid)args![0]!)),
            "GetExistingApplicationAsync" => Task.FromResult<CareApplication?>(existing),
            "CountMonthlyApplicationsAsync" => Count(),
            "SaveChangesAsync" => Save(),
            _ => throw new Exception(method.Name)
        });
        Task<int> Count() { countCalls++; return Task.FromResult(5); }
        Task Save() { saveCalls++; return Task.CompletedTask; }

        var result = await Service(repository).ApplyAsync(userId, Guid.NewGuid());

        Assert.Equal(sameMonth, result.IsSuccess);
        Assert.Equal(sameMonth ? null : "MONTHLY_LIMIT_REACHED", result.ErrorCode);
        Assert.Equal(sameMonth ? 0 : 1, countCalls);
        Assert.Equal(sameMonth ? 1 : 0, saveCalls);
        Assert.Equal((int)(sameMonth ? CareApplicationStatus.Pending : CareApplicationStatus.Withdrawn), existing.Status);
        Assert.Equal(originalCreatedAt, existing.CreatedAt);
    }

    [Fact]
    [Trait("Category", "SqlIntegration")]
    public async Task ConcurrentQuotaChecksAreSerializedAcrossSqlConnections()
    {
        var connectionString = Environment.GetEnvironmentVariable("CARENEST_TEST_SQL_CONNECTION");
        if (string.IsNullOrWhiteSpace(connectionString)) return;

        var options = new DbContextOptionsBuilder<CareNestDbContext>()
            .UseSqlServer(connectionString).Options;
        await using var firstContext = new CareNestDbContext(options);
        await using var secondContext = new CareNestDbContext(options);
        var firstRepository = new CareApplicationRepository(firstContext);
        var secondRepository = new CareApplicationRepository(secondContext);
        var userId = Guid.NewGuid();
        var firstEntered = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var usedSlots = 4;

        async Task<bool> CheckThenApplyAsync(bool first)
        {
            if (first) firstEntered.SetResult();
            if (Volatile.Read(ref usedSlots) >= 5) return false;
            await Task.Delay(350);
            Interlocked.Increment(ref usedSlots);
            return true;
        }

        var firstTask = firstRepository.WithCaregiverApplicationLockAsync(userId,
            () => CheckThenApplyAsync(first: true));
        await firstEntered.Task.WaitAsync(TimeSpan.FromSeconds(10));
        var secondTask = secondRepository.WithCaregiverApplicationLockAsync(userId,
            () => CheckThenApplyAsync(first: false));

        Assert.Equal(new[] { true, false }, await Task.WhenAll(firstTask, secondTask));
        Assert.Equal(5, usedSlots);
    }

    private static CaregiverProfile Caregiver(Guid userId) => new()
    {
        Id = Guid.NewGuid(), UserId = userId,
        User = new User { Id = userId, FirstName = "Caregiver", LastName = "Test" },
        VerificationStatus = (int)VerificationStatus.Approved
    };

    private static CareRequest OpenRequest(Guid id) => new()
    {
        Id = id, Title = "Chăm sóc tại nhà",
        Status = (int)CareRequestStatus.Public,
        ModerationStatus = (int)CareRequestModerationStatus.Approved,
        FamilyProfile = new FamilyProfile { UserId = Guid.NewGuid() }
    };

    private static CareApplicationService Service(ICareApplicationRepository repository)
    {
        var notifications = Proxy<INotificationService>.Make((method, _) => method.Name == "createNotification"
            ? Task.CompletedTask : throw new Exception(method.Name));
        var subscriptions = Proxy<ISubscriptionService>.Make((method, _) => method.Name == "getBenefitsForCaregiverProfile"
            ? Task.FromResult(new SubscriptionBenefitResponse { MonthlyApplicationLimit = 5 })
            : throw new Exception(method.Name));
        return new CareApplicationService(repository, notifications, subscriptions, null!, null!);
    }
}
