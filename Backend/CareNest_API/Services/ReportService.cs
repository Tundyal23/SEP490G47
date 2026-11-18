using CareNest_API.Helpers;
using CareNest_API.DTOs.Report;
using CareNest_API.DTOs.Manager;
using CareNest_API.Exceptions;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using System.ComponentModel.DataAnnotations;

namespace CareNest_API.Services;
    public class ReportService : IReportService
{
    private static readonly TimeSpan HourlyWindow = TimeSpan.FromHours(1);
    private static readonly TimeSpan DailyWindow = TimeSpan.FromDays(1);
    private static readonly TimeSpan TargetCompletedCooldown = TimeSpan.FromHours(10);
    private const int MaxReportsPerHour = 3;
    private const int MaxReportsPerDay = 10;
    private readonly IReportRepository _reportRepo;
    private readonly IUserRepository _userRepo;
    private readonly INotificationService _notificationService;
    private readonly IAuditLogService _auditLogService;
    private readonly IReportMediaStorageService _reportMediaStorage;
    private readonly IManagerAccountService _managerAccounts;

    public ReportService(
        IReportRepository reportRepo,
        IUserRepository userRepo,
        INotificationService notificationService,
        IAuditLogService auditLogService,
        IReportMediaStorageService reportMediaStorage,
        IManagerAccountService managerAccounts)
    {
        _reportRepo = reportRepo;
        _userRepo = userRepo;
        _notificationService = notificationService;
        _auditLogService = auditLogService;
        _reportMediaStorage = reportMediaStorage;
        _managerAccounts = managerAccounts;
    }

    public async Task<Guid> ReportCareRequestAsync(Guid careRequestId, Guid reporterUserId, CreateReportRequest request)
    {
        var careRequest = await _reportRepo.GetCareRequestForReportAsync(careRequestId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu chăm sóc hoặc yêu cầu đã bị xóa.");

        if (careRequest.FamilyProfile?.UserId == reporterUserId)
            throw new InvalidOperationException("Bạn không thể báo cáo yêu cầu chăm sóc của chính mình.");
        var report = await createReportAsync(reporterUserId, careRequestId, "CareRequest", request);

        var reporter = await _userRepo.FindByIdAsync(reporterUserId);
        await _notificationService.createNotificationForModerators(
            "Có báo cáo yêu cầu chăm sóc mới",
            $"{getDisplayName(reporter)} vừa gửi báo cáo cho yêu cầu chăm sóc \"{careRequest.Title}\".",
            NotificationTypes.ReportSubmitted,
            report.Id,
            "Report",
            reporterUserId);

        return report.Id;
    }

    public async Task<Guid> ReportProfileAsync(Guid profileUserId, Guid reporterUserId, CreateReportRequest request)
    {
        var targetUser = await _reportRepo.GetUserForProfileReportAsync(profileUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy hồ sơ cần báo cáo.");

        if (targetUser.Id == reporterUserId)
            throw new InvalidOperationException("Bạn không thể báo cáo hồ sơ của chính mình.");

        var report = await createReportAsync(reporterUserId, targetUser.Id, "Profile", request);

        var reporter = await _userRepo.FindByIdAsync(reporterUserId);
        await _notificationService.createNotificationForModerators(
            "Có báo cáo hồ sơ mới",
            $"{getDisplayName(reporter)} vừa gửi báo cáo hồ sơ người dùng.",
            NotificationTypes.ReportSubmitted,
            report.Id,
            "Report",
            reporterUserId);

        return report.Id;
    }

    public async Task<Guid> ReportCareRequestWithMediaAsync(Guid careRequestId, Guid reporterUserId,
        CreateReportWithMediaRequest request, CancellationToken cancellationToken)
    {
        var careRequest = await _reportRepo.GetCareRequestForReportAsync(careRequestId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu chăm sóc hoặc yêu cầu đã bị xóa.");
        if (careRequest.FamilyProfile?.UserId == reporterUserId)
            throw new InvalidOperationException("Bạn không thể báo cáo yêu cầu chăm sóc của chính mình.");
        var report = await CreateReportWithMediaAsync(reporterUserId, careRequestId, "CareRequest", request, cancellationToken);
        var reporter = await _userRepo.FindByIdAsync(reporterUserId);
        await _notificationService.createNotificationForModerators("Có báo cáo yêu cầu chăm sóc mới",
            $"{getDisplayName(reporter)} vừa gửi báo cáo cho yêu cầu chăm sóc \"{careRequest.Title}\".",
            NotificationTypes.ReportSubmitted, report.Id, "Report", reporterUserId);
        return report.Id;
    }

    public async Task<Guid> ReportProfileWithMediaAsync(Guid profileUserId, Guid reporterUserId,
        CreateReportWithMediaRequest request, CancellationToken cancellationToken)
    {
        var targetUser = await _reportRepo.GetUserForProfileReportAsync(profileUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy hồ sơ cần báo cáo.");
        if (targetUser.Id == reporterUserId)
            throw new InvalidOperationException("Bạn không thể báo cáo hồ sơ của chính mình.");
        var report = await CreateReportWithMediaAsync(reporterUserId, targetUser.Id, "Profile", request, cancellationToken);
        var reporter = await _userRepo.FindByIdAsync(reporterUserId);
        await _notificationService.createNotificationForModerators("Có báo cáo hồ sơ mới",
            $"{getDisplayName(reporter)} vừa gửi báo cáo hồ sơ người dùng.",
            NotificationTypes.ReportSubmitted, report.Id, "Report", reporterUserId);
        return report.Id;
    }

    private async Task<Report> CreateReportWithMediaAsync(Guid reporterUserId, Guid targetId,
        string targetType, CreateReportWithMediaRequest request, CancellationToken cancellationToken)
    {
        var files = request.Files ?? [];
        var videoCount = files.Count(file => Path.GetExtension(file.FileName).Equals(".mp4", StringComparison.OrdinalIgnoreCase));
        if (files.Count - videoCount > 5 || videoCount > 1)
            throw new InvalidOperationException("Một báo cáo chỉ được gửi tối đa 5 ảnh và 1 video.");
        if (files.Sum(file => file.Length) > 50 * 1024 * 1024)
            throw new InvalidOperationException("Tổng dung lượng minh chứng không được vượt quá 50 MB.");
        if (string.IsNullOrWhiteSpace(request.Reason) || request.Reason.Trim().Length is < 5 or > 500)
            throw new InvalidOperationException("Lý do báo cáo phải từ 5 đến 500 ký tự.");
        var uploaded = new List<string>();
        try
        {
            foreach (var file in files)
            {
                var stored = await _reportMediaStorage.UploadAsync(reporterUserId, file, cancellationToken);
                uploaded.Add(stored.Reference);
            }
            var evidence = ReportEvidenceCodec.Compose(request.Evidence, uploaded);
            return await createReportAsync(reporterUserId, targetId, targetType,
                new CreateReportRequest { Reason = request.Reason, Evidence = evidence }, allowMediaRefs: true);
        }
        catch
        {
            foreach (var reference in uploaded)
            {
                try { await _reportMediaStorage.DeleteIfManagedAsync(reference, CancellationToken.None); }
                catch { /* Cleanup failure must not hide the original error. */ }
            }
            throw;
        }
    }

    public async Task<ReportListResponse> GetModeratorReportsAsync(
        int? status,
        string? entityType,
        string? search,
        int page,
        int pageSize)
    {
        if (page < 1) page = 1;
        if (pageSize < 1 || pageSize > 100) pageSize = 10;

        var (items, totalCount) = await _reportRepo.GetPagedReportsAsync(
            status, null, entityType, search, page, pageSize);

        return new ReportListResponse
        {
            Items = items.Select(MapListItem).ToList(),
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<(bool Success, ReportDetailDto? Data, string? Message)> GetModeratorReportDetailAsync(Guid id)
    {
        var report = await _reportRepo.GetReportByIdAsync(id, includeDeleted: true);
        if (report == null)
            return (false, null, "Không tìm thấy báo cáo.");

        var detail = MapDetail(report);
        await EnrichReportDetailAsync(report, detail);
        return (true, detail, null);
    }

    public async Task<(bool Success, int StatusCode, string Message)> ResolveReportAsync(
        Guid id,
        Guid moderatorUserId,
        ResolveReportRequest request)
    {
        if (request == null)
            return (false, 400, "Dữ liệu gửi lên là bắt buộc.");

        var resolveValidation = validateResolveReportRequest(request);
        if (resolveValidation != null)
            return (false, 400, resolveValidation);

        var report = await _reportRepo.GetReportByIdAsync(id, includeDeleted: true);
        if (report == null)
            return (false, 404, "Không tìm thấy báo cáo.");

        if (report.IsDeleted)
            return (false, 400, "Không thể xử lý một báo cáo đã bị vô hiệu hóa.");
        if (report.Status != ReportWorkflowStatus.Pending)
            return (false, 409, "Chỉ có thể xử lý báo cáo đang chờ Moderator.");

        var resolution = request.Resolution?.Trim();
        var actionTaken = request.ActionTaken?.Trim();
        var offenderNotificationMessage = request.OffenderNotificationMessage?.Trim();

        if (string.IsNullOrWhiteSpace(resolution))
            return (false, 400, "Kết quả xử lý là bắt buộc.");
        if (string.IsNullOrWhiteSpace(actionTaken))
            return (false, 400, "Hành động đã thực hiện là bắt buộc.");

        var oldSnapshot = new
        {
            entityLabel = $"Báo cáo {report.ReportedEntityType}",
            report.ReportedEntityType,
            report.Reason,
            report.Status,
            report.Severity,
            report.Resolution,
            report.ActionTaken,
            report.IsDeleted
        };
        report.Resolution = resolution;
        report.ActionTaken = actionTaken;
        if (request.Severity.HasValue)
            report.Severity = request.Severity.Value;
        report.Status = ReportWorkflowStatus.ResolvedByModerator;
        report.HandledBy = moderatorUserId;
        report.HandledAt = DateTime.UtcNow;
        report.UpdatedAt = DateTime.UtcNow;
        report.UpdatedBy = moderatorUserId;

        _auditLogService.Record(
            moderatorUserId,
            ModerationAuditActions.ReportResolved,
            "Report",
            report.Id,
            oldSnapshot,
            new
            {
                entityLabel = $"Báo cáo {report.ReportedEntityType}",
                report.ReportedEntityType,
                report.Reason,
                report.Status,
                report.Severity,
                report.Resolution,
                report.ActionTaken,
                report.IsDeleted
            });

        await _reportRepo.SaveChangesAsync();

        await _notificationService.createNotification(
            report.ReporterUserId,
            "Thông báo từ Moderator",
            "Chúng tôi đã xử lý yêu cầu phản ánh của bạn",
            NotificationTypes.ModeratorBroadcast,
            report.Id,
            "Report",
            moderatorUserId);

        if (!string.IsNullOrWhiteSpace(offenderNotificationMessage))
        {
            var offenderUserId = await ResolveOffenderUserIdAsync(report);
            if (offenderUserId.HasValue)
            {
                await _notificationService.createNotification(
                    offenderUserId.Value,
                    "Thông báo từ Moderator",
                    offenderNotificationMessage,
                    NotificationTypes.ModeratorBroadcast,
                    report.Id,
                    "Report",
                    moderatorUserId);
            }
        }

        return (true, 200, "Xử lý báo cáo thành công.");
    }

    public async Task<(bool Success, int StatusCode, string Message)> ToggleReportStatusAsync(
        Guid id,
        Guid moderatorUserId,
        bool isActive)
    {
        var report = await _reportRepo.GetReportByIdAsync(id, includeDeleted: true);
        if (report == null)
            return (false, 404, "Không tìm thấy báo cáo.");

        var oldSnapshot = new
        {
            entityLabel = $"Báo cáo {report.ReportedEntityType}",
            report.ReportedEntityType,
            report.Reason,
            report.Status,
            report.IsDeleted
        };
        report.IsDeleted = !isActive;
        report.UpdatedAt = DateTime.UtcNow;
        report.UpdatedBy = moderatorUserId;

        _auditLogService.Record(
            moderatorUserId,
            isActive ? ModerationAuditActions.ReportActivated : ModerationAuditActions.ReportDeactivated,
            "Report",
            report.Id,
            oldSnapshot,
            new
            {
                entityLabel = $"Báo cáo {report.ReportedEntityType}",
                report.ReportedEntityType,
                report.Reason,
                report.Status,
                report.IsDeleted
            });

        await _reportRepo.SaveChangesAsync();

        return (true, 200, isActive
            ? "Kích hoạt báo cáo thành công."
            : "Vô hiệu hóa báo cáo thành công.");
    }

    public async Task<(bool Success, int StatusCode, string Message)> EscalateReportAsync(
        Guid id, Guid moderatorUserId, EscalateReportRequest request)
    {
        if (request == null || request.Severity is < 1 or > 2 ||
            string.IsNullOrWhiteSpace(request.EscalationReason) ||
            request.EscalationReason.Trim().Length is < 5 or > 1000 ||
            request.ModeratorRecommendation?.Trim().Length > 1000)
            return (false, 400, "Thông tin chuyển Manager không hợp lệ.");

        var report = await _reportRepo.GetReportByIdAsync(id, includeDeleted: true);
        if (report == null) return (false, 404, "Không tìm thấy báo cáo.");
        if (report.IsDeleted || report.Status != ReportWorkflowStatus.Pending)
            return (false, 409, "Chỉ có thể chuyển báo cáo đang chờ xử lý và còn hiệu lực.");

        var old = new { report.Status, report.Severity, report.EscalatedBy, report.EscalatedAt };
        var now = DateTime.UtcNow;
        report.Status = ReportWorkflowStatus.Escalated;
        report.Severity = request.Severity;
        report.EscalatedBy = moderatorUserId;
        report.EscalatedAt = now;
        report.EscalationReason = request.EscalationReason.Trim();
        report.ModeratorRecommendation = request.ModeratorRecommendation?.Trim();
        report.UpdatedAt = now;
        report.UpdatedBy = moderatorUserId;
        _auditLogService.Record(moderatorUserId, ModerationAuditActions.ReportEscalated,
            "Report", report.Id, old,
            new { report.Status, report.Severity, report.EscalationReason, report.ModeratorRecommendation });
        await _reportRepo.SaveChangesAsync();

        var managers = await _userRepo.GetActiveUserIdsByRoleAsync("Manager");
        await _notificationService.createNotificationForUsers(managers,
            "Báo cáo cần Manager xem xét", report.EscalationReason,
            NotificationTypes.ReportEscalated, report.Id, "Report", moderatorUserId);
        return (true, 200, "Đã chuyển báo cáo cho Manager.");
    }

    public async Task<(bool Success, int StatusCode, string Message, ManagerReportDecisionResponse? Data)> DecideReportAsync(
        Guid id, Guid managerUserId, ManagerReportDecisionRequest request)
    {
        var decision = request?.Decision?.Trim();
        var note = request?.Note?.Trim();
        if (decision is not ("Dismiss" or "Warn" or "Suspend") || string.IsNullOrWhiteSpace(note) || note.Length > 1000)
            return (false, 400, "Quyết định không hợp lệ hoặc ghi chú phải từ 1 đến 1000 ký tự.", null);

        var report = await _reportRepo.GetReportByIdAsync(id, includeDeleted: true);
        if (report == null) return (false, 404, "Không tìm thấy báo cáo.", null);
        if (report.IsDeleted || report.Status != ReportWorkflowStatus.Escalated)
            return (false, 409, "Chỉ có thể quyết định báo cáo đang chờ Manager.", null);

        Guid? suspendedUserId = null;
        if (decision == "Suspend")
        {
            var offenderUserId = await ResolveOffenderUserIdAsync(report);
            if (!offenderUserId.HasValue || offenderUserId.Value == report.ReporterUserId ||
                !await _userRepo.HasRolesAsync(offenderUserId.Value, ["Family", "Caregiver"]))
                return (false, 400, "Báo cáo này không xác định được tài khoản Family/Caregiver để tạm ngừng.", null);
            try
            {
                await _managerAccounts.ChangeStatusAsync(managerUserId, offenderUserId.Value,
                    new ManagerUpdateAccountStatusRequest { Status = (int)UserStatus.Inactive, Reason = note });
                suspendedUserId = offenderUserId.Value;
            }
            catch (Exception error) when (error is ArgumentException or InvalidOperationException or KeyNotFoundException)
            {
                return (false, 409, error.Message, null);
            }
        }

        var old = new { report.Status, report.ManagerDecision, report.ManagerDecisionNote };
        var now = DateTime.UtcNow;
        report.Status = ReportWorkflowStatus.ClosedByManager;
        report.ManagerDecision = decision;
        report.ManagerDecisionNote = note;
        report.ManagerDecidedBy = managerUserId;
        report.ManagerDecidedAt = now;
        report.HandledBy = managerUserId;
        report.HandledAt = now;
        report.Resolution = note;
        report.ActionTaken = decision switch
        {
            "Warn" => "Đã cảnh báo người bị báo cáo",
            "Suspend" => "Đã tạm ngừng tài khoản người bị báo cáo",
            _ => "Đóng báo cáo, không áp dụng biện pháp"
        };
        report.UpdatedAt = now;
        report.UpdatedBy = managerUserId;
        _auditLogService.Record(managerUserId, "Manager.Report.Decided", "Report", report.Id,
            old, new { report.Status, report.ManagerDecision, report.ManagerDecisionNote });
        await _reportRepo.SaveChangesAsync();

        await _notificationService.createNotification(report.ReporterUserId,
            "Kết quả xử lý báo cáo", note, NotificationTypes.ReportManagerDecision,
            report.Id, "Report", managerUserId);
        if (decision is "Warn" or "Suspend")
        {
            var offenderUserId = await ResolveOffenderUserIdAsync(report);
            if (offenderUserId.HasValue && offenderUserId.Value != report.ReporterUserId)
                await _notificationService.createNotification(offenderUserId.Value,
                    "Cảnh báo từ CareNest", note, NotificationTypes.ReportManagerDecision,
                    report.Id, "Report", managerUserId);
        }

        return (true, 200, "Đã lưu quyết định xử lý báo cáo.", new ManagerReportDecisionResponse
        {
            ReportId = report.Id, Status = report.Status, Decision = decision, Note = note,
            DecidedAt = now, AccountLocked = suspendedUserId.HasValue, LockedUserId = suspendedUserId
        });
    }

    private async Task<Report> createReportAsync(
        Guid reporterUserId,
        Guid reportedEntityId,
        string reportedEntityType,
        CreateReportRequest request,
        bool allowMediaRefs = false)
    {
        if (request == null)
            throw new InvalidOperationException("Dữ liệu gửi lên là bắt buộc.");

        var createValidation = validateCreateReportRequest(request);
        if (!string.IsNullOrWhiteSpace(createValidation))
            throw new InvalidOperationException(createValidation);

        var reason = request.Reason?.Trim();
        if (string.IsNullOrWhiteSpace(reason))
            throw new InvalidOperationException("Lý do báo cáo là bắt buộc.");

        var hasPending = await _reportRepo.HasPendingReportAsync(reporterUserId, reportedEntityId, reportedEntityType);
        if (hasPending)
            throw new InvalidOperationException("Bạn đã gửi báo cáo này và đang chờ xử lý.");

        var nowUtc = DateTime.UtcNow;

        await ensureTargetCooldownAsync(reporterUserId, reportedEntityId, reportedEntityType, nowUtc);
        await ensureGlobalRateLimitsAsync(reporterUserId, nowUtc);

        var report = new Report
        {
            Id = Guid.NewGuid(),
            ReporterUserId = reporterUserId,
            ReportedEntityId = reportedEntityId,
            ReportedEntityType = reportedEntityType,
            Reason = reason,
            Evidence = allowMediaRefs ? request.Evidence : ReportEvidenceCodec.Compose(request.Evidence, []),
            Status = ReportWorkflowStatus.Pending,
            Severity = 0,
            CreatedAt = nowUtc,
            CreatedBy = reporterUserId,
            IsDeleted = false
        };

        _reportRepo.AddReport(report);
        await _reportRepo.SaveChangesAsync();
        return report;
    }

    private async Task ensureTargetCooldownAsync(
        Guid reporterUserId,
        Guid reportedEntityId,
        string reportedEntityType,
        DateTime nowUtc)
    {
        var latestCompletedAt = await _reportRepo.GetLatestCompletedReportMomentAsync(
            reporterUserId,
            reportedEntityId,
            reportedEntityType);

        if (!latestCompletedAt.HasValue)
            return;

        var cooldownUntil = latestCompletedAt.Value.Add(TargetCompletedCooldown);
        if (cooldownUntil <= nowUtc)
            return;

        throw new RateLimitExceededException(
            "REPORT_TARGET_COOLDOWN",
            "Bạn vừa báo cáo đối tượng này. Vui lòng thử lại sau 10 giờ.",
            cooldownUntil);
    }

    private async Task ensureGlobalRateLimitsAsync(Guid reporterUserId, DateTime nowUtc)
    {
        var hourWindowStart = nowUtc.Subtract(HourlyWindow);
        var hourlyCount = await _reportRepo.CountReportsSinceAsync(reporterUserId, hourWindowStart);
        if (hourlyCount >= MaxReportsPerHour)
        {
            var oldestInHour = await _reportRepo.GetOldestReportCreatedAtSinceAsync(reporterUserId, hourWindowStart);
            var cooldownUntil = (oldestInHour ?? nowUtc).Add(HourlyWindow);

            throw new RateLimitExceededException(
                "REPORT_RATE_LIMIT_HOURLY",
                "Bạn đã vượt quá giới hạn 3 báo cáo trong 1 giờ. Vui lòng thử lại sau.",
                cooldownUntil);
        }

        var dayWindowStart = nowUtc.Subtract(DailyWindow);
        var dailyCount = await _reportRepo.CountReportsSinceAsync(reporterUserId, dayWindowStart);
        if (dailyCount >= MaxReportsPerDay)
        {
            var oldestInDay = await _reportRepo.GetOldestReportCreatedAtSinceAsync(reporterUserId, dayWindowStart);
            var cooldownUntil = (oldestInDay ?? nowUtc).Add(DailyWindow);

            throw new RateLimitExceededException(
                "REPORT_RATE_LIMIT_DAILY",
                "Bạn đã vượt quá giới hạn 10 báo cáo trong 24 giờ. Vui lòng thử lại sau.",
                cooldownUntil);
        }
    }

    private static string getDisplayName(User? user)
    {
        if (user == null) return "Nguoi dung";
        var fullName = $"{user.FirstName} {user.LastName}".Trim();
        return string.IsNullOrWhiteSpace(fullName) ? user.Email : fullName;
    }

    private static ReportListItemDto MapListItem(Report report)
    {
        return new ReportListItemDto
        {
            Id = report.Id,
            ReporterUserId = report.ReporterUserId,
            ReporterName = getDisplayName(report.ReporterUser),
            ReporterEmail = report.ReporterUser?.Email ?? string.Empty,
            ReportedEntityId = report.ReportedEntityId,
            ReportedEntityType = report.ReportedEntityType,
            Reason = report.Reason,
            Evidence = report.Evidence,
            Status = report.Status,
            Severity = report.Severity,
            HandledBy = report.HandledBy,
            HandledByName = getDisplayName(report.HandledByNavigation),
            HandledAt = report.HandledAt,
            Resolution = report.Resolution,
            ActionTaken = report.ActionTaken,
            EscalatedBy = report.EscalatedBy,
            EscalatedAt = report.EscalatedAt,
            EscalationReason = report.EscalationReason,
            ModeratorRecommendation = report.ModeratorRecommendation,
            ManagerDecision = report.ManagerDecision,
            ManagerDecisionNote = report.ManagerDecisionNote,
            ManagerDecidedBy = report.ManagerDecidedBy,
            ManagerDecidedAt = report.ManagerDecidedAt,
            CreatedAt = report.CreatedAt,
            IsDeleted = report.IsDeleted
        };
    }

    private ReportDetailDto MapDetail(Report report)
    {
        var (evidenceText, references) = ReportEvidenceCodec.Parse(report.Evidence);
        var ownedPrefix = $"blob://report-media/{report.ReporterUserId:N}/";
        return new ReportDetailDto
        {
            Id = report.Id,
            ReporterUserId = report.ReporterUserId,
            ReporterName = getDisplayName(report.ReporterUser),
            ReporterEmail = report.ReporterUser?.Email ?? string.Empty,
            ReportedEntityId = report.ReportedEntityId,
            ReportedEntityType = report.ReportedEntityType,
            Reason = report.Reason,
            Evidence = report.Evidence,
            EvidenceText = evidenceText,
            EvidenceMedia = references.Where(reference => reference.StartsWith(ownedPrefix, StringComparison.Ordinal))
                .Select(reference => new ReportEvidenceMediaDto
                {
                    Url = _reportMediaStorage.CreateReadUrl(reference),
                    ContentType = reference.EndsWith(".mp4", StringComparison.OrdinalIgnoreCase)
                        ? "video/mp4" : "image/" + (reference.EndsWith(".png", StringComparison.OrdinalIgnoreCase)
                            ? "png" : reference.EndsWith(".webp", StringComparison.OrdinalIgnoreCase) ? "webp" : "jpeg")
                }).ToList(),
            Status = report.Status,
            Severity = report.Severity,
            HandledBy = report.HandledBy,
            HandledByName = getDisplayName(report.HandledByNavigation),
            HandledAt = report.HandledAt,
            Resolution = report.Resolution,
            ActionTaken = report.ActionTaken,
            EscalatedBy = report.EscalatedBy,
            EscalatedByName = getDisplayName(report.EscalatedByNavigation),
            EscalatedAt = report.EscalatedAt,
            EscalationReason = report.EscalationReason,
            ModeratorRecommendation = report.ModeratorRecommendation,
            ManagerDecision = report.ManagerDecision,
            ManagerDecisionNote = report.ManagerDecisionNote,
            ManagerDecidedBy = report.ManagerDecidedBy,
            ManagerDecidedByName = getDisplayName(report.ManagerDecidedByNavigation),
            ManagerDecidedAt = report.ManagerDecidedAt,
            OffenderUserId = null,
            OffenderName = null,
            OffenderEmail = null,
            ConversationId = null,
            ReportedMessageContent = null,
            CareRequestTitle = null,
            CreatedAt = report.CreatedAt,
            UpdatedAt = report.UpdatedAt,
            IsDeleted = report.IsDeleted
        };
    }

    private async Task EnrichReportDetailAsync(Report report, ReportDetailDto detail)
    {
        if (report.ReportedEntityType.Equals("Message", StringComparison.OrdinalIgnoreCase))
        {
            var message = await _reportRepo.GetMessageDetailForModeratorAsync(report.ReportedEntityId);
            if (message == null)
                return;

            detail.OffenderUserId = message.SenderUserId;
            detail.OffenderName = getDisplayName(message.SenderUser);
            detail.OffenderEmail = message.SenderUser?.Email;
            detail.ConversationId = message.ConversationId;
            detail.ReportedMessageContent = message.Content;
            return;
        }

        if (report.ReportedEntityType.Equals("CareRequest", StringComparison.OrdinalIgnoreCase))
        {
            var careRequest = await _reportRepo.GetCareRequestDetailForModeratorAsync(report.ReportedEntityId);
            if (careRequest == null)
                return;

            detail.CareRequestTitle = careRequest.Title;
            detail.OffenderUserId = careRequest.FamilyProfile?.UserId;
            detail.OffenderName = getDisplayName(careRequest.FamilyProfile?.User);
            detail.OffenderEmail = careRequest.FamilyProfile?.User?.Email;
            return;
        }

        if (report.ReportedEntityType.Equals("Profile", StringComparison.OrdinalIgnoreCase))
        {
            var user = await _reportRepo.GetUserDetailForModeratorAsync(report.ReportedEntityId);
            detail.OffenderUserId = report.ReportedEntityId;
            detail.OffenderName = getDisplayName(user);
            detail.OffenderEmail = user?.Email;
            detail.OffenderStatus = user?.Status;
        }
    }

    private async Task<Guid?> ResolveOffenderUserIdAsync(Report report)
    {
        if (report.ReportedEntityType.Equals("Profile", StringComparison.OrdinalIgnoreCase))
            return report.ReportedEntityId;

        if (report.ReportedEntityType.Equals("Message", StringComparison.OrdinalIgnoreCase))
            return await _reportRepo.GetMessageSenderUserIdAsync(report.ReportedEntityId);

        if (report.ReportedEntityType.Equals("CareRequest", StringComparison.OrdinalIgnoreCase))
            return await _reportRepo.GetCareRequestOwnerUserIdAsync(report.ReportedEntityId);

        return null;
    }

    private static string? validateCreateReportRequest(CreateReportRequest request)
    {
        var ctx = new ValidationContext(request);
        var results = new List<ValidationResult>();
        var ok = Validator.TryValidateObject(request, ctx, results, validateAllProperties: true);
        if (ok)
            return null;

        return results.FirstOrDefault()?.ErrorMessage ?? "Dữ liệu báo cáo không hợp lệ.";
    }

    private static string? validateResolveReportRequest(ResolveReportRequest request)
    {
        var ctx = new ValidationContext(request);
        var results = new List<ValidationResult>();
        var ok = Validator.TryValidateObject(request, ctx, results, validateAllProperties: true);
        if (ok)
            return null;

        return results.FirstOrDefault()?.ErrorMessage ?? "Dữ liệu xử lý báo cáo không hợp lệ.";
    }

}

