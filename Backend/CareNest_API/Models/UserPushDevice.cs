namespace CareNest_API.Models;

/// <summary>
/// A device/browser registration that Firebase Cloud Messaging can target.
/// A user may have more than one active device, but an FCM token belongs to
/// only one active account at a time.
/// </summary>
public class UserPushDevice
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public string Token { get; set; } = null!;
    public string TokenHash { get; set; } = null!;
    public string Platform { get; set; } = null!;
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime LastSeenAt { get; set; }
    public DateTime? DeactivatedAt { get; set; }
    public bool IsDeleted { get; set; }

    public virtual User User { get; set; } = null!;
}
