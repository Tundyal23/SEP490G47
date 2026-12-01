using CareNest_API.DTOs.CareRequest;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Logging.Abstractions;

namespace CareNest_API.Tests;

public class CaregiverApplicationEligibilityFlowTests
{
    [Fact]
    public async Task DiscoveryAllowsVerifiedCaregiverUnlessAlreadyApplied()
    {
        var caregiver = new CaregiverProfile
        {
            Id = Guid.NewGuid(), UserId = Guid.NewGuid(),
            VerificationStatus = (int)VerificationStatus.Approved
        };
        var request = new CareRequest { Id = Guid.NewGuid(), Title = "Chăm sóc tại nhà" };
        var applications = Proxy<ICareApplicationRepository>.Make((method, _) => method.Name switch
        {
            "HasApprovedCertificateAsync" or "HasApprovedHealthCertificateAsync" => Task.FromResult(true),
            _ => throw new InvalidOperationException($"Unexpected application call: {method.Name}")
        });
        var cares = Proxy<ICareRepository>.Make((method, _) => method.Name switch
        {
            "GetCaregiverProfileForDiscoveryAsync" => Task.FromResult<CaregiverProfile?>(caregiver),
            "GetDiscoverableCareRequestsAsync" => Task.FromResult((new List<CareRequest> { request }, 1)),
            _ => throw new InvalidOperationException($"Unexpected care call: {method.Name}")
        });
        var favorites = Proxy<IFavoriteRepository>.Make((method, _) => method.Name switch
        {
            "getFavoriteCareRequestIds" => Task.FromResult(new HashSet<Guid>()),
            _ => throw new InvalidOperationException($"Unexpected favorite call: {method.Name}")
        });
        using var cache = new MemoryCache(new MemoryCacheOptions());
        var discovery = new CaregiverCareRequestDiscoveryService(
            cares, applications, favorites, cache,
            NullLogger<CaregiverCareRequestDiscoveryService>.Instance);

        var first = await discovery.GetListAsync(caregiver.UserId, new CaregiverCareRequestDiscoveryQuery());
        Assert.True(Assert.Single(first.Items).CanApply);
        Assert.Null(first.Items[0].ApplyBlockReason);

        request.CareApplications.Add(new CareApplication { Status = (int)CareApplicationStatus.Pending });
        var second = await discovery.GetListAsync(caregiver.UserId, new CaregiverCareRequestDiscoveryQuery());
        Assert.False(Assert.Single(second.Items).CanApply);
        Assert.Null(second.Items[0].ApplyBlockReason);
    }

    [Fact]
    public async Task RecommendationsRemainVisibleButExplainWhyApplyIsBlocked()
    {
        var caregiver = new CaregiverProfile
        {
            Id = Guid.NewGuid(), UserId = Guid.NewGuid(),
            VerificationStatus = (int)VerificationStatus.Approved,
            Embedding = "[1.0]"
        };
        var applications = Proxy<ICareApplicationRepository>.Make((method, _) => method.Name switch
        {
            "HasApprovedCertificateAsync" => Task.FromResult(false),
            "HasApprovedHealthCertificateAsync" => Task.FromResult(true),
            _ => throw new InvalidOperationException($"Unexpected application call: {method.Name}")
        });
        var recommendations = Proxy<IRecommendationRepository>.Make((method, _) => method.Name switch
        {
            "GetCaregiverProfileAsync" => Task.FromResult<CaregiverProfile?>(caregiver),
            "GetEligibleCareRequestsAsync" => Task.FromResult(new List<CareRequest>()),
            "SaveChangesAsync" => Task.CompletedTask,
            _ => throw new InvalidOperationException($"Unexpected recommendation call: {method.Name}")
        });
        var subscriptions = Proxy<ISubscriptionService>.Make((method, _) => method.Name switch
        {
            "getBenefitsForCaregiverProfile" => Task.FromResult(
                new SubscriptionBenefitResponse { CanUseRecommendation = true }),
            _ => throw new InvalidOperationException($"Unexpected subscription call: {method.Name}")
        });
        var service = new RecommendationService(
            recommendations, applications, subscriptions, null!, null!);

        var response = await service.GetCareRequestRecommendationsAsync(caregiver.UserId, 10);

        Assert.False(response.CanApply);
        Assert.Contains("chứng chỉ", response.ApplyBlockReason);
        Assert.Empty(response.Items);
    }

    [Theory]
    [InlineData((int)VerificationStatus.Pending, true, true, "CCCD")]
    [InlineData((int)VerificationStatus.Approved, false, true, "chứng chỉ")]
    [InlineData((int)VerificationStatus.Approved, true, false, "giấy khám sức khỏe")]
    public async Task ApplyAndJobDiscoveryGiveTheSameVerificationBlock(
        int verificationStatus, bool hasCertificate, bool hasHealthCertificate, string expectedReason)
    {
        var userId = Guid.NewGuid();
        var requestId = Guid.NewGuid();
        var caregiver = new CaregiverProfile
        {
            Id = Guid.NewGuid(), UserId = userId, VerificationStatus = verificationStatus
        };
        var request = new CareRequest { Id = requestId, Title = "Chăm sóc tại nhà" };
        var applicationRepository = Proxy<ICareApplicationRepository>.Make((method, args) => method.Name switch
        {
            "WithCaregiverApplicationLockAsync" =>
                ((Func<Task<(CareNest_API.DTOs.CareApplication.ApplyCareRequestResult, string?, string?)>>)args![1]!)(),
            "GetCaregiverProfileWithUserAsync" => Task.FromResult<CaregiverProfile?>(caregiver),
            "HasApprovedCertificateAsync" => Task.FromResult(hasCertificate),
            "HasApprovedHealthCertificateAsync" => Task.FromResult(hasHealthCertificate),
            _ => throw new InvalidOperationException($"Unexpected application call: {method.Name}")
        });
        var applicationService = new CareApplicationService(
            applicationRepository, null!, null!, null!, null!);
        var apply = await applicationService.ApplyAsync(userId, requestId);
        Assert.False(apply.IsSuccess);
        Assert.Equal("MISSING_REQUIRED_VERIFICATIONS", apply.ErrorCode);
        Assert.Contains(expectedReason, apply.Message);

        var careRepository = Proxy<ICareRepository>.Make((method, _) => method.Name switch
        {
            "GetCaregiverProfileForDiscoveryAsync" => Task.FromResult<CaregiverProfile?>(caregiver),
            "GetDiscoverableCareRequestsAsync" => Task.FromResult((new List<CareRequest> { request }, 1)),
            "GetDiscoverableCareRequestDetailAsync" => Task.FromResult<CareRequest?>(request),
            _ => throw new InvalidOperationException($"Unexpected care call: {method.Name}")
        });
        var favorites = Proxy<IFavoriteRepository>.Make((method, _) => method.Name switch
        {
            "getFavoriteCareRequestIds" => Task.FromResult(new HashSet<Guid>()),
            "isFavoriteCareRequest" => Task.FromResult(false),
            _ => throw new InvalidOperationException($"Unexpected favorite call: {method.Name}")
        });
        using var cache = new MemoryCache(new MemoryCacheOptions());
        var discovery = new CaregiverCareRequestDiscoveryService(
            careRepository, applicationRepository, favorites, cache,
            NullLogger<CaregiverCareRequestDiscoveryService>.Instance);

        var list = await discovery.GetListAsync(userId, new CaregiverCareRequestDiscoveryQuery());
        var detail = await discovery.GetDetailAsync(userId, requestId);
        Assert.False(Assert.Single(list.Items).CanApply);
        Assert.Equal(apply.Message, list.Items[0].ApplyBlockReason);
        Assert.False(detail.CanApply);
        Assert.Equal(apply.Message, detail.ApplyBlockReason);
    }
}
