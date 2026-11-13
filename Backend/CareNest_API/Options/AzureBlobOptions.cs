namespace CareNest_API.Options;

public sealed class AzureBlobOptions
{
    public const string SectionName = "AzureBlob";

    public string ConnectionString { get; init; } = string.Empty;
    public string AvatarContainer { get; init; } = "avatars";
    public int AvatarReadSasMinutes { get; init; } = 15;
    public string VerificationDocumentContainer { get; init; } = "verification-documents";
    public int VerificationDocumentReadSasMinutes { get; init; } = 15;
    public string CareTaskEvidenceContainer { get; init; } = "care-task-evidence";
    public int CareTaskEvidenceReadSasMinutes { get; init; } = 15;
    public string ReportMediaContainer { get; init; } = "report-media";
    public int ReportMediaReadSasMinutes { get; init; } = 15;
    public string BlogMediaContainer { get; init; } = "blog-media";
}
