using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.PushNotifications;

public sealed class RegisterPushDeviceRequest
{
    [Required]
    [StringLength(4096, MinimumLength = 20)]
    public string Token { get; set; } = string.Empty;

    [Required]
    [StringLength(30)]
    public string Platform { get; set; } = string.Empty;
}

public sealed class UnregisterPushDeviceRequest
{
    [Required]
    [StringLength(4096, MinimumLength = 20)]
    public string Token { get; set; } = string.Empty;
}
