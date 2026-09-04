using CareNest_API.Enums;
using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.Profile;
    public class UpdateElderProfileRequest
    {
        [Display(Name = "Nhu cầu đặc biệt")]
        [StringLength(1000)]
        public string? SpecialNeeds { get; set; }
        [Display(Name = "Ghi chú")]
        [StringLength(1000)]
        public string? Notes { get; set; }
        [Display(Name = "Đặc điểm")]
        [StringLength(1000)]
        public string? Characteristic { get; set; }
        [Display(Name = "Nhóm tuổi của trẻ")]
        [Required]
        [EnumDataType(typeof(ElderCareLevel))]
        public ElderCareLevel? ElderCareLevel { get; set; }
    }

