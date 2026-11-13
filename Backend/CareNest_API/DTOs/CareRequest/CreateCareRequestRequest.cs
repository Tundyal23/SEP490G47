using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.CareRequest;

public class CreateCareRequestRequest
{
    [Required(ErrorMessage = "Tiêu đề không được để trống.")]
    [StringLength(200, MinimumLength = 5, ErrorMessage = "Tiêu đề phải từ 5 đến 200 ký tự.")]
    public string Title { get; set; } = string.Empty;

    [Required(ErrorMessage = "Mô tả không được để trống.")]
    [StringLength(3000, MinimumLength = 10, ErrorMessage = "Mô tả phải từ 10 đến 3000 ký tự.")]
    public string Description { get; set; } = string.Empty;

    [Range(1, 10, ErrorMessage = "Loại chăm sóc không hợp lệ.")]
    public int CareType { get; set; }

    [Range(0, double.MaxValue, ErrorMessage = "Mức giá thấp nhất không hợp lệ.")]
    public decimal? RateMin { get; set; }

    [Range(0, double.MaxValue, ErrorMessage = "Mức giá cao nhất không hợp lệ.")]
    public decimal? RateMax { get; set; }

    [Range(0, 5, ErrorMessage = "Loại mức giá không hợp lệ.")]
    public int RateType { get; set; }
    public bool RateNegotiable { get; set; }

    [Range(1, 20, ErrorMessage = "Số người cao tuổi cần chăm sóc phải từ 1 đến 20.")]
    public int? NumberOfElders { get; set; }

    [Required(ErrorMessage = "Vui lòng chọn người cao tuổi cần chăm sóc.")]
    public Guid ElderProfileId { get; set; }

    [StringLength(300, ErrorMessage = "Địa chỉ tối đa 300 ký tự.")]
    public string? Location { get; set; }

    [StringLength(100, ErrorMessage = "Tỉnh hoặc thành phố tối đa 100 ký tự.")]
    public string? City { get; set; }

    [StringLength(100, ErrorMessage = "Quận hoặc huyện tối đa 100 ký tự.")]
    public string? District { get; set; }

    [Range(7, 24, ErrorMessage = "Vĩ độ phải nằm trong phạm vi Việt Nam.")]
    public decimal? Latitude { get; set; }

    [Range(101, 111, ErrorMessage = "Kinh độ phải nằm trong phạm vi Việt Nam.")]
    public decimal? Longitude { get; set; }

    [Range(18, 80, ErrorMessage = "Độ tuổi tối thiểu của người chăm sóc phải từ 18 đến 80.")]
    public int? MinCaregiverAge { get; set; }

    [Range(18, 80, ErrorMessage = "Độ tuổi tối đa của người chăm sóc phải từ 18 đến 80.")]
    public int? MaxCaregiverAge { get; set; }

    [MaxLength(20, ErrorMessage = "Mỗi yêu cầu chỉ được chọn tối đa 20 kỹ năng.")]
    public List<CareRequirementRequest> Requirements { get; set; } = [];

    [MaxLength(28, ErrorMessage = "Mỗi yêu cầu chỉ được chọn tối đa 28 khung giờ.")]
    public List<CareRequestScheduleSlotRequest> ScheduleSlots { get; set; } = [];

    [Range(1, 2, ErrorMessage = "Trạng thái phải là 1 (hiển thị) hoặc 2 (ẩn).")]
    public int Status { get; set; } = 1;
}
