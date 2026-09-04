namespace CareNest_API.DTOs.Profile
{
    public class CreateCaregiverCertificateRequest
    {
        public string Name { get; set; } = string.Empty;
        public string? IssuingOrganization { get; set; }
        public string? CertificateUrl { get; set; }
    }
}
