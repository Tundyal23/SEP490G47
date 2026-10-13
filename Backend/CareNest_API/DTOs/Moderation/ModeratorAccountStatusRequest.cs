namespace CareNest_API.DTOs.Moderation;

public sealed class ModeratorAccountStatusRequest
{
    public int Status { get; set; }
    public string Reason { get; set; } = string.Empty;
}
