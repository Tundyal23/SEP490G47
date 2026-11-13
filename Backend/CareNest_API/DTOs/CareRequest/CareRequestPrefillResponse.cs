namespace CareNest_API.DTOs.CareRequest;

public sealed class CareRequestPrefillResponse
{
    public Guid FamilyProfileId { get; set; }
    public string FamilyName { get; set; } = string.Empty;
    public List<CareRequestElderResponse> Elders { get; set; } = [];
    public List<CareRequestSkillOptionResponse> Skills { get; set; } = [];
}

public sealed class CareRequestElderResponse
{
    public Guid Id { get; set; }
    public string? Characteristic { get; set; }
    public string? SpecialNeeds { get; set; }
    public string? Notes { get; set; }
    public byte? ElderCareLevel { get; set; }
}

public sealed class CareRequestSkillOptionResponse
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
}
