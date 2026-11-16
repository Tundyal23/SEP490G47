using CareNest_API.DTOs.Subcription;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using System.Globalization;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace CareNest_API.Services;
    public class SubscriptionService : ISubscriptionService
{
    private readonly ISubscriptionRepository _subscriptionRepo;
    private readonly IUserRepository _userRepo;
    private readonly INotificationService _notificationService;
    private readonly ICassoService _cassoService;
    private readonly IPayOsService _payOsService;
    private readonly PayOsOptions _payOsOptions;
    private readonly ILogger<SubscriptionService> _logger;

    public SubscriptionService(
        ISubscriptionRepository subscriptionRepo,
        IUserRepository userRepository,
        INotificationService notificationService,
        ICassoService cassoService,
        IPayOsService payOsService,
        IOptions<PayOsOptions> payOsOptions,
        ILogger<SubscriptionService> logger)
    {
        _subscriptionRepo = subscriptionRepo;
        _userRepo = userRepository;
        _notificationService = notificationService;
        _cassoService = cassoService;
        _payOsService = payOsService;
        _payOsOptions = payOsOptions.Value;
        _logger = logger;
    }

    private async Task<string> requirePublicRole(Guid userId)
    {
        var roles = await _userRepo.GetRolesAsync(userId);
        if (roles.Count != 1 || (roles[0] != "Family" && roles[0] != "Caregiver"))
            throw new UnauthorizedAccessException("Chỉ Gia đình và Người chăm sóc được sử dụng chức năng này.");
        return roles[0];
    }

    public async Task<SubscriptionContextResponse> getContext(Guid userId)
    {
        var role = await requirePublicRole(userId);
        var current = await getCurrentSubscription(userId);
        var plans = await getPlans();
        var hasProfile = role == "Family" ? await _subscriptionRepo.hasFamilyProfile(userId) : await _subscriptionRepo.hasCaregiverProfile(userId);
        var canPurchase = hasProfile && current == null;
        return new SubscriptionContextResponse
        {
            Role = role, CurrentSubscription = current, HasRequiredProfile = hasProfile,
            PaymentAvailable = _payOsService.isConfigured() && hasPaymentReturnUrls(), CanPurchase = canPurchase,
            PurchaseBlockedReason = !hasProfile ? "Vui lòng hoàn thiện hồ sơ trước khi mua gói." : current != null ? "Bạn đang có gói còn hiệu lực. Vui lòng chờ hết hạn hoặc hủy gói hiện tại trước khi mua gói khác." : null,
            DefaultBenefits = role == "Family" ? SubscriptionBenefitResponse.FreeFamily : SubscriptionBenefitResponse.FreeCaregiver,
            Plans = plans.Where(p => p.TargetRole == role).ToList(),
            HasUnmappedPlans = plans.Any(p => p.TargetRole != "Family" && p.TargetRole != "Caregiver")
        };
    }

    public async Task<SubscriptionTransactionPageResponse> getTransactionPage(Guid userId, int page, int pageSize)
    {
        await requirePublicRole(userId);
        page = Math.Clamp(page, 1, 100000); pageSize = Math.Clamp(pageSize, 1, 50);
        await expirePendingTransactions(userId);
        var rows = await _subscriptionRepo.getTransactionPage(userId, (page - 1) * pageSize, pageSize + 1);
        var plans = await getPlans();
        var items = rows.Take(pageSize).Select(t => {
            var result = mapTransaction(t);
            var linked = t.UserSubscriptions.FirstOrDefault(s => !s.IsDeleted);
            result.PlanName = linked?.SubscriptionPlan?.Name ?? plans.FirstOrDefault(p => p.Code == tryExtractPlanCode(t.Description))?.Name;
            result.SubscriptionStartDate = linked?.StartDate; result.SubscriptionEndDate = linked?.EndDate;
            // Internal provider metadata and payment payloads are not user-facing descriptions.
            result.Description = null;
            return result;
        }).ToList();
        return new() { Items = items, Page = page, PageSize = pageSize, HasMore = rows.Count > pageSize };
    }

    public Task<UserSubscriptionResponse> subscribe(Guid userId, SubscribeRequest request) =>
        _subscriptionRepo.withUserLock(userId, () => subscribeCore(userId, request));

    public async Task<SubscriptionPaymentSessionResponse> createPayment(Guid userId, CreateSubscriptionPaymentRequest request)
    {
        Exception? failure = null;
        var result = await _subscriptionRepo.withUserLock<SubscriptionPaymentSessionResponse?>(userId, async () => {
            try { return await createPaymentCore(userId, request); }
            catch (InvalidOperationException ex) { failure = ex; return null; }
            catch (HttpRequestException ex) { failure = new InvalidOperationException("Cổng thanh toán chưa phản hồi. Phiên đang được giữ để kiểm tra lại, không cần tạo giao dịch khác.", ex); return null; }
            catch (TaskCanceledException ex) { failure = new InvalidOperationException("Cổng thanh toán phản hồi quá lâu. Vui lòng kiểm tra lại giao dịch trong lịch sử.", ex); return null; }
        });
        if (failure != null) throw failure;
        return result!;
    }

    public Task<UserSubscriptionResponse> cancelCurrentSubscription(Guid userId) =>
        _subscriptionRepo.withUserLock(userId, () => cancelCurrentCore(userId));
    public async Task<List<SubscriptionPlanResponse>> getPlans()
    {
        var plans = await _subscriptionRepo.getActivePlans();
        return plans
            .Select(mapPlan)
            .ToList();
    }

    public async Task<SubscriptionPlanResponse?> getPlanByCode(string code)
    {
        var normalizedCode = normalizeCode(code);
        var plans = await _subscriptionRepo.getActivePlans();
        var plan = plans.FirstOrDefault(p =>
            string.Equals(mapPlan(p).Code, normalizedCode, StringComparison.OrdinalIgnoreCase));
        if (plan == null)
            return null;
        return mapPlan(plan);
    }

    public async Task<UserSubscriptionResponse?> getCurrentSubscription(Guid userId)
    {
        await expireOldSubscriptions(userId);

        var subscription = await _subscriptionRepo.findCurrentSubscription(userId, DateTime.UtcNow);
        return subscription == null ? null : mapSubscription(subscription);
    }

    public async Task<List<UserSubscriptionResponse>> getHistory(Guid userId)
    {
        await expireOldSubscriptions(userId);

        var subscriptions = await _subscriptionRepo.getSubscriptionHistory(userId);
        return subscriptions.Select(mapSubscription).ToList();
    }

    public async Task<List<SubscriptionTransactionResponse>> getTransactionHistory(Guid userId)
    {
        await expirePendingTransactions(userId);
        var transactions = await _subscriptionRepo.getUserSubscriptionTransactions(userId);
        return transactions.Select(mapTransaction).ToList();
    }

    private async Task<UserSubscriptionResponse> subscribeCore(Guid userId, SubscribeRequest request)
    {
        await expireOldSubscriptions(userId);

        var plan = await _subscriptionRepo.findPlanById(request.SubscriptionPlanId)
            ?? throw new KeyNotFoundException("Không tìm thấy gói subscription hoặc gói đã ngừng hoạt động.");

        var planResponse = mapPlan(plan);
        await validatePlanOwnership(userId, planResponse.TargetRole);

        if (plan.Price != 0) throw new InvalidOperationException("Gói trả phí cần được xác nhận qua cổng thanh toán. Vui lòng tạo phiên thanh toán.");
        var currentSubscription = await _subscriptionRepo.findCurrentSubscription(userId, DateTime.UtcNow);
        if (currentSubscription != null)
            throw new InvalidOperationException("Bạn đang có gói subscription còn hiệu lực. Vui lòng hủy hoặc chờ gói hiện tại hết hạn.");

        var nowUtc = DateTime.UtcNow;
        var transaction = new Transaction
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            Amount = plan.Price,
            PaymentGatewayTransactionId = request.PaymentGatewayTransactionId?.Trim(),
            Status = 2,
            Description = $"Thanh toan goi {plan.Name}",
            Type = 1,
            CreatedAt = nowUtc,
            CompletedAt = nowUtc,
            CreatedBy = userId
        };

        var subscription = new UserSubscription
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            SubscriptionPlanId = plan.Id,
            StartDate = nowUtc,
            EndDate = nowUtc.AddDays(plan.DurationDays),
            Status = 1,
            PaymentTransactionId = transaction.Id,
            CreatedAt = nowUtc,
            CreatedBy = userId
        };

        _subscriptionRepo.addTransaction(transaction);
        _subscriptionRepo.addUserSubscription(subscription);
        await _subscriptionRepo.saveChanges();

        subscription.SubscriptionPlan = plan;
        subscription.PaymentTransaction = transaction;
        return mapSubscription(subscription);
    }

    private async Task<SubscriptionPaymentSessionResponse> createPaymentCore(Guid userId, CreateSubscriptionPaymentRequest request)
    {
        await expireOldSubscriptions(userId);
        await expirePendingTransactions(userId);

        var plan = await _subscriptionRepo.findPlanById(request.SubscriptionPlanId)
            ?? throw new KeyNotFoundException("Không tìm thấy gói subscription hoặc gói đã ngừng hoạt động.");

        var planResponse = mapPlan(plan);
        await validatePlanOwnership(userId, planResponse.TargetRole);

        var currentSubscription = await _subscriptionRepo.findCurrentSubscription(userId, DateTime.UtcNow);
        if (currentSubscription != null)
            throw new InvalidOperationException("Bạn đang có gói subscription còn hiệu lực. Vui lòng hủy hoặc chờ gói hiện tại hết hạn.");

        if (plan.Price <= 0) throw new InvalidOperationException("Gói miễn phí không cần thanh toán qua PayOS.");
        if (!_payOsService.isConfigured() || !hasPaymentReturnUrls()) throw new InvalidOperationException("Cổng thanh toán chưa được cấu hình. Vui lòng thử lại sau.");
        if (plan.Price > int.MaxValue || decimal.Truncate(plan.Price) != plan.Price) throw new InvalidOperationException("Giá gói chưa hợp lệ để thanh toán bằng VNĐ.");
        var existingPendingTransaction = await findReusablePendingTransaction(userId, planResponse.Code);
        if (existingPendingTransaction != null)
        {
            var reusableSession = await tryBuildReusablePaymentSession(plan, existingPendingTransaction, userId);
            if (reusableSession != null)
                return reusableSession;
        }

        if ((await _subscriptionRepo.getPendingSubscriptionTransactions(userId)).Count > 0)
            throw new InvalidOperationException("Bạn đang có giao dịch chờ xử lý cho gói khác. Vui lòng kiểm tra trong lịch sử thanh toán.");
        var nowUtc = DateTime.UtcNow;
        var orderCode = await generateUniqueOrderCode();
        var paymentContent = buildPaymentContent(planResponse.Code, orderCode);
        var transaction = new Transaction
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            Amount = plan.Price,
            PaymentGatewayTransactionId = orderCode.ToString(),
            Status = 1,
            PaymentProvider = 1,
            Description = paymentContent,
            Type = 1,
            CreatedAt = nowUtc,
            CreatedBy = userId
        };

        _subscriptionRepo.addTransaction(transaction);
        await _subscriptionRepo.saveChanges();

        try
        {
            return await buildPaymentSessionResponse(plan, transaction);
        }
        catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException)
        {
            // The gateway may have accepted the order before a network timeout. Keep its ID for reconciliation.
            throw;
        }
        catch
        {
            transaction.Status = 3;
            transaction.UpdatedAt = DateTime.UtcNow;
            transaction.UpdatedBy = userId;
            await _subscriptionRepo.saveChanges();
            throw;
        }
    }

    public async Task<SubscriptionPaymentStatusResponse> getPaymentStatus(Guid userId, Guid transactionId)
    {
        var transaction = await _subscriptionRepo.findTransactionById(transactionId, userId)
            ?? throw new KeyNotFoundException("Không tìm thấy giao dịch thanh toán.");

        await requirePublicRole(userId);
        if (transaction.Type != 1) throw new KeyNotFoundException("Không tìm thấy giao dịch gói dịch vụ.");
        await reconcilePendingTransaction(transaction);

        transaction = await _subscriptionRepo.withUserLock(userId, async () => {
            var fresh = await _subscriptionRepo.findTransactionById(transactionId, userId)
                ?? throw new KeyNotFoundException("Không tìm thấy giao dịch thanh toán.");
            if (fresh.Status == 1 && isPendingTransactionExpired(fresh, DateTime.UtcNow)) {
                markTransactionFailed(fresh, DateTime.UtcNow); await _subscriptionRepo.saveChanges();
            }
            return fresh;
        });
        var planCode = tryExtractPlanCode(transaction.Description);
        var planName = planCode == null
            ? "Subscription"
            : (await getPlanByCode(planCode))?.Name ?? "Subscription";

        var linkedSubscription = (await _subscriptionRepo.getSubscriptionHistory(userId)).FirstOrDefault(sub => sub.PaymentTransactionId == transaction.Id);
        return new SubscriptionPaymentStatusResponse
        {
            TransactionId = transaction.Id,
            Amount = transaction.Amount, CreatedAt = transaction.CreatedAt, CompletedAt = transaction.CompletedAt,
            Subscription = linkedSubscription == null ? null : mapSubscription(linkedSubscription),
            TransactionStatus = transaction.Status,
            TransactionStatusLabel = getTransactionStatusLabel(transaction.Status),
            PlanName = linkedSubscription?.SubscriptionPlan?.Name ?? planName,
            CheckoutUrl = transaction.Status is 1 or 5 ? extractMetadataValue(transaction.Description, "PAYOS_CHECKOUT") : null,
            SubscriptionActivated = await _subscriptionRepo.hasAnySubscriptionLinkedToTransaction(transaction.Id)
        };
    }

    public async Task<MarkSubscriptionTransferredResponse> markTransferred(Guid userId, Guid transactionId)
    {
        await requirePublicRole(userId);
        return await _subscriptionRepo.withUserLock(userId, async () => {
            var transaction = await _subscriptionRepo.findTransactionById(transactionId, userId)
                ?? throw new KeyNotFoundException("Không tìm thấy giao dịch thanh toán.");
            if (transaction.Type != 1) throw new InvalidOperationException("Chỉ hỗ trợ giao dịch gói dịch vụ.");
            if (transaction.Status == 3 || transaction.Status == 4 || isPendingTransactionExpired(transaction, DateTime.UtcNow))
                throw new InvalidOperationException("Giao dịch đã kết thúc hoặc hết hạn. Vui lòng tạo phiên mới.");
            if (transaction.Status != 2) {
                transaction.Status = 5; transaction.UpdatedAt = DateTime.UtcNow; transaction.UpdatedBy = userId;
                await _subscriptionRepo.saveChanges();
            }
            return new MarkSubscriptionTransferredResponse {
                TransactionId = transaction.Id, TransactionStatus = transaction.Status,
                TransactionStatusLabel = getTransactionStatusLabel(transaction.Status),
                Message = transaction.Status == 2 ? "Giao dịch đã được xác nhận thành công." : "Đã ghi nhận chuyển khoản, đang chờ đối soát từ cổng thanh toán."
            };
        });
    }
    public async Task<int> handleCassoWebhook(CassoWebhookRequest request)
    {
        if (request.Error != 0 || request.Data.Count == 0)
            return 0;

        var processed = 0;
        foreach (var item in request.Data)
        {
            var orderCode = tryExtractOrderCode(item.Description);
            if (orderCode == null)
                continue;

            var result = await confirmTransfer(
                orderCode.Value.ToString(),
                item.Amount,
                true,
                item.Tid ?? item.Reference,
                item.Description,
                paymentProvider: 2);

            if (result.IsSuccess)
                processed++;
        }

        return processed;
    }

    public async Task<int> handlePayOsWebhook(PayOsWebhookRequest request)
    {
        if (!request.Success || request.Data.OrderCode <= 0 || (!string.IsNullOrWhiteSpace(request.Data.Currency) && !request.Data.Currency.Equals("VND", StringComparison.OrdinalIgnoreCase)))
            return 0;

        var result = await confirmTransfer(
            request.Data.OrderCode.ToString(),
            request.Data.Amount,
            string.Equals(request.Data.Code, "00", StringComparison.OrdinalIgnoreCase),
            request.Data.PaymentLinkId,
            request.Data.Description,
            paymentProvider: 1);

        return result.IsSuccess ? 1 : 0;
    }

    public virtual async Task<SubscriptionBenefitResponse> getBenefitsForFamilyProfile(Guid familyProfileId)
    {
        var subscription = await _subscriptionRepo.findCurrentSubscriptionByFamilyProfile(familyProfileId, DateTime.UtcNow);
        if (subscription?.SubscriptionPlan == null)
            return SubscriptionBenefitResponse.FreeFamily;

        var plan = mapPlan(subscription.SubscriptionPlan);
        return string.Equals(plan.TargetRole, "Family", StringComparison.OrdinalIgnoreCase)
            ? plan.Benefits
            : SubscriptionBenefitResponse.FreeFamily;
    }

    public virtual async Task<SubscriptionBenefitResponse> getBenefitsForCaregiverProfile(Guid caregiverProfileId)
    {
        var subscription = await _subscriptionRepo.findCurrentSubscriptionByCaregiverProfile(caregiverProfileId, DateTime.UtcNow);
        if (subscription?.SubscriptionPlan == null)
            return SubscriptionBenefitResponse.FreeCaregiver;

        var plan = mapPlan(subscription.SubscriptionPlan);
        return string.Equals(plan.TargetRole, "Caregiver", StringComparison.OrdinalIgnoreCase)
            ? plan.Benefits
            : SubscriptionBenefitResponse.FreeCaregiver;
    }

    public virtual async Task<bool> hasActiveFamilySubscription(Guid familyProfileId)
    {
        var subscription = await _subscriptionRepo.findCurrentSubscriptionByFamilyProfile(familyProfileId, DateTime.UtcNow);
        if (subscription?.SubscriptionPlan == null)
            return false;

        var targetRole = mapPlan(subscription.SubscriptionPlan).TargetRole;
        return string.Equals(targetRole, "Family", StringComparison.OrdinalIgnoreCase);
    }

    private async Task<UserSubscriptionResponse> cancelCurrentCore(Guid userId)
    {
        await requirePublicRole(userId);
        await expireOldSubscriptions(userId);

        var subscription = await _subscriptionRepo.findCurrentSubscription(userId, DateTime.UtcNow)
            ?? throw new KeyNotFoundException("Bạn không có gói subscription đang hoạt động.");

        var nowUtc = DateTime.UtcNow;
        subscription.Status = 2;
        subscription.CancelledAt = nowUtc;
        subscription.EndDate = nowUtc;
        subscription.UpdatedAt = nowUtc;
        subscription.UpdatedBy = userId;

        await _subscriptionRepo.saveChanges();
        return mapSubscription(subscription);
    }

    public async Task<AdminSubscriptionPlanListResponse> getAdminPlans(
        string? search,
        string? targetRole,
        bool? isActive,
        int page,
        int pageSize)
    {
        var plans = await _subscriptionRepo.getAdminPlansIncludingDeleted();
        var normalizedTargetRole = string.IsNullOrWhiteSpace(targetRole)
            ? null
            : SubscriptionPlanMetadataHelper.NormalizeTargetRole(targetRole);
        var normalizedSearch = search?.Trim();

        var projected = plans
            .Select(plan => new
            {
                Plan = plan,
                PlanResponse = mapPlan(plan)
            })
            .Where(item =>
                string.IsNullOrWhiteSpace(normalizedSearch) ||
                item.Plan.Name.Contains(normalizedSearch, StringComparison.OrdinalIgnoreCase) ||
                item.PlanResponse.Code.Contains(normalizedSearch, StringComparison.OrdinalIgnoreCase))
            .Where(item =>
                string.IsNullOrWhiteSpace(normalizedTargetRole) ||
                string.Equals(item.PlanResponse.TargetRole, normalizedTargetRole, StringComparison.OrdinalIgnoreCase))
            .Where(item => !isActive.HasValue || item.Plan.IsActive == isActive.Value)
            .OrderBy(item => item.Plan.SortOrder)
            .ThenBy(item => item.Plan.Price)
            .ThenBy(item => item.Plan.Name)
            .ToList();

        page = Math.Max(1, page);
        pageSize = Math.Max(1, pageSize);
        var totalCount = projected.Count;
        var pagedItems = projected.Skip((page - 1) * pageSize).Take(pageSize).ToList();

        var items = new List<AdminSubscriptionPlanListItemResponse>(pagedItems.Count);
        foreach (var item in pagedItems)
        {
            items.Add(new AdminSubscriptionPlanListItemResponse
            {
                Id = item.Plan.Id,
                Code = item.PlanResponse.Code,
                TargetRole = item.PlanResponse.TargetRole,
                Name = item.Plan.Name,
                Price = item.Plan.Price,
                DurationDays = item.Plan.DurationDays,
                SortOrder = item.Plan.SortOrder,
                IsActive = item.Plan.IsActive,
                FeatureCount = item.PlanResponse.Features.Count,
                ActiveSubscriberCount = await _subscriptionRepo.countActiveSubscriptionsByPlan(item.Plan.Id, DateTime.UtcNow),
                CanUseRecommendation = item.Plan.CanUseRecommendation,
                CreatedAt = item.Plan.CreatedAt
            });
        }

        return new AdminSubscriptionPlanListResponse
        {
            Items = items,
            Page = page,
            PageSize = pageSize,
            TotalCount = totalCount,
            TotalPages = totalCount == 0 ? 1 : (int)Math.Ceiling(totalCount / (double)pageSize)
        };
    }

    public async Task<AdminSubscriptionPlanDetailResponse?> getAdminPlanDetail(Guid id)
    {
        var plan = await _subscriptionRepo.findAdminPlanByIdIncludingDeleted(id);
        if (plan == null)
            return null;

        var planResponse = mapPlan(plan);
        return new AdminSubscriptionPlanDetailResponse
        {
            Id = plan.Id,
            Code = planResponse.Code,
            TargetRole = planResponse.TargetRole,
            Name = plan.Name,
            Description = plan.Description,
            Price = plan.Price,
            DurationDays = plan.DurationDays,
            Features = planResponse.Features,
            SortOrder = plan.SortOrder,
            Benefits = planResponse.Benefits,
            IsActive = plan.IsActive,
            ActiveSubscriberCount = await _subscriptionRepo.countActiveSubscriptionsByPlan(plan.Id, DateTime.UtcNow),
            CanUseRecommendation = plan.CanUseRecommendation,
            CreatedAt = plan.CreatedAt,
            UpdatedAt = plan.UpdatedAt
        };
    }

    public async Task<AdminSubscriptionPlanDetailResponse> createAdminPlan(Guid adminUserId, AdminSubscriptionPlanUpsertRequest request)
    {
        validateAdminPlanRequest(request);

        var normalizedName = request.Name.Trim();

        var nowUtc = DateTime.UtcNow;
        var nextSortOrder = await _subscriptionRepo.getNextSubscriptionPlanSortOrder();
        var plan = new SubscriptionPlan
        {
            Id = Guid.NewGuid(),
            Name = normalizedName,
            Description = string.IsNullOrWhiteSpace(request.Description) ? null : request.Description.Trim(),
            Price = request.Price,
            DurationDays = request.DurationDays,
            Features = serializeAdminPlanMetadataToFeaturesColumn(request),
            CanUseRecommendation = request.CanUseRecommendation,
            IsActive = true,
            SortOrder = nextSortOrder,
            CreatedAt = nowUtc,
            CreatedBy = adminUserId,
            IsDeleted = false
        };

        _subscriptionRepo.addPlan(plan);
        await _subscriptionRepo.saveChanges();

        return await getAdminPlanDetail(plan.Id)
            ?? throw new InvalidOperationException("Không thể tạo gói subscription.");
    }

    public async Task<AdminSubscriptionPlanDetailResponse> updateAdminPlan(Guid id, Guid adminUserId, AdminSubscriptionPlanUpsertRequest request)
    {
        validateAdminPlanRequest(request);

        var plan = await _subscriptionRepo.findAdminPlanByIdIncludingDeleted(id)
            ?? throw new KeyNotFoundException("Không tìm thấy gói subscription.");

        var normalizedName = request.Name.Trim();

        plan.Name = normalizedName;
        plan.Description = string.IsNullOrWhiteSpace(request.Description) ? null : request.Description.Trim();
        plan.Price = request.Price;
        plan.DurationDays = request.DurationDays;
        plan.SortOrder = request.SortOrder;
        plan.Features = serializeAdminPlanMetadataToFeaturesColumn(request);
        plan.CanUseRecommendation = request.CanUseRecommendation;
        plan.UpdatedAt = DateTime.UtcNow;
        plan.UpdatedBy = adminUserId;

        await _subscriptionRepo.saveChanges();

        return await getAdminPlanDetail(plan.Id)
            ?? throw new InvalidOperationException("Không thể cập nhật gói subscription.");
    }

    public async Task toggleAdminPlanStatus(Guid id, Guid adminUserId, bool isActive)
    {
        var plan = await _subscriptionRepo.findAdminPlanByIdIncludingDeleted(id)
            ?? throw new KeyNotFoundException("Không tìm thấy gói subscription.");

        var targetIsDeleted = !isActive;
        if (plan.IsActive == isActive && plan.IsDeleted == targetIsDeleted)
            return;

        plan.IsActive = isActive;
        plan.IsDeleted = targetIsDeleted;
        plan.UpdatedAt = DateTime.UtcNow;
        plan.UpdatedBy = adminUserId;
        await _subscriptionRepo.saveChanges();
    }

    private async Task<SubscriptionPlan?> findActivePlanEntityByCodeAsync(string code)
    {
        var normalizedCode = normalizeCode(code);
        var plans = await _subscriptionRepo.getActivePlans();
        return plans.FirstOrDefault(p =>
            string.Equals(mapPlan(p).Code, normalizedCode, StringComparison.OrdinalIgnoreCase));
    }

    private async Task<Transaction?> findReusablePendingTransaction(Guid userId, string planCode)
    {
        var nowUtc = DateTime.UtcNow;
        var pendingTransactions = await _subscriptionRepo.getPendingSubscriptionTransactions(userId);
        if (pendingTransactions.Count == 0)
            return null;

        Transaction? reusable = null;
        var hasChanges = false;

        foreach (var transaction in pendingTransactions)
        {
            if (isPendingTransactionExpired(transaction, nowUtc))
            {
                markTransactionFailed(transaction, nowUtc);
                hasChanges = true;
                continue;
            }

            if (reusable == null &&
                string.Equals(tryExtractPlanCode(transaction.Description), planCode, StringComparison.OrdinalIgnoreCase))
            {
                reusable = transaction;
            }
        }

        if (hasChanges)
            await _subscriptionRepo.saveChanges();

        return reusable;
    }

    private async Task<SubscriptionPaymentSessionResponse?> tryBuildReusablePaymentSession(SubscriptionPlan plan, Transaction transaction, Guid userId)
    {
        // A temporary gateway failure must not create a second payable order.
        var session = await buildPaymentSessionResponse(plan, transaction);
        if (!string.IsNullOrWhiteSpace(session.QrPayload) || !string.IsNullOrWhiteSpace(session.CheckoutUrl)) return session;
        throw new InvalidOperationException("Phiên thanh toán đang chờ xác nhận. Vui lòng mở lịch sử và kiểm tra lại thay vì tạo giao dịch mới.");
    }
    private async Task<SubscriptionPaymentSessionResponse> buildPaymentSessionResponse(SubscriptionPlan plan, Transaction transaction)
    {
        var orderCode = int.TryParse(transaction.PaymentGatewayTransactionId, out var parsedOrderCode)
            ? parsedOrderCode
            : 0;

        var payOsInstruction = await getOrCreatePayOsInstruction(plan, transaction, orderCode);

        return new SubscriptionPaymentSessionResponse
        {
            TransactionId = transaction.Id,
            PaymentMethod = "PAYOS",
            PlanName = plan.Name,
            Amount = transaction.Amount,
            OrderCode = payOsInstruction.OrderCode,
            PaymentContent = payOsInstruction.TransferContent,
            CheckoutUrl = payOsInstruction.CheckoutUrl,
            QrPayload = payOsInstruction.QrPayload,
            QrCodeUrl = payOsInstruction.QrCodeUrl,
            BankId = payOsInstruction.BankId,
            AccountNumber = payOsInstruction.AccountNumber,
            AccountName = payOsInstruction.AccountName,
            ProviderPaymentId = payOsInstruction.PaymentLinkId,
            Status = resolveSessionStatus(transaction.Status, payOsInstruction.Status),
            ExpiresAt = payOsInstruction.ExpiresAt
        };
    }

    private Task expirePendingTransactions(Guid userId) => _subscriptionRepo.withUserLock(userId, async () => { await expirePendingTransactionsCore(userId); return true; });
    private Task expireOldSubscriptions(Guid userId) => _subscriptionRepo.withUserLock(userId, async () => { await expireOldSubscriptionsCore(userId); return true; });
    private async Task expirePendingTransactionsCore(Guid userId)
    {
        var nowUtc = DateTime.UtcNow;
        var pendingTransactions = await _subscriptionRepo.getPendingSubscriptionTransactions(userId);
        if (pendingTransactions.Count == 0)
            return;

        var hasChanges = false;
        foreach (var transaction in pendingTransactions)
        {
            if (!isPendingTransactionExpired(transaction, nowUtc))
                continue;

            markTransactionFailed(transaction, nowUtc);
            hasChanges = true;
        }

        if (hasChanges)
            await _subscriptionRepo.saveChanges();
    }

    private bool isPendingTransactionExpired(Transaction transaction, DateTime nowUtc) =>
        transaction.Status == 1 && getPendingTransactionExpiresAt(transaction.CreatedAt) <= nowUtc;

    private DateTime getPendingTransactionExpiresAt(DateTime createdAtUtc) =>
        createdAtUtc.AddMinutes(Math.Max(1, _payOsOptions.ExpiresAfterMinutes));

    private async Task<PayOsPaymentInstruction> getOrCreatePayOsInstruction(
        SubscriptionPlan plan,
        Transaction transaction,
        int orderCode)
    {
        if (orderCode <= 0)
            throw new InvalidOperationException("Mã giao dịch PayOS không hợp lệ.");

        var existingInstruction = await _payOsService.getPaymentInstruction(orderCode);
        if (existingInstruction != null)
            return hydratePayOsInstruction(existingInstruction, transaction);

        var createdInstruction = await _payOsService.createPaymentInstruction(transaction.Id, orderCode, transaction.Amount, plan.Name);
        persistPayOsInstructionMetadata(transaction, createdInstruction);
        await _subscriptionRepo.saveChanges();
        return createdInstruction;
    }

    private async Task reconcilePendingTransaction(Transaction transaction)
    {
        if (transaction.Status is 2 or 3 or 4)
            return;

        if (!int.TryParse(transaction.PaymentGatewayTransactionId, out var orderCode) || orderCode <= 0)
            return;

        try
        {
            var paymentStatus = await _payOsService.getPaymentStatus(orderCode);
            if (paymentStatus == null)
                return;

            if (paymentStatus.IsPaid)
            {
                await confirmTransfer(
                    orderCode.ToString(),
                    paymentStatus.Amount,
                    true,
                    paymentStatus.PaymentLinkId,
                    null,
                    paymentProvider: 1);
                return;
            }

            if (paymentStatus.IsCancelled)
            {
                await _subscriptionRepo.withUserLock(transaction.UserId, async () => {
                    var fresh = await _subscriptionRepo.findTransactionById(transaction.Id, transaction.UserId);
                    if (fresh?.Status is 1 or 5) { markTransactionFailed(fresh, DateTime.UtcNow); await _subscriptionRepo.saveChanges(); }
                    return true;
                });
            }
        }
        catch
        {
            // Keep polling-based flow working even when PayOS status lookup is temporarily unavailable.
        }
    }

    private static string resolveSessionStatus(int transactionStatus, string? providerStatus)
    {
        if (transactionStatus == 2)
            return "SUCCESS";

        if (transactionStatus == 3)
            return "FAILED";

        if (string.Equals(providerStatus, "PAID", StringComparison.OrdinalIgnoreCase))
            return "SUCCESS";

        if (string.Equals(providerStatus, "CANCELLED", StringComparison.OrdinalIgnoreCase))
            return "FAILED";

        return "PENDING";
    }

    private async Task<TransferConfirmationResult> confirmTransfer(string gatewayCode, decimal amount, bool isSuccess,
        string? providerTransactionId = null, string? transferContent = null, int paymentProvider = 0)
    {
        var owner = await _subscriptionRepo.findTransactionOwner(gatewayCode);
        if (!owner.HasValue) return new() { Status = "NOT_FOUND", Message = "Không tìm thấy giao dịch thanh toán." };
        return await _subscriptionRepo.withUserLock(owner.Value, () => confirmTransferCore(gatewayCode, amount, isSuccess, providerTransactionId, transferContent, paymentProvider));
    }
    private async Task<TransferConfirmationResult> confirmTransferCore(
        string gatewayCode,
        decimal amount,
        bool isSuccess,
        string? providerTransactionId = null,
        string? transferContent = null,
        int paymentProvider = 0)
    {
        var transaction = await _subscriptionRepo.findTransactionByGatewayCode(gatewayCode);
        if (transaction == null)
        {
            return new TransferConfirmationResult
            {
                Status = "NOT_FOUND",
                Message = "Không tìm thấy giao dịch thanh toán."
            };
        }

        var result = new TransferConfirmationResult
        {
            TransactionId = transaction.Id
        };

        if (await _subscriptionRepo.hasAnySubscriptionLinkedToTransaction(transaction.Id) || transaction.Status == 2)
        {
            result.IsSuccess = true;
            result.SubscriptionActivated = true;
            result.Status = "ALREADY_PROCESSED";
            result.Message = "Giao dịch đã được xử lý trước đó.";
            return result;
        }

        if (transaction.Status is 3 or 4)
        {
            result.Status = "FAILED";
            result.Message = "Giao dịch đã ở trạng thái thất bại.";
            return result;
        }

        var nowUtc = DateTime.UtcNow;
        if (!isSuccess)
        {
            markTransactionFailed(transaction, nowUtc);
            await _subscriptionRepo.saveChanges();

            result.Status = "FAILED";
            result.Message = "Callback nội bộ trả về trạng thái thất bại.";
            return result;
        }

        var expectedAmount = decimal.Round(transaction.Amount, 0, MidpointRounding.AwayFromZero);
        var callbackAmount = decimal.Round(amount, 0, MidpointRounding.AwayFromZero);
        if (callbackAmount <= 0 || callbackAmount != expectedAmount)
        {
            markTransactionFailed(transaction, nowUtc);
            await _subscriptionRepo.saveChanges();

            result.Status = "AMOUNT_MISMATCH";
            result.Message = "Số tiền callback không khớp với giao dịch đang chờ.";
            return result;
        }

        transaction.Status = 2;
        transaction.CompletedAt = nowUtc;
        transaction.PaymentProvider = paymentProvider;
        transaction.UpdatedAt = nowUtc;
        transaction.UpdatedBy = transaction.UserId;
        transaction.Description = appendCallbackMetadata(transaction.Description, transferContent, providerTransactionId);

        var activation = await activateSubscriptionFromTransaction(transaction, nowUtc);
        if (activation == null)
        {
            markTransactionFailed(transaction, nowUtc);
            await _subscriptionRepo.saveChanges();

            result.Status = "ACTIVATION_FAILED";
            result.Message = "Không kích hoạt được gói subscription từ callback nội bộ.";
            return result;
        }

        try
        {
            await _subscriptionRepo.saveChanges();
        }
        catch (DbUpdateConcurrencyException ex)
        {
            _logger.LogInformation(
                ex,
                "Payment callback lost the concurrency race for transaction {TransactionId}.",
                transaction.Id);

            return await getConcurrentConfirmationResult(transaction.Id);
        }
        catch (DbUpdateException ex)
        {
            // The unique PaymentTransactionId index is the final database-level guard.
            _logger.LogWarning(
                ex,
                "Payment callback hit a database constraint for transaction {TransactionId}.",
                transaction.Id);

            if (await _subscriptionRepo.hasAnySubscriptionLinkedToTransaction(transaction.Id))
                return alreadyProcessedConfirmationResult(transaction.Id);

            throw;
        }

        await notifySubscriptionActivated(transaction, activation);

        result.IsSuccess = true;
        result.SubscriptionActivated = true;
        result.Status = "SUCCESS";
        result.Message = "Đã kích hoạt subscription từ callback nội bộ.";
        return result;
    }

    private async Task<SubscriptionActivation?> activateSubscriptionFromTransaction(Transaction transaction, DateTime nowUtc)
    {
        var planCode = tryExtractPlanCode(transaction.Description);
        if (string.IsNullOrWhiteSpace(planCode))
            return null;

        // An existing checkout remains payable if Finance stops offering its plan.
        var plans = await _subscriptionRepo.getAdminPlans();
        var plan = plans.FirstOrDefault(candidate =>
            string.Equals(mapPlan(candidate).Code, normalizeCode(planCode), StringComparison.OrdinalIgnoreCase));
        if (plan == null)
            return null;

        var planDto = mapPlan(plan);
        await validatePlanOwnership(transaction.UserId, planDto.TargetRole);
        var currentSubscription = await _subscriptionRepo.findCurrentSubscription(transaction.UserId, nowUtc);
        if (currentSubscription != null)
            return null;

        var subscription = new UserSubscription
        {
            Id = Guid.NewGuid(),
            UserId = transaction.UserId,
            SubscriptionPlanId = plan.Id,
            StartDate = nowUtc,
            EndDate = nowUtc.AddDays(plan.DurationDays),
            Status = 1,
            PaymentTransactionId = transaction.Id,
            CreatedAt = nowUtc,
            CreatedBy = transaction.UserId
        };

        _subscriptionRepo.addUserSubscription(subscription);

        return new SubscriptionActivation(subscription, plan.Name);
    }

    private async Task<TransferConfirmationResult> getConcurrentConfirmationResult(Guid transactionId)
    {
        if (await _subscriptionRepo.hasAnySubscriptionLinkedToTransaction(transactionId))
            return alreadyProcessedConfirmationResult(transactionId);

        throw new InvalidOperationException("Không thể hoàn tất giao dịch do có thay đổi đồng thời. Vui lòng thử lại.");
    }

    private static TransferConfirmationResult alreadyProcessedConfirmationResult(Guid transactionId) => new()
    {
        IsSuccess = true,
        SubscriptionActivated = true,
        TransactionId = transactionId,
        Status = "ALREADY_PROCESSED",
        Message = "Giao dịch đã được xử lý trước đó."
    };

    private async Task notifySubscriptionActivated(Transaction transaction, SubscriptionActivation activation)
    {
        try
        {
            await _notificationService.createNotification(
                transaction.UserId,
                $"Đăng ký gói {activation.PlanName} thành công",
                $"Bạn đã thanh toán thành công gói {activation.PlanName}. Gói của bạn có hiệu lực đến {activation.Subscription.EndDate:dd/MM/yyyy}.",
                NotificationTypes.SubscriptionPurchased,
                activation.Subscription.Id,
                "UserSubscription",
                null);
        }
        catch (Exception ex)
        {
            // Payment state is already committed. A notification failure must not cause a gateway retry.
            _logger.LogError(ex, "Payment succeeded but the subscription notification could not be created for transaction {TransactionId}.", transaction.Id);
        }
    }

    private static void markTransactionFailed(Transaction transaction, DateTime nowUtc)
    {
        transaction.Status = 3;
        transaction.UpdatedAt = nowUtc;
        transaction.UpdatedBy = transaction.UserId;
    }

    private static string appendCallbackMetadata(
        string? description,
        string? transferContent,
        string? providerTransactionId)
    {
        var baseDescription = description?.Trim() ?? "";
        var segments = new List<string>();

        if (!string.IsNullOrWhiteSpace(baseDescription))
            segments.Add(baseDescription);

        if (!string.IsNullOrWhiteSpace(transferContent) &&
            !string.Equals(transferContent.Trim(), baseDescription, StringComparison.OrdinalIgnoreCase))
        {
            segments.Add($"TRANSFER:{transferContent.Trim()}");
        }

        if (!string.IsNullOrWhiteSpace(providerTransactionId))
            segments.Add($"REF:{providerTransactionId.Trim()}");

        return string.Join(" | ", segments);
    }

    private static PayOsPaymentInstruction hydratePayOsInstruction(PayOsPaymentInstruction instruction, Transaction transaction)
    {
        instruction.BankId = firstNonEmpty(instruction.BankId, extractMetadataValue(transaction.Description, "PAYOS_BANK"));
        instruction.AccountNumber = firstNonEmpty(instruction.AccountNumber, extractMetadataValue(transaction.Description, "PAYOS_ACC"));
        instruction.AccountName = firstNonEmpty(instruction.AccountName, extractMetadataValue(transaction.Description, "PAYOS_NAME"));
        instruction.CheckoutUrl = firstNonEmpty(instruction.CheckoutUrl, extractMetadataValue(transaction.Description, "PAYOS_CHECKOUT"));
        instruction.QrPayload = firstNonEmpty(instruction.QrPayload, extractMetadataValue(transaction.Description, "PAYOS_QR"));

        if (!string.IsNullOrWhiteSpace(instruction.QrPayload))
            instruction.QrCodeUrl = buildQrImageUrl(instruction.QrPayload);

        return instruction;
    }

    private static bool hasPayOsDisplayMetadata(Transaction transaction) =>
        !string.IsNullOrWhiteSpace(extractMetadataValue(transaction.Description, "PAYOS_BANK")) &&
        !string.IsNullOrWhiteSpace(extractMetadataValue(transaction.Description, "PAYOS_ACC")) &&
        !string.IsNullOrWhiteSpace(extractMetadataValue(transaction.Description, "PAYOS_NAME"));

    private static void persistPayOsInstructionMetadata(Transaction transaction, PayOsPaymentInstruction instruction)
    {
        transaction.Description = appendMetadataValue(transaction.Description, "PAYOS_BANK", instruction.BankId);
        transaction.Description = appendMetadataValue(transaction.Description, "PAYOS_ACC", instruction.AccountNumber);
        transaction.Description = appendMetadataValue(transaction.Description, "PAYOS_NAME", instruction.AccountName);
        transaction.Description = appendMetadataValue(transaction.Description, "PAYOS_CHECKOUT", instruction.CheckoutUrl);
        transaction.Description = appendMetadataValue(transaction.Description, "PAYOS_QR", instruction.QrPayload);
    }

    private static string buildQrImageUrl(string payload) =>
        $"https://api.qrserver.com/v1/create-qr-code/?size=320x320&data={Uri.EscapeDataString(payload)}";

    private static string appendMetadataValue(string? description, string key, string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
            return description?.Trim() ?? "";

        var baseDescription = description?.Trim() ?? "";
        if (baseDescription.Contains($"{key}:", StringComparison.OrdinalIgnoreCase))
            return baseDescription;

        return string.IsNullOrWhiteSpace(baseDescription)
            ? $"{key}:{value.Trim()}"
            : $"{baseDescription} | {key}:{value.Trim()}";
    }

    private static string? extractMetadataValue(string? description, string key)
    {
        if (string.IsNullOrWhiteSpace(description))
            return null;

        var segments = description.Split('|', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        foreach (var segment in segments)
        {
            if (!segment.StartsWith($"{key}:", StringComparison.OrdinalIgnoreCase))
                continue;

            var parts = segment.Split(':', 2, StringSplitOptions.TrimEntries);
            if (parts.Length == 2 && !string.IsNullOrWhiteSpace(parts[1]))
                return parts[1];
        }

        return null;
    }

    private static string firstNonEmpty(string? preferred, string? fallback) =>
        !string.IsNullOrWhiteSpace(preferred) ? preferred : fallback ?? "";

    private async Task expireOldSubscriptionsCore(Guid userId)
    {
        var nowUtc = DateTime.UtcNow;
        var expiredSubscriptions = await _subscriptionRepo.getExpiredActiveSubscriptions(userId, nowUtc);
        if (expiredSubscriptions.Count == 0)
            return;

        foreach (var subscription in expiredSubscriptions)
        {
            subscription.Status = 3;
            subscription.UpdatedAt = nowUtc;
            subscription.CancelledAt ??= subscription.EndDate;
        }

        await _subscriptionRepo.saveChanges();
    }

    private bool hasPaymentReturnUrls() => validReturnUrl(_payOsOptions.SuccessUrl) && validReturnUrl(_payOsOptions.CancelUrl);
    private static bool validReturnUrl(string value) => Uri.TryCreate(value.Replace("{transactionId}", Guid.Empty.ToString()), UriKind.Absolute, out var uri) && (uri.Scheme == "http" || uri.Scheme == "https");

    private static bool hasUnknownMetadata(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw) || !raw.TrimStart().StartsWith("{")) return false;
        try {
            using var doc = JsonDocument.Parse(raw);
            var rootKeys = new HashSet<string>(["code", "targetRole", "features", "benefits"], StringComparer.OrdinalIgnoreCase);
            var benefitKeys = new HashSet<string>(["monthlyCareRequestLimit", "monthlyContactRequestLimit", "monthlyApplicationLimit", "featuredBadge", "searchPriority", "listingDurationDays", "canUseRecommendation"], StringComparer.OrdinalIgnoreCase);
            foreach (var property in doc.RootElement.EnumerateObject()) {
                if (!rootKeys.Contains(property.Name)) return true;
                if (property.Name.Equals("benefits", StringComparison.OrdinalIgnoreCase)) {
                    if (property.Value.ValueKind != JsonValueKind.Object) return true;
                    if (property.Value.EnumerateObject().Any(p => !benefitKeys.Contains(p.Name))) return true;
                }
            }
            return false;
        } catch { return true; }
    }
    internal static SubscriptionPlanResponse mapPlan(SubscriptionPlan plan)
    {
        var metadata = SubscriptionPlanMetadataHelper.TryParse(plan.Features);
        var hasStructuredMetadata = !string.IsNullOrWhiteSpace(plan.Features) &&
                                    plan.Features.TrimStart().StartsWith("{", StringComparison.Ordinal);

        var features = metadata?.Features?.Count > 0
            ? SubscriptionPlanMetadataHelper.NormalizeFeatures(metadata.Features)
            : hasStructuredMetadata
                ? []
                : splitFeatures(plan.Features);

        var targetRole = hasStructuredMetadata && !string.IsNullOrWhiteSpace(metadata?.TargetRole)
            ? SubscriptionPlanMetadataHelper.NormalizeTargetRole(metadata!.TargetRole)
            : inferTargetRole(plan, features);

        var code = hasStructuredMetadata && !string.IsNullOrWhiteSpace(metadata?.Code)
            ? metadata!.Code
            : buildPlanCode(plan);

        var benefits = hasStructuredMetadata && metadata?.Benefits != null
            ? metadata.Benefits
            : inferBenefits(plan, targetRole, features);

        benefits.CanUseRecommendation = plan.CanUseRecommendation;
        return new SubscriptionPlanResponse
        {
            Id = plan.Id,
            HasUnmappedConfiguration = hasUnknownMetadata(plan.Features),
            Code = code,
            TargetRole = targetRole,
            Name = plan.Name,
            Description = plan.Description,
            Price = plan.Price,
            DurationDays = plan.DurationDays,
            Features = features,
            SortOrder = plan.SortOrder,
            Benefits = benefits
        };
    }

    private static UserSubscriptionResponse mapSubscription(UserSubscription subscription)
    {
        var nowUtc = DateTime.UtcNow;
        return new UserSubscriptionResponse
        {
            Id = subscription.Id,
            Status = subscription.Status,
            StatusLabel = getSubscriptionStatusLabel(subscription.Status),
            StartDate = subscription.StartDate,
            EndDate = subscription.EndDate,
            CancelledAt = subscription.CancelledAt,
            IsActive = subscription.Status == 1 && subscription.EndDate >= nowUtc,
            RemainingDays = Math.Max(0, (int)Math.Ceiling((subscription.EndDate - nowUtc).TotalDays)),
            Plan = mapPlan(subscription.SubscriptionPlan),
            Transaction = subscription.PaymentTransaction == null ? null : mapTransaction(subscription.PaymentTransaction)
        };
    }

    private static SubscriptionTransactionResponse mapTransaction(Transaction transaction) => new()
    {
        Id = transaction.Id,
        Amount = transaction.Amount,
        Status = transaction.Status,
        StatusLabel = getTransactionStatusLabel(transaction.Status),
        Type = transaction.Type,
        TypeLabel = getTransactionTypeLabel(transaction.Type),
        Description = transaction.Description,
        PaymentGatewayTransactionId = transaction.PaymentGatewayTransactionId,
        CreatedAt = transaction.CreatedAt,
        CompletedAt = transaction.CompletedAt
    };

    private static List<string> splitFeatures(string? features) =>
        string.IsNullOrWhiteSpace(features)
            ? []
            : tryParseJsonFeatures(features) ?? features
                .Split(['\n', '\r', ';'], StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                .ToList();

    private static string getSubscriptionStatusLabel(int status) => status switch
    {
        (int)UserSubscriptionStatus.Active => "Đang hoạt động",
        (int)UserSubscriptionStatus.Cancelled => "Đã hủy",
        (int)UserSubscriptionStatus.Inactive => "Hết hạn",
        _ => "Không xác định"
    };

    private static string getTransactionStatusLabel(int status) => status switch
    {
        1 => "Chờ thanh toán",
        5 => "Đang xử lý thanh toán",
        2 => "Thành công",
        3 => "Thất bại",
        4 => "Đã hoàn tiền",
        _ => "Không xác định"
    };

    private static string getTransactionTypeLabel(int type) => type switch
    {
        0 => "Nạp tiền",
        1 => "Thanh toán subscription",
        _ => "Khác"
    };

    private static int generateOrderCode()
    {
        var baseValue = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() % 900000000;
        return (int)(baseValue + 100000000);
    }

    private async Task<int> generateUniqueOrderCode()
    {
        await _subscriptionRepo.reserveGatewayCode();
        const int maxAttempts = 8;

        for (var attempt = 0; attempt < maxAttempts; attempt++)
        {
            var code = generateOrderCode();
            if (!await _subscriptionRepo.existsGatewayTransactionCode(code.ToString()))
                return code;

            await Task.Delay(5);
        }

        throw new InvalidOperationException("Không tạo được mã giao dịch thanh toán duy nhất. Vui lòng thử lại.");
    }

    private static string buildPaymentContent(string planCode, int orderCode) => $"NM {planCode} {orderCode}";

    private static string? tryExtractPlanCode(string? description)
    {
        if (string.IsNullOrWhiteSpace(description))
            return null;

        var parts = description.Split(' ', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        return parts.Length >= 3 && string.Equals(parts[0], "NM", StringComparison.OrdinalIgnoreCase)
            ? parts[1]
            : null;
    }

    private static int? tryExtractOrderCode(string? description)
    {
        if (string.IsNullOrWhiteSpace(description))
            return null;

        var parts = description.Split(' ', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        if (parts.Length < 3 || !string.Equals(parts[0], "NM", StringComparison.OrdinalIgnoreCase))
            return null;

        return int.TryParse(parts[2], out var orderCode) ? orderCode : null;
    }

    private static string serializeFeaturesForStorage(IEnumerable<string> features) =>
        JsonSerializer.Serialize(SubscriptionPlanMetadataHelper.NormalizeFeatures(features));

    private static string serializeAdminPlanMetadataToFeaturesColumn(AdminSubscriptionPlanUpsertRequest request)
    {
        var name = request.Name.Trim();
        var code = SubscriptionPlanMetadataHelper.NormalizeCode(null, request.TargetRole, name);
        var target = SubscriptionPlanMetadataHelper.NormalizeTargetRole(request.TargetRole);
        var metadata = new SubscriptionPlanMetadata
        {
            Code = code,
            TargetRole = target,
            Features = SubscriptionPlanMetadataHelper.NormalizeFeatures(request.Features),
            Benefits = new SubscriptionBenefitResponse
            {
                MonthlyCareRequestLimit = request.Benefits.MonthlyCareRequestLimit,
                MonthlyContactRequestLimit = target == "Family" ? request.Benefits.MonthlyContactRequestLimit : 0,
                MonthlyApplicationLimit = request.Benefits.MonthlyApplicationLimit,
                FeaturedBadge = request.Benefits.FeaturedBadge,
                SearchPriority = request.Benefits.SearchPriority,
                ListingDurationDays = request.Benefits.ListingDurationDays,
                CanUseRecommendation = request.CanUseRecommendation
            }
        };
        return SubscriptionPlanMetadataHelper.Serialize(metadata);
    }

    private static void validateAdminPlanRequest(AdminSubscriptionPlanUpsertRequest request)
    {
        request.Features = SubscriptionPlanMetadataHelper.NormalizeFeatures(request.Features);

        if (request.Features.Count == 0)
            throw new InvalidOperationException("Phải có ít nhất 1 feature cho gói subscription.");
    }

    private static List<string>? tryParseJsonFeatures(string features)
    {
        try
        {
            return JsonSerializer.Deserialize<List<string>>(features);
        }
        catch
        {
            return null;
        }
    }

    private async Task validatePlanOwnership(Guid userId, string targetRole)
    {
        var role = await requirePublicRole(userId);
        if (targetRole != role) throw new InvalidOperationException("Gói dịch vụ không dành cho vai trò của tài khoản này.");
        var hasProfile = role == "Family" ? await _subscriptionRepo.hasFamilyProfile(userId) : await _subscriptionRepo.hasCaregiverProfile(userId);
        if (!hasProfile) throw new InvalidOperationException("Vui lòng hoàn thiện hồ sơ trước khi mua gói.");
    }
    private static SubscriptionBenefitResponse inferBenefits(
        SubscriptionPlan plan,
        string targetRole,
        List<string> features)
    {
        var textSamples = new List<string> { plan.Name, plan.Description ?? string.Empty };
        textSamples.AddRange(features);

        var benefits = new SubscriptionBenefitResponse
        {
            FeaturedBadge = containsAny(textSamples, "badge", "featured", "noi bat"),
            SearchPriority = containsAny(textSamples, "uu tien", "priority", "tim kiem"),
            ListingDurationDays = inferListingDurationDays(textSamples, plan.DurationDays),
            CanUseRecommendation = plan.CanUseRecommendation
        };

        if (string.Equals(targetRole, "Family", StringComparison.OrdinalIgnoreCase))
        {
            benefits.MonthlyCareRequestLimit = inferNumericLimit(textSamples, "bai", "dang", "care");
            return benefits;
        }

        if (string.Equals(targetRole, "Caregiver", StringComparison.OrdinalIgnoreCase))
        {
            benefits.MonthlyApplicationLimit = inferNumericLimit(textSamples, "ung tuyen", "apply", "cong viec");
            benefits.ListingDurationDays = 0;
            return benefits;
        }

        benefits.MonthlyCareRequestLimit = inferNumericLimit(textSamples, "bai", "dang", "care");
        benefits.MonthlyApplicationLimit = inferNumericLimit(textSamples, "ung tuyen", "apply", "cong viec");
        return benefits;
    }

    private static string inferTargetRole(SubscriptionPlan plan, IEnumerable<string>? features = null)
    {
        var text = string.Join(' ', new[] { plan.Name, plan.Description ?? string.Empty, plan.Features ?? string.Empty }
            .Concat(features ?? []));
        var normalized = normalizeText(text);

        if (containsAny(normalized, "caregiver", "nguoi cham soc", "ung tuyen", "ho so", "candidate"))
            return "Caregiver";

        if (containsAny(normalized, "family", "gia dinh", "gia dinh", "bai dang", "dang tin", "care request"))
            return "Family";
        return "Unknown";
    }

    private static string buildPlanCode(SubscriptionPlan plan)
    {
        var source = string.IsNullOrWhiteSpace(plan.Name) ? plan.Id.ToString("N") : plan.Name;
        return normalizeCode(source);
    }

    private static string normalizeCode(string value)
    {
        var normalized = normalizeText(value).ToUpperInvariant();
        var builder = new StringBuilder(normalized.Length);
        var lastUnderscore = false;

        foreach (var ch in normalized)
        {
            if (char.IsLetterOrDigit(ch))
            {
                builder.Append(ch);
                lastUnderscore = false;
                continue;
            }

            if (!lastUnderscore)
            {
                builder.Append('_');
                lastUnderscore = true;
            }
        }

        return builder.ToString().Trim('_');
    }

    private static int inferNumericLimit(IEnumerable<string> texts, params string[] keywords)
    {
        foreach (var text in texts.Where(t => !string.IsNullOrWhiteSpace(t)))
        {
            var normalized = normalizeText(text);
            if (!keywords.Any(keyword => normalized.Contains(normalizeText(keyword), StringComparison.OrdinalIgnoreCase)))
                continue;

            var match = Regex.Match(normalized, @"\d+");
            if (match.Success && int.TryParse(match.Value, out var value))
                return value;
        }

        return 0;
    }

    private static int inferListingDurationDays(IEnumerable<string> texts, int fallbackDurationDays)
    {
        foreach (var text in texts.Where(t => !string.IsNullOrWhiteSpace(t)))
        {
            var normalized = normalizeText(text);
            if (!normalized.Contains("ngay", StringComparison.OrdinalIgnoreCase) &&
                !normalized.Contains("day", StringComparison.OrdinalIgnoreCase))
            {
                continue;
            }

            var match = Regex.Match(normalized, @"\d+");
            if (match.Success && int.TryParse(match.Value, out var value))
                return value;
        }

        return Math.Max(0, fallbackDurationDays);
    }

    private static bool containsAny(IEnumerable<string> texts, params string[] keywords) =>
        texts.Any(text => containsAny(text, keywords));

    private static bool containsAny(string text, params string[] keywords)
    {
        var normalized = normalizeText(text);
        return keywords.Any(keyword => normalized.Contains(normalizeText(keyword), StringComparison.OrdinalIgnoreCase));
    }

    private static string normalizeText(string? text)
    {
        if (string.IsNullOrWhiteSpace(text))
            return string.Empty;

        var normalized = text.Normalize(NormalizationForm.FormD);
        var builder = new StringBuilder(normalized.Length);

        foreach (var ch in normalized)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(ch) != UnicodeCategory.NonSpacingMark)
                builder.Append(char.ToLowerInvariant(ch));
        }

        return builder.ToString().Normalize(NormalizationForm.FormC);
    }

    private sealed class TransferConfirmationResult
    {
        public bool IsSuccess { get; set; }
        public bool SubscriptionActivated { get; set; }
        public Guid? TransactionId { get; set; }
        public string Status { get; set; } = "";
        public string Message { get; set; } = "";
    }

    private sealed record SubscriptionActivation(UserSubscription Subscription, string PlanName);
}
