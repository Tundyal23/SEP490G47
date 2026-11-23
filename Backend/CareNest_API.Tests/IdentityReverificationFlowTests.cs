using CareNest_API.DTOs.Verification;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Tests;

public class IdentityReverificationFlowTests
{
    [Theory]
    [InlineData(VerificationStatus.NotSubmitted, VerificationStatus.Pending)]
    [InlineData(VerificationStatus.Approved, VerificationStatus.Approved)]
    public async Task SubmittingIdentityKeepsAnExistingApproval(
        VerificationStatus initialStatus, VerificationStatus expectedStatus)
    {
        var userId = Guid.NewGuid();
        var moderatorId = Guid.NewGuid();
        var previouslyVerifiedAt = DateTime.UtcNow.AddDays(-3);
        var profile = new CaregiverProfile
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            User = new User { Id = userId, FirstName = "Test", LastName = "Caregiver" },
            VerificationStatus = (int)initialStatus,
            VerifiedAt = initialStatus == VerificationStatus.Approved ? previouslyVerifiedAt : null,
            VerifiedBy = initialStatus == VerificationStatus.Approved ? moderatorId : null
        };
        var request = IdentityRequest(profile, CaregiverVerificationRequestStatus.NotSubmitted);
        var repository = Repository(profile, request);
        var notifications = Notifications();

        await new CaregiverVerificationService(repository, null!, notifications)
            .SubmitAsync(userId, request.Id);

        Assert.Equal((int)CaregiverVerificationRequestStatus.Pending, request.Status);
        Assert.Equal((int)expectedStatus, profile.VerificationStatus);
        Assert.Equal(initialStatus == VerificationStatus.Approved ? previouslyVerifiedAt : null, profile.VerifiedAt);
        Assert.Equal(initialStatus == VerificationStatus.Approved ? moderatorId : null, profile.VerifiedBy);
    }

    [Theory]
    [InlineData(VerificationStatus.Pending, false, VerificationStatus.Rejected)]
    [InlineData(VerificationStatus.Approved, true, VerificationStatus.Approved)]
    [InlineData(VerificationStatus.Pending, true, VerificationStatus.Approved)]
    public async Task RejectingNewRequestDoesNotRevokeAnEarlierIdentityApproval(
        VerificationStatus initialStatus, bool hadPreviousApproval, VerificationStatus expectedStatus)
    {
        var userId = Guid.NewGuid();
        var earlierModerator = Guid.NewGuid();
        var verifiedAt = DateTime.UtcNow.AddDays(-5);
        var profile = new CaregiverProfile
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            User = new User { Id = userId, FirstName = "Test", LastName = "Caregiver" },
            VerificationStatus = (int)initialStatus,
            VerifiedAt = hadPreviousApproval ? verifiedAt : null,
            VerifiedBy = hadPreviousApproval ? earlierModerator : null
        };
        var request = IdentityRequest(profile, CaregiverVerificationRequestStatus.Pending);
        var service = new ModeratorVerificationService(Repository(profile, request), null!, Notifications(), Audit());

        await service.RejectAsync(Guid.NewGuid(), request.Id, new RejectVerificationRequest { Reason = "Ảnh mới bị mờ" });

        Assert.Equal((int)CaregiverVerificationRequestStatus.Rejected, request.Status);
        Assert.Equal("Ảnh mới bị mờ", request.RejectionReason);
        Assert.Equal((int)expectedStatus, profile.VerificationStatus);
        Assert.Equal(hadPreviousApproval ? verifiedAt : null, profile.VerifiedAt);
        Assert.Equal(hadPreviousApproval ? earlierModerator : null, profile.VerifiedBy);
    }

    [Theory]
    [InlineData(VerificationStatus.Pending)]
    [InlineData(VerificationStatus.Approved)]
    public async Task ApprovingIdentitySetsOrRefreshesTheApprovalMetadata(VerificationStatus initialStatus)
    {
        var oldModerator = Guid.NewGuid();
        var newModerator = Guid.NewGuid();
        var oldVerifiedAt = DateTime.UtcNow.AddDays(-5);
        var profile = new CaregiverProfile
        {
            Id = Guid.NewGuid(),
            UserId = Guid.NewGuid(),
            User = new User { FirstName = "Test", LastName = "Caregiver" },
            VerificationStatus = (int)initialStatus,
            VerifiedAt = initialStatus == VerificationStatus.Approved ? oldVerifiedAt : null,
            VerifiedBy = initialStatus == VerificationStatus.Approved ? oldModerator : null
        };
        var request = IdentityRequest(profile, CaregiverVerificationRequestStatus.Pending);
        var service = new ModeratorVerificationService(Repository(profile, request), null!, Notifications(), Audit());

        await service.ApproveAsync(newModerator, request.Id);

        Assert.Equal((int)CaregiverVerificationRequestStatus.Approved, request.Status);
        Assert.Equal((int)VerificationStatus.Approved, profile.VerificationStatus);
        Assert.Equal(newModerator, profile.VerifiedBy);
        Assert.True(profile.VerifiedAt > oldVerifiedAt);
    }

    private static VerificationRequest IdentityRequest(
        CaregiverProfile profile, CaregiverVerificationRequestStatus status) => new()
    {
        Id = Guid.NewGuid(),
        CaregiverProfileId = profile.Id,
        CaregiverProfile = profile,
        RequestType = (int)VerificationRequestType.Identity,
        Status = (int)status,
        VerificationDocuments = new[] { 1, 2, 3 }
            .Select(type => new VerificationDocument { Id = Guid.NewGuid(), DocumentType = type })
            .ToList()
    };

    private static IVerificationRepository Repository(CaregiverProfile profile, VerificationRequest request) =>
        Proxy<IVerificationRepository>.Make((method, _) => method.Name switch
        {
            "GetCaregiverProfileByUserIdAsync" => Task.FromResult<CaregiverProfile?>(profile),
            "GetRequestForCaregiverAsync" or "GetRequestForModeratorAsync" => Task.FromResult<VerificationRequest?>(request),
            "SaveChangesAsync" => Task.CompletedTask,
            _ => throw new Exception(method.Name)
        });

    private static INotificationService Notifications() =>
        Proxy<INotificationService>.Make((method, _) => method.Name switch
        {
            "createNotificationForModerators" or "createNotification" => Task.CompletedTask,
            _ => throw new Exception(method.Name)
        });

    private static IAuditLogService Audit() =>
        Proxy<IAuditLogService>.Make((method, _) => method.Name == "Record"
            ? null
            : throw new Exception(method.Name));
}
