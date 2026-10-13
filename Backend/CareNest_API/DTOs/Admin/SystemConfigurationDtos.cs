namespace CareNest_API.DTOs.Admin;

public sealed class SystemConfigurationResponse
{
    public string Key { get; set; } = string.Empty;
    public string Group { get; set; } = string.Empty;
    public string Value { get; set; } = string.Empty;
    public string DataType { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public int SortOrder { get; set; }
    public int? Minimum { get; set; }
    public int? Maximum { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
}

public sealed class UpdateSystemConfigurationRequest
{
    public string Value { get; set; } = string.Empty;
    public string Reason { get; set; } = string.Empty;
}

public sealed class SystemConfigurationSecurityStatusResponse
{
    public bool JwtSigningKeyConfigured { get; set; }
    public bool SmtpHostConfigured { get; set; }
    public bool SmtpCredentialConfigured { get; set; }
    public bool AzureBlobConfigured { get; set; }
    public bool DatabaseConnectionConfigured { get; set; }
    public bool GoogleClientIdConfigured { get; set; }
    public bool PayOsCredentialConfigured { get; set; }
    public bool CassoCredentialConfigured { get; set; }
}
