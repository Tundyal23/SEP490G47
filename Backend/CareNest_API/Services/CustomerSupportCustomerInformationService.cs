using CareNest_API.DTOs.CustomerSupport;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CustomerSupportCustomerInformationService(
    ICustomerSupportCustomerInformationRepository repository,
    IAuditLogService auditLogService,
    IAvatarUrlResolver avatarUrlResolver) : ICustomerSupportCustomerInformationService
{
    public async Task<CustomerInformationLookupResponse> SearchCustomersAsync(CustomerInformationSearchQuery query)
    {
        ValidateSearchQuery(query);
        var (items, total) = await repository.SearchCustomersAsync(query);
        return new CustomerInformationLookupResponse
        {
            Total = total,
            Page = query.Page,
            PageSize = query.PageSize,
            Items = items.Select(MapCustomer).ToList()
        };
    }

    public async Task<CustomerInformationOverviewResponse> GetOverviewAsync(Guid customerUserId, Guid supportUserId)
    {
        var customer = await GetRequiredCustomerAsync(customerUserId);
        var summary = await repository.GetSummaryAsync(customerUserId);

        auditLogService.Record(
            supportUserId,
            CustomerSupportCustomerInformationAuditActions.OverviewViewed,
            "User",
            customerUserId,
            newValue: new { sections = new[] { "overview", "profile", "summary" } });
        await repository.SaveChangesAsync();

        return new CustomerInformationOverviewResponse
        {
            Customer = MapCustomer(customer),
            Profile = MapProfile(customer),
            Summary = new CustomerInformationSummaryResponse
            {
                CareRequestCount = summary.CareRequests,
                ApplicationCount = summary.Applications,
                ContractCount = summary.Contracts,
                NotificationCount = summary.Notifications,
                UnreadNotificationCount = summary.UnreadNotifications
            }
        };
    }

    public async Task<CustomerInformationPageResponse<CustomerInformationCareRequestResponse>> GetCareRequestsAsync(
        Guid customerUserId,
        CustomerInformationPageQuery query)
    {
        await EnsureCustomerExistsAsync(customerUserId);
        ValidatePageQuery(query);
        var (items, total) = await repository.GetCareRequestsAsync(customerUserId, query);
        return CreatePage(total, query, items.Select(request => MapCareRequest(request, customerUserId)).ToList());
    }

    public async Task<CustomerInformationPageResponse<CustomerInformationApplicationResponse>> GetApplicationsAsync(
        Guid customerUserId,
        CustomerInformationPageQuery query)
    {
        await EnsureCustomerExistsAsync(customerUserId);
        ValidatePageQuery(query);
        var (items, total) = await repository.GetApplicationsAsync(customerUserId, query);
        return CreatePage(total, query, items.Select(application => MapApplication(application, customerUserId)).ToList());
    }

    public async Task<CustomerInformationPageResponse<CustomerInformationContractResponse>> GetContractsAsync(
        Guid customerUserId,
        CustomerInformationPageQuery query)
    {
        await EnsureCustomerExistsAsync(customerUserId);
        ValidatePageQuery(query);
        var (items, total) = await repository.GetContractsAsync(customerUserId, query);
        return CreatePage(total, query, items.Select(contract => MapContract(contract, customerUserId)).ToList());
    }

    public async Task<CustomerInformationPageResponse<CustomerInformationNotificationResponse>> GetNotificationsAsync(
        Guid customerUserId,
        CustomerInformationPageQuery query)
    {
        await EnsureCustomerExistsAsync(customerUserId);
        ValidatePageQuery(query);
        var (items, total) = await repository.GetNotificationsAsync(customerUserId, query);
        return CreatePage(total, query, items.Select(MapNotification).ToList());
    }

    private async Task<User> GetRequiredCustomerAsync(Guid customerUserId) =>
        await repository.GetCustomerWithProfileAsync(customerUserId)
        ?? throw new KeyNotFoundException("Không tìm thấy khách hàng Family hoặc Caregiver.");

    private async Task EnsureCustomerExistsAsync(Guid customerUserId) =>
        _ = await GetRequiredCustomerAsync(customerUserId);

    private static void ValidateSearchQuery(CustomerInformationSearchQuery query)
    {
        if (query.Search?.Trim().Length > 200)
            throw new ArgumentException("Từ khóa tìm kiếm không được vượt quá 200 ký tự.");

        query.NormalizedRole = NormalizeRole(query.Role);
        query.StatusValue = NormalizeAccountStatus(query.Status);
        query.Page = Math.Max(query.Page, 1);
        query.PageSize = Math.Clamp(query.PageSize, 1, 100);
    }

    private static void ValidatePageQuery(CustomerInformationPageQuery query)
    {
        query.Page = Math.Max(query.Page, 1);
        query.PageSize = Math.Clamp(query.PageSize, 1, 100);
    }

    private static string? NormalizeRole(string? role)
    {
        if (string.IsNullOrWhiteSpace(role))
            return null;

        return role.Trim().ToLowerInvariant() switch
        {
            "family" => "Family",
            "caregiver" => "Caregiver",
            _ => throw new ArgumentException("Role không hợp lệ. Dùng family hoặc caregiver.")
        };
    }

    private static int? NormalizeAccountStatus(string? status)
    {
        if (string.IsNullOrWhiteSpace(status))
            return null;

        return status.Trim().ToLowerInvariant() switch
        {
            "active" => (int)UserStatus.Active,
            "inactive" => (int)UserStatus.Inactive,
            "pending" => (int)UserStatus.Pending,
            "banned" => (int)UserStatus.Banned,
            _ => throw new ArgumentException("Status không hợp lệ. Dùng active, inactive, pending hoặc banned.")
        };
    }

    private CustomerInformationCustomerResponse MapCustomer(User user) => new()
    {
        Id = user.Id,
        FullName = $"{user.FirstName} {user.LastName}".Trim(),
        Email = user.Email,
        PhoneNumber = user.PhoneNumber,
        AvatarUrl = avatarUrlResolver.Resolve(user.AvatarUrl),
        Roles = user.UserRoles
            .Where(userRole => !userRole.IsDeleted && !userRole.Role.IsDeleted)
            .Select(userRole => userRole.Role.Name)
            .OrderBy(role => role)
            .ToList(),
        Status = user.Status,
        StatusLabel = GetAccountStatusLabel(user.Status),
        EmailConfirmed = user.EmailConfirmed,
        LastLoginAt = user.LastLoginAt,
        CreatedAt = user.CreatedAt
    };

    private static CustomerInformationProfileResponse MapProfile(User user)
    {
        var familyProfile = user.FamilyProfile is { IsDeleted: false } family
            ? new CustomerInformationFamilyProfileResponse
            {
                FamilyDescription = family.FamilyDescription,
                NumberOfElders = family.NumberOfElders
            }
            : null;

        var caregiverProfile = user.CaregiverProfileUser is { IsDeleted: false } caregiver
            ? new CustomerInformationCaregiverProfileResponse
            {
                Bio = caregiver.Bio,
                YearsOfExperience = caregiver.YearsOfExperience,
                EducationLevel = caregiver.EducationLevel,
                EducationLevelLabel = GetEducationLevelLabel(caregiver.EducationLevel),
                ExpectedRateMin = caregiver.ExpectedRateMin,
                ExpectedRateMax = caregiver.ExpectedRateMax,
                RateType = caregiver.RateType,
                VerificationStatus = caregiver.VerificationStatus,
                VerificationStatusLabel = GetVerificationStatusLabel(caregiver.VerificationStatus),
                VerifiedAt = caregiver.VerifiedAt,
                AverageRating = caregiver.AverageRating,
                TotalReviews = caregiver.TotalReviews,
                ProfileCompleteness = caregiver.ProfileCompleteness,
                Skills = caregiver.CaregiverSkills
                    .Where(skill => !skill.IsDeleted && !skill.Skill.IsDeleted)
                    .OrderBy(skill => skill.Skill.Name)
                    .Select(skill => new CustomerInformationSkillResponse
                    {
                        Name = skill.Skill.Name,
                        Category = skill.Skill.Category,
                        ProficiencyLevel = skill.ProficiencyLevel
                    })
                    .ToList()
            }
            : null;

        return new CustomerInformationProfileResponse
        {
            Family = familyProfile,
            Caregiver = caregiverProfile
        };
    }

    private static CustomerInformationCareRequestResponse MapCareRequest(CareRequest request, Guid customerUserId) => new()
    {
        Id = request.Id,
        Relationship = request.FamilyProfile.UserId == customerUserId ? "created" : "applied",
        Title = request.Title,
        City = request.City,
        District = request.District,
        Location = request.Location,
        Status = request.Status,
        StatusLabel = GetCareRequestStatusLabel(request.Status),
        ModerationStatus = request.ModerationStatus,
        ModerationStatusLabel = GetModerationStatusLabel(request.ModerationStatus),
        CreatedAt = request.CreatedAt,
        PublishedAt = request.PublishedAt
    };

    private static CustomerInformationApplicationResponse MapApplication(CareApplication application, Guid customerUserId) => new()
    {
        Id = application.Id,
        Relationship = application.CaregiverProfile.UserId == customerUserId ? "submitted" : "received",
        Status = application.Status,
        StatusLabel = GetApplicationStatusLabel(application.Status),
        RejectionReason = application.RejectionReason,
        CreatedAt = application.CreatedAt,
        ReviewedAt = application.ReviewedAt,
        WithdrawnAt = application.WithdrawnAt,
        CareRequestId = application.CareRequestId,
        CareRequestTitle = application.CareRequest.Title,
        Family = MapParty(application.CareRequest.FamilyProfile.User),
        Caregiver = MapParty(application.CaregiverProfile.User)
    };

    private static CustomerInformationContractResponse MapContract(Contract contract, Guid customerUserId)
    {
        var booking = contract.BookingRecord;
        return new CustomerInformationContractResponse
        {
            Id = contract.Id,
            BookingRecordId = booking.Id,
            Relationship = booking.FamilyProfile.UserId == customerUserId ? "family" : "caregiver",
            Status = contract.Status,
            SignedByFamily = contract.SignedByFamily,
            SignedByCaregiver = contract.SignedByCaregiver,
            SignatureState = contract.SignedByFamily && contract.SignedByCaregiver ? "fully_signed" : "pending_signature",
            Lifecycle = GetContractLifecycle(contract),
            StartDate = booking.StartDate,
            EndDate = booking.EndDate,
            CreatedAt = contract.CreatedAt,
            CareRequestTitle = booking.CareApplication.CareRequest.Title,
            Family = MapParty(booking.FamilyProfile.User),
            Caregiver = MapParty(booking.CaregiverProfile.User)
        };
    }

    private static CustomerInformationNotificationResponse MapNotification(Notification notification) => new()
    {
        Id = notification.Id,
        Title = notification.Title,
        Content = notification.Content,
        Type = notification.Type,
        TypeLabel = NotificationTypes.getLabel(notification.Type),
        IsRead = notification.IsRead,
        CreatedAt = notification.CreatedAt,
        ReadAt = notification.ReadAt,
        RelatedEntityId = notification.RelatedEntityId,
        RelatedEntityType = notification.RelatedEntityType
    };

    private static CustomerInformationPartyResponse MapParty(User user) => new()
    {
        UserId = user.Id,
        FullName = $"{user.FirstName} {user.LastName}".Trim(),
        Email = user.Email,
        PhoneNumber = user.PhoneNumber
    };

    private static CustomerInformationPageResponse<T> CreatePage<T>(int total, CustomerInformationPageQuery query, IReadOnlyList<T> items) => new()
    {
        Total = total,
        Page = query.Page,
        PageSize = query.PageSize,
        Items = items
    };

    private static string GetAccountStatusLabel(int status) => status switch
    {
        (int)UserStatus.Active => "Đang hoạt động",
        (int)UserStatus.Inactive => "Đã vô hiệu hóa",
        (int)UserStatus.Pending => "Chờ xác thực",
        (int)UserStatus.Banned => "Bị cấm",
        _ => "Không xác định"
    };

    private static string GetEducationLevelLabel(int? value) => value switch
    {
        (int)EducationLevel.HighSchool => "Trung học phổ thông",
        (int)EducationLevel.College => "Cao đẳng",
        (int)EducationLevel.Bachelor => "Đại học",
        (int)EducationLevel.Master => "Sau đại học",
        (int)EducationLevel.Other => "Khác",
        _ => "Chưa cập nhật"
    };

    private static string GetVerificationStatusLabel(int status) => status switch
    {
        (int)VerificationStatus.NotSubmitted => "Chưa gửi xác minh",
        (int)VerificationStatus.Pending => "Chờ xác minh",
        (int)VerificationStatus.Approved => "Đã xác minh",
        (int)VerificationStatus.Rejected => "Bị từ chối",
        _ => "Không xác định"
    };

    private static string GetCareRequestStatusLabel(int status) => status switch
    {
        (int)CareRequestStatus.Public => "Công khai",
        (int)CareRequestStatus.Hidden => "Đã ẩn",
        (int)CareRequestStatus.Expired => "Đã hết hạn",
        _ => "Không xác định"
    };

    private static string GetModerationStatusLabel(int status) => status switch
    {
        (int)CareRequestModerationStatus.Pending => "Chờ duyệt",
        (int)CareRequestModerationStatus.Rejected => "Bị từ chối",
        (int)CareRequestModerationStatus.Approved => "Đã duyệt",
        _ => "Không xác định"
    };

    private static string GetApplicationStatusLabel(int status) => status switch
    {
        (int)CareApplicationStatus.Pending => "Chờ xử lý",
        (int)CareApplicationStatus.Approved => "Đã chấp nhận",
        (int)CareApplicationStatus.Rejected => "Bị từ chối",
        (int)CareApplicationStatus.Withdrawn => "Đã rút",
        _ => "Không xác định"
    };

    private static string GetContractLifecycle(Contract contract)
    {
        if (!contract.SignedByFamily || !contract.SignedByCaregiver)
            return "pending_signature";

        var currentDate = DateOnly.FromDateTime(DateTime.UtcNow);
        var booking = contract.BookingRecord;
        if (booking.StartDate > currentDate)
            return "upcoming";
        if (booking.EndDate.HasValue && booking.EndDate.Value < currentDate)
            return "completed";
        return "active";
    }
}
