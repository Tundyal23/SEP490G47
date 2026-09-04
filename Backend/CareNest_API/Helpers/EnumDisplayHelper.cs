using CareNest_API.Enums;

namespace CareNest_API.Helpers;
    public static class EnumDisplayHelper
    {
    public static string GetDisplayName(EducationLevel level)
    {
        return level switch
        {
            EducationLevel.HighSchool => "Trung học",
            EducationLevel.College => "Cao đẳng",
            EducationLevel.Bachelor => "Đại học",
            EducationLevel.Master => "Thạc sĩ",
            EducationLevel.Other => "Khác",
            _ => level.ToString()
        };
    }

    public static string GetDisplayName(ProficiencyLevel level)
    {
        return level switch
        {
            ProficiencyLevel.Basic => "Cơ bản",
            ProficiencyLevel.Intermediate => "Trung cấp",
            ProficiencyLevel.Advanced => "Nâng cao",
            _ => level.ToString()
        };
    }

    public static string GetDisplayName(ElderCareLevel group)
    {
        return group switch
        {
            ElderCareLevel.Basic => "Mức chăm sóc cơ bản",
            ElderCareLevel.Intermediate => "Mức chăm sóc trung bình",
            ElderCareLevel.Advanced => "Mức chăm sóc nâng cao",
            ElderCareLevel.Special => "Mức chăm sóc đặc biệt",
            _ => group.ToString()
        };
    }

    public static string GetDisplayName(VerificationStatus status)
    {
        return status switch
        {
            VerificationStatus.NotSubmitted => "Chưa gửi",
            VerificationStatus.Pending => "Đang chờ duyệt",
            VerificationStatus.Approved => "Đã xác minh danh tính",
            VerificationStatus.Rejected => "Bị từ chối",
            _ => status.ToString()
        };
    }
}

