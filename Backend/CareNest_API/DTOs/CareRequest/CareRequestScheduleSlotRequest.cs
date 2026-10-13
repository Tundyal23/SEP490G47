using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.CareRequest;

public sealed class CareRequestScheduleSlotRequest
{
    [Range(0, 6, ErrorMessage = "Ngày trong tuần phải từ 0 (Chủ nhật) đến 6 (Thứ bảy).")]
    public int DayOfWeek { get; set; }

    [Range(0, 3, ErrorMessage = "Khung giờ phải từ 0 đến 3.")]
    public int TimeSlot { get; set; }

    public bool IsRequired { get; set; } = true;
}
