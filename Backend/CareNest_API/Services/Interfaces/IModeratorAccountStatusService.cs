using CareNest_API.DTOs.Moderation;

namespace CareNest_API.Services.Interfaces;

public interface IModeratorAccountStatusService
{
    Task<ModeratorAccountStatusResponse> ChangeStatusAsync(
        Guid actorId, Guid userId, ModeratorAccountStatusRequest request);
}

public sealed class ModeratorAccountStatusResponse
{
    public Guid UserId { get; set; }
    public int PreviousStatus { get; set; }
    public int Status { get; set; }
    public string Reason { get; set; } = string.Empty;
}
