using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.Profile;

public class UpdateFamilyProfileRequest
{
        [Required(ErrorMessage = "Mô tả gia đình là bắt buộc.")]
        [StringLength(1000, ErrorMessage = "Mô tả gia đình không được vượt quá 1000 ký tự.")]
        public string? FamilyDescription { get; set; }

        [Required(ErrorMessage = "Số lượng người cần chăm sóc là bắt buộc.")]
        [Range(1, 20, ErrorMessage = "Số lượng người cần chăm sóc phải trong khoảng 1-20.")]
        public int? NumberOfElders { get; set; }
}

public class FamilyOnboardingElderRequest
{
    [StringLength(1000, ErrorMessage = "Nhu cầu đặc biệt không được vượt quá 1000 ký tự.")]
    public string? SpecialNeeds { get; set; }

    [StringLength(1000, ErrorMessage = "Ghi chú không được vượt quá 1000 ký tự.")]
    public string? Notes { get; set; }

    [StringLength(1000, ErrorMessage = "Đặc điểm không được vượt quá 1000 ký tự.")]
    public string? Characteristic { get; set; }

    [Required(ErrorMessage = "Mức chăm sóc của người cần chăm sóc là bắt buộc.")]
    [Range(0, 3, ErrorMessage = "Mức chăm sóc của người cần chăm sóc không hợp lệ.")]
    public byte? ElderCareLevel { get; set; }
}