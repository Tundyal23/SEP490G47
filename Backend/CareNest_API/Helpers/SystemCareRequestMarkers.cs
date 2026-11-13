namespace CareNest_API.Helpers;

/// <summary>
/// Identifies care requests generated solely to support a direct-hire contract.
/// They must never be presented as ordinary posts or moderation work items.
/// </summary>
public static class SystemCareRequestMarkers
{
    public const string DirectHire = "[SYSTEM_DIRECT_HIRE]";
}
