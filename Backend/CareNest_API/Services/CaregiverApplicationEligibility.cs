using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;

namespace CareNest_API.Services;

internal sealed record CaregiverApplicationEligibility(bool CanApply, string? BlockReason)
{
    public static async Task<CaregiverApplicationEligibility> CheckAsync(
        CaregiverProfile caregiver,
        ICareApplicationRepository repository)
    {
        if (caregiver.VerificationStatus != (int)VerificationStatus.Approved)
            return new(false, "Bạn cần xác minh CCCD trước khi ứng tuyển.");

        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var hasCertificate = await repository.HasApprovedCertificateAsync(caregiver.Id, today);
        var hasHealthCertificate = await repository.HasApprovedHealthCertificateAsync(
            caregiver.Id, DateTime.UtcNow.Date);

        if (!hasCertificate && !hasHealthCertificate)
            return new(false, "Bạn cần có chứng chỉ đã duyệt và giấy khám sức khỏe còn hiệu lực trước khi ứng tuyển.");
        if (!hasCertificate)
            return new(false, "Bạn cần có ít nhất một chứng chỉ đã được duyệt trước khi ứng tuyển.");
        if (!hasHealthCertificate)
            return new(false, "Bạn cần có giấy khám sức khỏe đã duyệt và còn hiệu lực trước khi ứng tuyển.");

        return new(true, null);
    }
}
