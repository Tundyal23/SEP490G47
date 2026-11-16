using CareNest_API.DTOs.Communication;
using CareNest_API.DTOs.ContactRequest;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class ContactRequestService(
    IContactRequestRepository repository,
    INotificationService notificationService,
    ICommunicationService communicationService,
    IAvatarUrlResolver avatarUrlResolver,
    ISubscriptionService subscriptionService) : IContactRequestService
{
    public async Task<ContactRequestResponse> CreateAsync(Guid familyUserId, CreateContactRequestRequest request)
    {
        if (request.CaregiverProfileId == Guid.Empty)
            throw new ArgumentException("Vui lòng chọn Caregiver để gửi yêu cầu liên hệ.");

        var family = await RequireFamilyAsync(familyUserId);
        var caregiver = await repository.GetCaregiverProfileAsync(request.CaregiverProfileId)
            ?? throw new KeyNotFoundException("Không tìm thấy Caregiver đang hoạt động.");

        if (caregiver.UserId == family.UserId)
            throw new InvalidOperationException("Không thể gửi yêu cầu liên hệ cho chính mình.");

        var existing = await repository.GetActiveByPairAsync(family.Id, caregiver.Id);
        if (existing != null)
        {
            var existingStatus = (ContactRequestStatus)existing.Status;
            if (existingStatus == ContactRequestStatus.Pending)
                throw new InvalidOperationException("Bạn đã gửi yêu cầu liên hệ đến Caregiver này và đang chờ phản hồi.");
            if (existingStatus == ContactRequestStatus.Accepted)
                throw new InvalidOperationException("Caregiver này đã chấp nhận yêu cầu liên hệ. Bạn có thể trao đổi trong phần tin nhắn.");
        }

        var now = DateTime.UtcNow;
        var benefits = await subscriptionService.getBenefitsForFamilyProfile(family.Id);
        if (benefits.MonthlyContactRequestLimit > 0)
        {
            var startOfMonth = new DateTime(now.Year, now.Month, 1, 0, 0, 0, DateTimeKind.Utc);
            var sentThisMonth = await repository.CountSentSinceAsync(family.Id, startOfMonth);
            if (sentThisMonth >= benefits.MonthlyContactRequestLimit)
                throw new InvalidOperationException(
                    $"Bạn đã đạt giới hạn {benefits.MonthlyContactRequestLimit} lượt yêu cầu liên hệ trong tháng này. Vui lòng nâng cấp gói để gửi thêm.");
        }

        if (existing != null)
        {
            existing.IsDeleted = true;
            existing.UpdatedAt = now;
            existing.UpdatedBy = familyUserId;
        }

        var contactRequest = new ContactRequest
        {
            Id = Guid.NewGuid(),
            FamilyProfileId = family.Id,
            CaregiverProfileId = caregiver.Id,
            Message = NormalizeMessage(request.Message, "Lời nhắn"),
            Status = (int)ContactRequestStatus.Pending,
            CreatedAt = now,
            CreatedBy = familyUserId,
            IsDeleted = false
        };

        repository.Add(contactRequest);
        await repository.SaveChangesAsync();

        await notificationService.createNotification(
            caregiver.UserId,
            "Bạn có yêu cầu liên hệ mới",
            $"{GetFullName(family.User)} đã gửi yêu cầu liên hệ đến bạn.",
            NotificationTypes.FamilyContactRequestReceived,
            contactRequest.Id,
            "ContactRequest",
            familyUserId);

        contactRequest.FamilyProfile = family;
        contactRequest.CaregiverProfile = caregiver;
        return Map(contactRequest, isFamilyViewer: true);
    }

    public async Task<ContactRequestListResponse> GetForFamilyAsync(Guid familyUserId, ContactRequestListQuery query)
    {
        var family = await RequireFamilyAsync(familyUserId);
        var (page, pageSize, status) = ValidateQuery(query);
        var (items, total) = await repository.GetForFamilyAsync(family.Id, status, (page - 1) * pageSize, pageSize);
        return new ContactRequestListResponse
        {
            Items = items.Select(item => Map(item, isFamilyViewer: true)).ToList(),
            Total = total,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<ContactRequestListResponse> GetForCaregiverAsync(Guid caregiverUserId, ContactRequestListQuery query)
    {
        var caregiver = await RequireCaregiverAsync(caregiverUserId);
        var (page, pageSize, status) = ValidateQuery(query);
        var (items, total) = await repository.GetForCaregiverAsync(caregiver.Id, status, (page - 1) * pageSize, pageSize);
        return new ContactRequestListResponse
        {
            Items = items.Select(item => Map(item, isFamilyViewer: false)).ToList(),
            Total = total,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<ContactRequestResponse> GetDetailAsync(Guid userId, bool isFamily, Guid contactRequestId)
    {
        var contactRequest = isFamily
            ? await repository.GetForFamilyAsync(contactRequestId, (await RequireFamilyAsync(userId)).Id)
            : await repository.GetForCaregiverAsync(contactRequestId, (await RequireCaregiverAsync(userId)).Id);

        return contactRequest == null
            ? throw new KeyNotFoundException("Không tìm thấy yêu cầu liên hệ.")
            : Map(contactRequest, isFamily);
    }

    public async Task<ContactRequestResponse> CancelAsync(Guid familyUserId, Guid contactRequestId)
    {
        var family = await RequireFamilyAsync(familyUserId);
        var contactRequest = await repository.GetForFamilyAsync(contactRequestId, family.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu liên hệ.");

        if ((ContactRequestStatus)contactRequest.Status != ContactRequestStatus.Pending)
            throw new InvalidOperationException("Chỉ có thể hủy yêu cầu liên hệ đang chờ phản hồi.");

        contactRequest.Status = (int)ContactRequestStatus.Cancelled;
        contactRequest.UpdatedAt = DateTime.UtcNow;
        contactRequest.UpdatedBy = familyUserId;
        await repository.SaveChangesAsync();

        return Map(contactRequest, isFamilyViewer: true);
    }

    public async Task<ContactRequestResponse> RespondAsync(
        Guid caregiverUserId, Guid contactRequestId, RespondContactRequestRequest request)
    {
        var caregiver = await RequireCaregiverAsync(caregiverUserId);
        var contactRequest = await repository.GetForCaregiverAsync(contactRequestId, caregiver.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu liên hệ.");

        if ((ContactRequestStatus)contactRequest.Status != ContactRequestStatus.Pending)
            throw new InvalidOperationException("Yêu cầu liên hệ này đã được xử lý.");

        if (request.Action is not (int)ContactRequestStatus.Accepted and not (int)ContactRequestStatus.Rejected)
            throw new ArgumentException("Action chỉ được là 1 (Accepted) hoặc 2 (Rejected).");

        var status = (ContactRequestStatus)request.Action;
        var responseMessage = NormalizeMessage(request.ResponseMessage, "Phản hồi");
        if (status == ContactRequestStatus.Rejected && string.IsNullOrWhiteSpace(responseMessage))
            throw new ArgumentException("Vui lòng nhập lý do từ chối yêu cầu liên hệ.");

        var now = DateTime.UtcNow;
        contactRequest.Status = (int)status;
        contactRequest.ResponseMessage = responseMessage;
        contactRequest.RespondedAt = now;
        contactRequest.UpdatedAt = now;
        contactRequest.UpdatedBy = caregiverUserId;
        await repository.SaveChangesAsync();

        if (status == ContactRequestStatus.Accepted)
        {
            var conversation = await communicationService.GetOrCreateConversationAsync(caregiverUserId, contactRequest.FamilyProfile.UserId);
            var message = await communicationService.SendMessageAsync(new SendMessageDto
            {
                ConversationId = conversation.Id,
                Content = "Yêu cầu liên hệ đã được chấp nhận. Bạn có thể bắt đầu trao đổi.",
                MessageType = 3
            }, caregiverUserId);
            await communicationService.BroadcastPersistedMessageAsync(message.Id);
        }

        var wasAccepted = status == ContactRequestStatus.Accepted;
        await notificationService.createNotification(
            contactRequest.FamilyProfile.UserId,
            wasAccepted ? "Yêu cầu liên hệ đã được chấp nhận" : "Yêu cầu liên hệ đã bị từ chối",
            wasAccepted
                ? $"{GetFullName(caregiver.User)} đã chấp nhận yêu cầu liên hệ của bạn."
                : $"{GetFullName(caregiver.User)} đã từ chối yêu cầu liên hệ của bạn.",
            wasAccepted ? NotificationTypes.FamilyContactRequestAccepted : NotificationTypes.FamilyContactRequestRejected,
            contactRequest.Id,
            "ContactRequest",
            caregiverUserId);

        return Map(contactRequest, isFamilyViewer: false);
    }

    private async Task<FamilyProfile> RequireFamilyAsync(Guid userId) =>
        await repository.GetFamilyProfileAsync(userId)
        ?? throw new InvalidOperationException("Tài khoản chưa hoàn tất hồ sơ Family.");

    private async Task<CaregiverProfile> RequireCaregiverAsync(Guid userId)
    {
        var caregiver = await repository.GetCaregiverProfileAsyncByUserIdAsync(userId);
        return caregiver ?? throw new InvalidOperationException("Tài khoản chưa hoàn tất hồ sơ Caregiver hoặc không còn hoạt động.");
    }

    private static (int Page, int PageSize, int? Status) ValidateQuery(ContactRequestListQuery query)
    {
        var page = Math.Max(1, query.Page);
        var pageSize = Math.Clamp(query.PageSize, 1, 50);
        if (query.Status.HasValue && !Enum.IsDefined(typeof(ContactRequestStatus), query.Status.Value))
            throw new ArgumentException("Status không hợp lệ.");
        return (page, pageSize, query.Status);
    }

    private ContactRequestResponse Map(ContactRequest contactRequest, bool isFamilyViewer)
    {
        var status = (ContactRequestStatus)contactRequest.Status;
        return new ContactRequestResponse
        {
            Id = contactRequest.Id,
            Status = contactRequest.Status,
            StatusLabel = GetStatusLabel(status),
            Message = contactRequest.Message,
            ResponseMessage = contactRequest.ResponseMessage,
            CreatedAt = contactRequest.CreatedAt,
            RespondedAt = contactRequest.RespondedAt,
            UpdatedAt = contactRequest.UpdatedAt,
            CanCancel = isFamilyViewer && status == ContactRequestStatus.Pending,
            CanRespond = !isFamilyViewer && status == ContactRequestStatus.Pending,
            Family = MapParty(contactRequest.FamilyProfile),
            Caregiver = MapParty(contactRequest.CaregiverProfile)
        };
    }

    private ContactRequestPartyResponse MapParty(FamilyProfile profile) => new()
    {
        ProfileId = profile.Id,
        UserId = profile.UserId,
        FullName = GetFullName(profile.User),
        AvatarUrl = avatarUrlResolver.Resolve(profile.User.AvatarUrl),
        City = profile.User.City,
        District = profile.User.District
    };

    private ContactRequestPartyResponse MapParty(CaregiverProfile profile) => new()
    {
        ProfileId = profile.Id,
        UserId = profile.UserId,
        FullName = GetFullName(profile.User),
        AvatarUrl = avatarUrlResolver.Resolve(profile.User.AvatarUrl),
        City = profile.User.City,
        District = profile.User.District
    };

    private static string? NormalizeMessage(string? value, string fieldName)
    {
        if (string.IsNullOrWhiteSpace(value)) return null;
        var normalized = value.Trim();
        if (normalized.Length > 1000)
            throw new ArgumentException($"{fieldName} không được vượt quá 1000 ký tự.");
        return normalized;
    }

    private static string GetFullName(User user) => $"{user.FirstName} {user.LastName}".Trim();

    private static string GetStatusLabel(ContactRequestStatus status) => status switch
    {
        ContactRequestStatus.Pending => "Chờ phản hồi",
        ContactRequestStatus.Accepted => "Đã chấp nhận",
        ContactRequestStatus.Rejected => "Đã từ chối",
        ContactRequestStatus.Cancelled => "Đã hủy",
        _ => "Không xác định"
    };
}
