using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.CareRequest;

public sealed class CareRequirementRequest
{
    [Required]
    public Guid SkillId { get; set; }

    public bool IsRequired { get; set; } = true;

    [Range(1, 3, ErrorMessage = "Mức thành thạo phải từ 1 đến 3.")]
    public int? MinProficiencyLevel { get; set; }
}
