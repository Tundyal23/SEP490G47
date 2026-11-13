namespace CareNest_API.Models;

public partial class CareTaskEvidence
{
    public Guid Id { get; set; }
    public Guid CareTaskOccurrenceId { get; set; }
    public byte MediaType { get; set; }
    public string StorageProvider { get; set; } = "AzureBlob";
    public string StorageKey { get; set; } = null!;
    public string FileName { get; set; } = null!;
    public string MimeType { get; set; } = null!;
    public long FileSizeBytes { get; set; }
    public int? DurationSeconds { get; set; }
    public DateTime UploadedAt { get; set; }
    public Guid UploadedByUserId { get; set; }
    public bool IsDeleted { get; set; }

    public virtual CareTaskOccurrence CareTaskOccurrence { get; set; } = null!;
    public virtual User UploadedByUser { get; set; } = null!;
}
