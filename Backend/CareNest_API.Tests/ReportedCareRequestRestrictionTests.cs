using CareNest_API.DTOs.CareRequest;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Tests;

public sealed class ReportedCareRequestRestrictionTests
{
    [Theory]
    [InlineData(1, false, ModerationAuditActions.CareRequestHidden, "ẩn")]
    [InlineData(2, true, ModerationAuditActions.CareRequestDeactivated, "khóa")]
    public async Task RestrictionSavesReasonAndNotifiesOwner(
        int action, bool locked, string auditAction, string notificationVerb)
    {
        var ownerId = Guid.NewGuid();
        var moderatorId = Guid.NewGuid();
        var request = new CareRequest
        {
            Id = Guid.NewGuid(),
            Title = "Chăm sóc buổi sáng",
            Status = (int)CareRequestStatus.Public,
            ModerationStatus = (int)CareRequestModerationStatus.Approved,
            FamilyProfile = new FamilyProfile
            {
                UserId = ownerId,
                User = new User { Id = ownerId, Email = "owner@example.com" }
            }
        };
        var saved = false;
        string? recordedAction = null;
        Guid? notifiedUser = null;
        string? notification = null;
        var repository = Stub<ICareRepository>.Create((method, _) => method.Name switch
        {
            "ModeratorViewCareDetailAsync" => Task.FromResult<CareRequest?>(request),
            "SaveModeratedCareRequestAsync" => Save(),
            _ => throw new NotSupportedException(method.Name)
        });
        Task Save() { saved = true; return Task.CompletedTask; }
        var audit = Stub<IAuditLogService>.Create((method, args) =>
        {
            if (method.Name != "Record") throw new NotSupportedException(method.Name);
            recordedAction = (string)args![1]!;
            return null;
        });
        var notifications = Stub<INotificationService>.Create((method, args) =>
        {
            if (method.Name != "createNotification") throw new NotSupportedException(method.Name);
            notifiedUser = (Guid)args![0]!;
            notification = (string)args[2]!;
            return Task.CompletedTask;
        });
        var service = new CareRequestAdminService(
            repository,
            Stub<IGeocodingService>.Create((method, _) => throw new NotSupportedException(method.Name)),
            notifications,
            Stub<ISubscriptionService>.Create((method, _) => throw new NotSupportedException(method.Name)),
            audit);

        await service.RestrictReportedAsync(request.Id, moderatorId,
            new RestrictReportedCareRequestRequest { Action = action, Reason = "  Thông tin sai lệch  " });

        Assert.True(saved);
        Assert.Equal((int)CareRequestStatus.Hidden, request.Status);
        Assert.Equal((int)CareRequestModerationStatus.Rejected, request.ModerationStatus);
        Assert.Equal(locked, request.IsDeleted);
        Assert.Equal("Thông tin sai lệch", request.ModerationNote);
        Assert.Equal(auditAction, recordedAction);
        Assert.Equal(ownerId, notifiedUser);
        Assert.Contains(notificationVerb, notification);
        Assert.Contains("Lý do: Thông tin sai lệch", notification);
    }
}
