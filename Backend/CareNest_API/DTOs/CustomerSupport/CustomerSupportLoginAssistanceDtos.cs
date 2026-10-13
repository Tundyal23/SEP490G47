using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.CustomerSupport;

public sealed class CustomerSupportLoginAssistanceResponse
{
    public Guid CustomerUserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string MaskedEmail { get; set; } = string.Empty;
    public IReadOnlyList<string> Roles { get; set; } = [];
    public string AccountStatus { get; set; } = string.Empty;
    public string AccountStatusLabel { get; set; } = string.Empty;
    public string AuthProvider { get; set; } = string.Empty;
    public bool EmailConfirmed { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public bool CanResendVerificationOtp { get; set; }
    public bool CanSendPasswordResetOtp { get; set; }
}

public sealed class CustomerSupportOtpAssistanceRequest
{
    [Required(ErrorMessage = "Lý do hỗ trợ là bắt buộc.")]
    [StringLength(500, ErrorMessage = "Lý do hỗ trợ không được vượt quá 500 ký tự.")]
    public string Reason { get; set; } = string.Empty;

    public Guid? CustomerSupportRequestId { get; set; }
}

public sealed class CustomerSupportOtpAssistanceResponse
{
    public Guid CustomerUserId { get; set; }
    public string Action { get; set; } = string.Empty;
    public string MaskedEmail { get; set; } = string.Empty;
    public DateTime ExpiresAt { get; set; }
    public string Message { get; set; } = string.Empty;
}
