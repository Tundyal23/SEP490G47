using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.Report;
public class CreateReportRequest
{
    [Display(Name = "Lý do báo cáo")]
    [Required(ErrorMessage = "Lý do báo cáo là bắt buộc.")]
    [StringLength(500, MinimumLength = 5, ErrorMessage = "Lý do báo cáo phải từ 5 đến 500 ký tự.")]
    public string Reason { get; set; } = null!;

    [Display(Name = "Nội dung bằng chứng")]
    [StringLength(2000, ErrorMessage = "Nội dung bằng chứng không được vượt quá 2000 ký tự.")]
    public string? Evidence { get; set; }
}

public sealed class CreateReportWithMediaRequest : CreateReportRequest
{
    public List<IFormFile> Files { get; set; } = [];
}

public sealed class ReportEvidenceMediaDto
{
    public string Url { get; set; } = string.Empty;
    public string ContentType { get; set; } = string.Empty;
}

// Backward-compatible DTO names (same shape)
public class CreateCareRequestReportRequest : CreateReportRequest;
public class CreateMessageReportRequest : CreateReportRequest;

public class ReportListItemDto
{
    public Guid Id { get; set; }
    public Guid ReporterUserId { get; set; }
    public string ReporterName { get; set; } = null!;
    public string ReporterEmail { get; set; } = null!;
    public Guid ReportedEntityId { get; set; }
    public string ReportedEntityType { get; set; } = null!;
    public string Reason { get; set; } = null!;
    public string? Evidence { get; set; }
    public int Status { get; set; } // 0 = Pending, 1 = ResolvedByModerator, 2 = Escalated, 3 = ClosedByManager
    public int Severity { get; set; } // 0 = Normal, 1 = High, 2 = Critical
    public Guid? HandledBy { get; set; }
    public string? HandledByName { get; set; }
    public DateTime? HandledAt { get; set; }
    public string? Resolution { get; set; }
    public string? ActionTaken { get; set; }
    public Guid? EscalatedBy { get; set; }
    public DateTime? EscalatedAt { get; set; }
    public string? EscalationReason { get; set; }
    public string? ModeratorRecommendation { get; set; }
    public string? ManagerDecision { get; set; }
    public string? ManagerDecisionNote { get; set; }
    public Guid? ManagerDecidedBy { get; set; }
    public DateTime? ManagerDecidedAt { get; set; }
    public DateTime CreatedAt { get; set; }
    public bool IsDeleted { get; set; }
}

public class ReportListResponse
{
    public List<ReportListItemDto> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalPages => PageSize > 0 ? (int)Math.Ceiling((double)TotalCount / PageSize) : 0;
}

public class ReportDetailDto
{
    public Guid Id { get; set; }
    public Guid ReporterUserId { get; set; }
    public string ReporterName { get; set; } = null!;
    public string ReporterEmail { get; set; } = null!;
    public Guid ReportedEntityId { get; set; }
    public string ReportedEntityType { get; set; } = null!;
    public string Reason { get; set; } = null!;
    public string? Evidence { get; set; }
    public string? EvidenceText { get; set; }
    public List<ReportEvidenceMediaDto> EvidenceMedia { get; set; } = [];
    public int Status { get; set; } // 0 = Pending, 1 = ResolvedByModerator, 2 = Escalated, 3 = ClosedByManager
    public int Severity { get; set; } // 0 = Normal, 1 = High, 2 = Critical
    public Guid? HandledBy { get; set; }
    public string? HandledByName { get; set; }
    public DateTime? HandledAt { get; set; }
    public string? Resolution { get; set; }
    public string? ActionTaken { get; set; }
    public Guid? EscalatedBy { get; set; }
    public string? EscalatedByName { get; set; }
    public DateTime? EscalatedAt { get; set; }
    public string? EscalationReason { get; set; }
    public string? ModeratorRecommendation { get; set; }
    public string? ManagerDecision { get; set; }
    public string? ManagerDecisionNote { get; set; }
    public Guid? ManagerDecidedBy { get; set; }
    public string? ManagerDecidedByName { get; set; }
    public DateTime? ManagerDecidedAt { get; set; }
    public Guid? OffenderUserId { get; set; }
    public string? OffenderName { get; set; }
    public string? OffenderEmail { get; set; }
    public int? OffenderStatus { get; set; }
    public Guid? ConversationId { get; set; }
    public string? ReportedMessageContent { get; set; }
    public string? CareRequestTitle { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public bool IsDeleted { get; set; }
}

public class ResolveReportRequest
{
    [Range(0, 2, ErrorMessage = "Mức độ báo cáo phải là 0 (Normal), 1 (High) hoặc 2 (Critical).")]
    public int? Severity { get; set; }

    [Display(Name = "Kết quả xử lý")]
    [Required(ErrorMessage = "Vui lòng nhập kết quả xử lý.")]
    [StringLength(1000, MinimumLength = 1, ErrorMessage = "Kết quả xử lý phải từ 1 đến 1000 ký tự.")]
    public string Resolution { get; set; } = null!;

    [Display(Name = "Hành động đã thực hiện")]
    [Required(ErrorMessage = "Vui lòng nhập hành động đã thực hiện.")]
    [StringLength(200, MinimumLength = 1, ErrorMessage = "Hành động đã thực hiện phải từ 1 đến 200 ký tự.")]
    public string ActionTaken { get; set; } = null!;

    [Display(Name = "Nội dung thông báo cho người vi phạm")]
    [StringLength(1000, ErrorMessage = "Nội dung thông báo cho người vi phạm không được vượt quá 1000 ký tự.")]
    public string? OffenderNotificationMessage { get; set; }
}

public class ToggleReportStatusRequest
{
    public bool IsActive { get; set; } = true;
}

public class EscalateReportRequest
{
    [Range(1, 2, ErrorMessage = "Mức độ nghiêm trọng phải là 1 (High) hoặc 2 (Critical).")]
    public int Severity { get; set; }

    [Required(ErrorMessage = "Lý do chuyển Manager là bắt buộc.")]
    [StringLength(1000, MinimumLength = 5, ErrorMessage = "Lý do chuyển Manager phải từ 5 đến 1000 ký tự.")]
    public string EscalationReason { get; set; } = null!;

    [StringLength(1000, ErrorMessage = "Đề xuất xử lý không được vượt quá 1000 ký tự.")]
    public string? ModeratorRecommendation { get; set; }
}

public class ManagerReportDecisionRequest
{
    [Required(ErrorMessage = "Quyết định xử lý là bắt buộc.")]
    [StringLength(50, ErrorMessage = "Quyết định xử lý không được vượt quá 50 ký tự.")]
    public string Decision { get; set; } = null!;

    [Required(ErrorMessage = "Ghi chú quyết định là bắt buộc.")]
    [StringLength(1000, MinimumLength = 1, ErrorMessage = "Ghi chú quyết định phải từ 1 đến 1000 ký tự.")]
    public string Note { get; set; } = null!;
}

public class ManagerReportDecisionResponse
{
    public Guid ReportId { get; set; }
    public int Status { get; set; }
    public string Decision { get; set; } = null!;
    public string Note { get; set; } = null!;
    public DateTime DecidedAt { get; set; }
    public bool AccountLocked { get; set; }
    public Guid? LockedUserId { get; set; }
}
