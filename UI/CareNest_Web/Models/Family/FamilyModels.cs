using System.ComponentModel.DataAnnotations;

namespace CareNest_Web.Models.Family;

public sealed class FamilyProfileDto
{
    public Guid UserId { get; set; }
    public string Email { get; set; } = string.Empty;
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public string? AvatarUrl { get; set; }
    public DateOnly? DateOfBirth { get; set; }
    public int? Gender { get; set; }
    public string? Address { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Ward { get; set; }
    public decimal? Latitude { get; set; }
    public decimal? Longitude { get; set; }
    public string? FamilyDescription { get; set; }
    public int? NumberOfElders { get; set; }
    public List<ElderDto> Elders { get; set; } = [];
}

public sealed class ElderDto
{
    public Guid Id { get; set; }
    public string? SpecialNeeds { get; set; }
    public string? Notes { get; set; }
    public string? Characteristic { get; set; }
    public byte? ElderCareLevel { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed class FamilyHomeViewModel
{
    public FamilyProfileDto? Profile { get; init; }
    public IReadOnlyList<ElderDto> Elders { get; init; } = [];
    public string? Error { get; init; }
}

public sealed class FamilyProfileForm
{
    [Required(ErrorMessage = "Vui lòng nhập họ.")]
    [StringLength(100)]
    public string FirstName { get; set; } = string.Empty;
    [Required(ErrorMessage = "Vui lòng nhập tên.")]
    [StringLength(100)]
    public string LastName { get; set; } = string.Empty;
    [StringLength(20)] public string? PhoneNumber { get; set; }
    [DataType(DataType.Date)] public DateOnly? DateOfBirth { get; set; }
    public int? Gender { get; set; }
    [StringLength(500)] public string? Address { get; set; }
    [StringLength(100)] public string? City { get; set; }
    [StringLength(100)] public string? District { get; set; }
    [StringLength(100)] public string? Ward { get; set; }
    [Range(-90, 90)] public decimal? Latitude { get; set; }
    [Range(-180, 180)] public decimal? Longitude { get; set; }

    public static FamilyProfileForm From(FamilyProfileDto dto) => new()
    {
        FirstName = dto.FirstName, LastName = dto.LastName, PhoneNumber = dto.PhoneNumber,
        DateOfBirth = dto.DateOfBirth, Gender = dto.Gender, Address = dto.Address,
        City = dto.City, District = dto.District, Ward = dto.Ward,
        Latitude = dto.Latitude, Longitude = dto.Longitude
    };
}

public sealed class FamilySetupForm
{
    [Required(ErrorMessage = "Vui lòng nhập mô tả gia đình.")]
    [StringLength(1000)]
    public string FamilyDescription { get; set; } = string.Empty;
    [Required(ErrorMessage = "Vui lòng nhập số người cần chăm sóc.")]
    [Range(1, 20, ErrorMessage = "Số người cần chăm sóc phải từ 1 đến 20.")]
    public int? NumberOfElders { get; set; }
}

public sealed class ElderForm
{
    [StringLength(1000)] public string? Characteristic { get; set; }
    [StringLength(1000)] public string? SpecialNeeds { get; set; }
    [StringLength(1000)] public string? Notes { get; set; }
    [Required(ErrorMessage = "Vui lòng chọn mức chăm sóc.")]
    [Range(0, 3, ErrorMessage = "Mức chăm sóc không hợp lệ.")]
    public byte? ElderCareLevel { get; set; }

    public static ElderForm From(ElderDto dto) => new()
    {
        Characteristic = dto.Characteristic, SpecialNeeds = dto.SpecialNeeds,
        Notes = dto.Notes, ElderCareLevel = dto.ElderCareLevel
    };
}
