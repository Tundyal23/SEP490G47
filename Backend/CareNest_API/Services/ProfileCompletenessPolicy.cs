using CareNest_API.DTOs.Profile;
using CareNest_API.Helpers;
using System.Text.RegularExpressions;

namespace CareNest_API.Services;

/// <summary>30/30/40 section policy. Optional elders and verification never contribute to this score.</summary>
public static class ProfileCompletenessPolicy
{
    public static ProfileCompletenessDto Calculate(PersonalProfileDto profile, DateOnly today)
    {
        var publicRoles = profile.Roles.Where(r => SystemRoles.Public.Contains(r, StringComparer.OrdinalIgnoreCase)).ToList();
        if (publicRoles.Count != 1 || profile.Roles.Any(r => !SystemRoles.Public.Contains(r, StringComparer.OrdinalIgnoreCase)))
            throw new InvalidOperationException("Hồ sơ cần có đúng một vai trò Family hoặc Caregiver.");
        var role = SystemRoles.Normalize(publicRoles[0])!;
        var personal = new List<string>();
        if (string.IsNullOrWhiteSpace(profile.FirstName)) personal.Add("Họ");
        if (string.IsNullOrWhiteSpace(profile.LastName)) personal.Add("Tên");
        if (string.IsNullOrWhiteSpace(profile.Email)) personal.Add("Email");
        if ((role == SystemRoles.Caregiver || !string.IsNullOrWhiteSpace(profile.PhoneNumber)) &&
            !Regex.IsMatch(profile.PhoneNumber ?? "", @"^0[35789][0-9]{8}$")) personal.Add("Số điện thoại Việt Nam hợp lệ");
        if (!profile.DateOfBirth.HasValue || profile.DateOfBirth.Value > today.AddYears(-18)) personal.Add("Ngày sinh (từ 18 tuổi)");
        if (profile.Gender is not (0 or 1 or 2)) personal.Add("Giới tính");
        var address = new List<string>();
        if (string.IsNullOrWhiteSpace(profile.City)) address.Add("Tỉnh/thành phố");
        if (string.IsNullOrWhiteSpace(profile.District)) address.Add("Quận/huyện");
        if (role == SystemRoles.Caregiver && string.IsNullOrWhiteSpace(profile.Address)) address.Add("Địa chỉ chi tiết");
        var details = new List<string>();
        if (role == SystemRoles.Family)
        {
            if (string.IsNullOrWhiteSpace(profile.FamilyDescription)) details.Add("Mô tả gia đình");
            if (profile.NumberOfElders is not (>= 1 and <= 20)) details.Add("Số người cần chăm sóc (1–20)");
        }
        else
        {
            if (string.IsNullOrWhiteSpace(profile.Bio)) details.Add("Giới thiệu bản thân");
            var maxExperience = MaximumExperience(profile.DateOfBirth, today);
            if (profile.YearsOfExperience is not (>= 0 and <= 80) || profile.YearsOfExperience > maxExperience) details.Add("Số năm kinh nghiệm hợp lệ với ngày sinh");
            if (profile.EducationLevel is not (>= 0 and <= 4)) details.Add("Trình độ học vấn");
            if (!profile.ExpectedSalaryMin.HasValue || !profile.ExpectedSalaryMax.HasValue ||
                RateValidationRules.GetFirstError(profile.ExpectedSalaryMin, profile.ExpectedSalaryMax, "Lương từ", "Đến") != null)
                details.Add("Mức lương hợp lệ theo quy định hiện tại");
            if (profile.MaxTravelDistance is not (>= 0 and <= 1000)) details.Add("Khoảng cách di chuyển tối đa");
            if (profile.Skills?.Count is not > 0) details.Add("Ít nhất một kỹ năng chăm sóc");
            if (profile.Availabilities?.Any(a => a.IsAvailable) != true) details.Add("Lịch làm việc");
        }
        return new(profile, role, [new("personal", "Thông tin cá nhân", 30, personal),
            new("address", "Thông tin địa chỉ", 30, address), new("profile", "Hồ sơ theo vai trò", 40, details)]);
    }

    private static int MaximumExperience(DateOnly? dateOfBirth, DateOnly today)
    {
        if (!dateOfBirth.HasValue) return 80;
        var age = today.Year - dateOfBirth.Value.Year;
        if (dateOfBirth.Value > today.AddYears(-age)) age--;
        return Math.Max(0, age - 18);
    }
}
