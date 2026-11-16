using CareNest_API.DTOs.Subcription;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class ManagerSubscriptionPlanService : IManagerSubscriptionPlanService
{
    private readonly IManagerSubscriptionPlanRepository _repository;
    private readonly IAuditLogService _auditLogService;

    public ManagerSubscriptionPlanService(
        IManagerSubscriptionPlanRepository repository,
        IAuditLogService auditLogService)
    {
        _repository = repository;
        _auditLogService = auditLogService;
    }

    public async Task<ManagerSubscriptionPlanListResponse> GetPlansAsync(ManagerSubscriptionPlanListQuery query)
    {
        ValidateListQuery(query);
        var plans = await _repository.GetPlansAsync();
        var filteredPlans = plans
            .Select(plan => new { Plan = plan, Metadata = GetMetadata(plan) })
            .Where(item => !query.IsActive.HasValue || item.Plan.IsActive == query.IsActive.Value)
            .Where(item => string.IsNullOrWhiteSpace(query.TargetRole) || item.Metadata.TargetRole == query.TargetRole)
            .Where(item => string.IsNullOrWhiteSpace(query.Search) || MatchesSearch(item.Plan, item.Metadata, query.Search))
            .ToList();

        var subscriberCounts = await _repository.GetActiveSubscriberCountsAsync(
            filteredPlans.Select(item => item.Plan.Id).ToList(),
            DateTime.UtcNow);
        var total = filteredPlans.Count;
        var items = filteredPlans
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .Select(item => MapListItem(item.Plan, item.Metadata, subscriberCounts))
            .ToList();

        return new ManagerSubscriptionPlanListResponse
        {
            Total = total,
            Page = query.Page,
            PageSize = query.PageSize,
            Items = items
        };
    }

    public async Task<ManagerSubscriptionPlanDetailResponse?> GetPlanDetailAsync(Guid id)
    {
        var plan = await _repository.GetPlanByIdAsync(id);
        if (plan == null)
            return null;

        var counts = await _repository.GetActiveSubscriberCountsAsync([plan.Id], DateTime.UtcNow);
        return MapDetail(plan, GetMetadata(plan), counts);
    }

    public async Task<ManagerSubscriptionPlanDetailResponse> CreatePlanAsync(
        Guid managerUserId,
        ManagerSubscriptionPlanUpsertRequest request)
    {
        var normalized = ValidateAndNormalizeRequest(request);
        if (await _repository.ExistsNameAsync(normalized.Name))
            throw new InvalidOperationException("Tên gói dịch vụ đã tồn tại.");

        var plan = new SubscriptionPlan
        {
            Id = Guid.NewGuid(),
            Name = normalized.Name,
            Description = normalized.Description,
            Price = normalized.Price,
            DurationDays = normalized.DurationDays,
            Features = SerializeMetadata(normalized),
            CanUseRecommendation = normalized.CanUseRecommendation,
            IsActive = normalized.IsActive,
            IsDeleted = false,
            SortOrder = await _repository.GetNextSortOrderAsync(),
            CreatedAt = DateTime.UtcNow,
            CreatedBy = managerUserId
        };

        _repository.Add(plan);
        _auditLogService.Record(
            managerUserId,
            ManagerAuditActions.SubscriptionPlanCreated,
            "SubscriptionPlan",
            plan.Id,
            newValue: ToAuditSnapshot(plan));
        await _repository.SaveChangesAsync();

        return await GetPlanDetailAsync(plan.Id)
            ?? throw new InvalidOperationException("Không thể tạo gói subscription.");
    }

    public async Task<ManagerSubscriptionPlanDetailResponse> UpdatePlanAsync(
        Guid id,
        Guid managerUserId,
        ManagerSubscriptionPlanUpsertRequest request)
    {
        var normalized = ValidateAndNormalizeRequest(request);
        var plan = await _repository.GetPlanForUpdateAsync(id)
            ?? throw new KeyNotFoundException("Không tìm thấy gói subscription.");

        var existingMetadata = GetMetadata(plan);
        if (existingMetadata.TargetRole != "Unknown" && normalized.TargetRole != existingMetadata.TargetRole)
            throw new InvalidOperationException("Không thể đổi đối tượng sử dụng của gói đã tạo. Vui lòng tạo gói mới cho vai trò khác.");

        if (await _repository.ExistsNameAsync(normalized.Name, plan.Id))
            throw new InvalidOperationException("Tên gói dịch vụ đã tồn tại.");

        var oldValue = ToAuditSnapshot(plan);
        plan.Name = normalized.Name;
        plan.Description = normalized.Description;
        plan.Price = normalized.Price;
        plan.DurationDays = normalized.DurationDays;
        plan.Features = SerializeMetadata(normalized, existingMetadata.Code);
        plan.CanUseRecommendation = normalized.CanUseRecommendation;
        plan.IsActive = normalized.IsActive;
        plan.UpdatedAt = DateTime.UtcNow;
        plan.UpdatedBy = managerUserId;

        _auditLogService.Record(
            managerUserId,
            ManagerAuditActions.SubscriptionPlanUpdated,
            "SubscriptionPlan",
            plan.Id,
            oldValue,
            ToAuditSnapshot(plan));
        await _repository.SaveChangesAsync();

        return await GetPlanDetailAsync(plan.Id)
            ?? throw new InvalidOperationException("Không thể cập nhật gói subscription.");
    }

    public async Task<ManagerSubscriptionPlanDetailResponse> UpdatePlanStatusAsync(
        Guid id,
        Guid managerUserId,
        bool isActive)
    {
        var plan = await _repository.GetPlanForUpdateAsync(id)
            ?? throw new KeyNotFoundException("Không tìm thấy gói subscription.");

        if (plan.IsActive != isActive)
        {
            var oldValue = new { plan.IsActive };
            plan.IsActive = isActive;
            plan.UpdatedAt = DateTime.UtcNow;
            plan.UpdatedBy = managerUserId;
            _auditLogService.Record(
                managerUserId,
                ManagerAuditActions.SubscriptionPlanStatusChanged,
                "SubscriptionPlan",
                plan.Id,
                oldValue,
                new { plan.IsActive });
            await _repository.SaveChangesAsync();
        }

        return await GetPlanDetailAsync(plan.Id)
            ?? throw new InvalidOperationException("Không thể cập nhật trạng thái gói subscription.");
    }

    public async Task<IReadOnlyList<ManagerSubscriptionPlanListItemResponse>> UpdateDisplayOrderAsync(
        Guid managerUserId,
        ManagerSubscriptionPlanDisplayOrderRequest request)
    {
        ValidateDisplayOrderRequest(request);
        var requestedIds = request.Items.Select(item => item.Id).ToList();
        var plans = await _repository.GetPlansForUpdateAsync(requestedIds);
        if (plans.Count != requestedIds.Count)
            throw new KeyNotFoundException("Có gói subscription không tồn tại hoặc đã bị xóa.");

        var requestedOrders = request.Items.ToDictionary(item => item.Id, item => item.SortOrder);
        foreach (var plan in plans)
        {
            var newOrder = requestedOrders[plan.Id];
            if (plan.SortOrder == newOrder)
                continue;

            var oldValue = new { plan.SortOrder };
            plan.SortOrder = newOrder;
            plan.UpdatedAt = DateTime.UtcNow;
            plan.UpdatedBy = managerUserId;
            _auditLogService.Record(
                managerUserId,
                ManagerAuditActions.SubscriptionPlanDisplayOrderChanged,
                "SubscriptionPlan",
                plan.Id,
                oldValue,
                new { plan.SortOrder });
        }

        await _repository.SaveChangesAsync();
        var refreshedPlans = await _repository.GetPlansAsync();
        var refreshedCounts = await _repository.GetActiveSubscriberCountsAsync(
            refreshedPlans.Select(plan => plan.Id).ToList(),
            DateTime.UtcNow);
        return refreshedPlans
            .Select(plan => MapListItem(plan, GetMetadata(plan), refreshedCounts))
            .ToList();
    }

    private static void ValidateListQuery(ManagerSubscriptionPlanListQuery query)
    {
        if (!string.IsNullOrWhiteSpace(query.TargetRole))
            query.TargetRole = NormalizeTargetRole(query.TargetRole);

        query.Search = string.IsNullOrWhiteSpace(query.Search) ? null : query.Search.Trim();
        query.Page = Math.Max(query.Page, 1);
        query.PageSize = Math.Clamp(query.PageSize, 1, 100);
    }

    private static ManagerSubscriptionPlanUpsertRequest ValidateAndNormalizeRequest(ManagerSubscriptionPlanUpsertRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Name) || request.Name.Trim().Length is < 2 or > 100)
            throw new InvalidOperationException("Tên gói dịch vụ phải có từ 2 đến 100 ký tự.");
        if (request.Description?.Trim().Length > 500)
            throw new InvalidOperationException("Mô tả gói dịch vụ không được quá 500 ký tự.");
        if (request.Price < 0)
            throw new InvalidOperationException("Giá gói dịch vụ không được âm.");
        if (request.DurationDays is < 1 or > 3650)
            throw new InvalidOperationException("Thời hạn gói dịch vụ phải từ 1 đến 3650 ngày.");

        var features = SubscriptionPlanMetadataHelper.NormalizeFeatures(request.Features);
        if (features.Count == 0)
            throw new InvalidOperationException("Phải có ít nhất một quyền lợi cho gói subscription.");
        if (features.Any(feature => feature.Length > 500))
            throw new InvalidOperationException("Mỗi quyền lợi không được quá 500 ký tự.");
        if (request.Benefits.MonthlyCareRequestLimit is < 0 or > 1000 ||
            request.Benefits.MonthlyContactRequestLimit is < 0 or > 1000 ||
            request.Benefits.MonthlyApplicationLimit is < 0 or > 1000 ||
            request.Benefits.ListingDurationDays is < 0 or > 3650)
            throw new InvalidOperationException("Thông tin quyền lợi của gói không hợp lệ.");

        var targetRole = NormalizeTargetRole(request.TargetRole);
        return new ManagerSubscriptionPlanUpsertRequest
        {
            Name = request.Name.Trim(),
            Description = string.IsNullOrWhiteSpace(request.Description) ? null : request.Description.Trim(),
            TargetRole = targetRole,
            Price = request.Price,
            DurationDays = request.DurationDays,
            Features = features,
            Benefits = new ManagerSubscriptionPlanBenefitRequest
            {
                MonthlyCareRequestLimit = targetRole == "Family" ? request.Benefits.MonthlyCareRequestLimit : 0,
                MonthlyContactRequestLimit = targetRole == "Family" ? request.Benefits.MonthlyContactRequestLimit : 0,
                MonthlyApplicationLimit = targetRole == "Caregiver" ? request.Benefits.MonthlyApplicationLimit : 0,
                ListingDurationDays = targetRole == "Family" ? request.Benefits.ListingDurationDays : 0,
                FeaturedBadge = targetRole == "Caregiver" && request.Benefits.FeaturedBadge,
                SearchPriority = targetRole == "Caregiver" && request.Benefits.SearchPriority
            },
            CanUseRecommendation = request.CanUseRecommendation,
            IsActive = request.IsActive
        };
    }

    private static void ValidateDisplayOrderRequest(ManagerSubscriptionPlanDisplayOrderRequest request)
    {
        if (request.Items.Count == 0 || request.Items.Any(item => item.Id == Guid.Empty || item.SortOrder < 0))
            throw new InvalidOperationException("Danh sách thứ tự hiển thị không hợp lệ.");
        if (request.Items.Select(item => item.Id).Distinct().Count() != request.Items.Count)
            throw new InvalidOperationException("Mỗi gói subscription chỉ được xuất hiện một lần.");
        if (request.Items.Select(item => item.SortOrder).Distinct().Count() != request.Items.Count)
            throw new InvalidOperationException("Thứ tự hiển thị của các gói không được trùng nhau.");
    }

    private static SubscriptionPlanMetadata GetMetadata(SubscriptionPlan plan)
    {
        var metadata = SubscriptionPlanMetadataHelper.TryParse(plan.Features);
        var targetRole = metadata?.TargetRole is { Length: > 0 }
            ? SubscriptionPlanMetadataHelper.NormalizeTargetRole(metadata.TargetRole)
            : "Unknown";
        return new SubscriptionPlanMetadata
        {
            Code = SubscriptionPlanMetadataHelper.NormalizeCode(metadata?.Code, targetRole, plan.Name),
            TargetRole = targetRole,
            Features = metadata?.Features ?? [],
            Benefits = metadata?.Benefits ?? new SubscriptionBenefitResponse
            {
                CanUseRecommendation = plan.CanUseRecommendation
            }
        };
    }

    private static string SerializeMetadata(ManagerSubscriptionPlanUpsertRequest request, string? existingCode = null) =>
        SubscriptionPlanMetadataHelper.Serialize(new SubscriptionPlanMetadata
        {
            Code = SubscriptionPlanMetadataHelper.NormalizeCode(existingCode, request.TargetRole, request.Name),
            TargetRole = request.TargetRole,
            Features = request.Features,
            Benefits = new SubscriptionBenefitResponse
            {
                MonthlyCareRequestLimit = request.Benefits.MonthlyCareRequestLimit,
                MonthlyContactRequestLimit = request.Benefits.MonthlyContactRequestLimit,
                MonthlyApplicationLimit = request.Benefits.MonthlyApplicationLimit,
                FeaturedBadge = request.Benefits.FeaturedBadge,
                SearchPriority = request.Benefits.SearchPriority,
                ListingDurationDays = request.Benefits.ListingDurationDays,
                CanUseRecommendation = request.CanUseRecommendation
            }
        });

    private static ManagerSubscriptionPlanListItemResponse MapListItem(
        SubscriptionPlan plan,
        SubscriptionPlanMetadata metadata,
        IReadOnlyDictionary<Guid, int> subscriberCounts) => new()
        {
            Id = plan.Id,
            Code = metadata.Code,
            TargetRole = metadata.TargetRole,
            Name = plan.Name,
            Price = plan.Price,
            DurationDays = plan.DurationDays,
            SortOrder = plan.SortOrder,
            IsActive = plan.IsActive,
            FeatureCount = metadata.Features.Count,
            ActiveSubscriberCount = subscriberCounts.GetValueOrDefault(plan.Id),
            CanUseRecommendation = plan.CanUseRecommendation,
            CreatedAt = plan.CreatedAt,
            UpdatedAt = plan.UpdatedAt
        };

    private static ManagerSubscriptionPlanDetailResponse MapDetail(
        SubscriptionPlan plan,
        SubscriptionPlanMetadata metadata,
        IReadOnlyDictionary<Guid, int> subscriberCounts)
    {
        var listItem = MapListItem(plan, metadata, subscriberCounts);
        return new ManagerSubscriptionPlanDetailResponse
        {
            Id = listItem.Id,
            Code = listItem.Code,
            TargetRole = listItem.TargetRole,
            Name = listItem.Name,
            Price = listItem.Price,
            DurationDays = listItem.DurationDays,
            SortOrder = listItem.SortOrder,
            IsActive = listItem.IsActive,
            FeatureCount = listItem.FeatureCount,
            ActiveSubscriberCount = listItem.ActiveSubscriberCount,
            CanUseRecommendation = listItem.CanUseRecommendation,
            CreatedAt = listItem.CreatedAt,
            UpdatedAt = listItem.UpdatedAt,
            Description = plan.Description,
            Features = metadata.Features,
            Benefits = metadata.Benefits
        };
    }

    private static bool MatchesSearch(SubscriptionPlan plan, SubscriptionPlanMetadata metadata, string search) =>
        plan.Name.Contains(search, StringComparison.OrdinalIgnoreCase) ||
        (plan.Description?.Contains(search, StringComparison.OrdinalIgnoreCase) ?? false) ||
        metadata.Code.Contains(search, StringComparison.OrdinalIgnoreCase);

    private static string NormalizeTargetRole(string? targetRole)
    {
        var normalized = SubscriptionPlanMetadataHelper.NormalizeTargetRole(targetRole);
        if (normalized == "Unknown")
            throw new InvalidOperationException("TargetRole chỉ được là Family hoặc Caregiver.");
        return normalized;
    }

    private static object ToAuditSnapshot(SubscriptionPlan plan) => new
    {
        plan.Name,
        plan.Description,
        plan.Price,
        plan.DurationDays,
        plan.Features,
        plan.CanUseRecommendation,
        plan.IsActive,
        plan.SortOrder
    };
}
