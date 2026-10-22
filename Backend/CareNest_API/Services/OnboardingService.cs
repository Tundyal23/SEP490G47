using CareNest_API.DTOs.Profile;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using System.Text.RegularExpressions;


namespace CareNest_API.Services;
    public class OnboardingService : IOnboardingService
    {
    private const int MinWorkingAgeForExperience = 18;

    private readonly IUserRepository _userRepo;
    private readonly IFamilyRepository _familyRepo;
    private readonly IElderRepository _elderRepo;
    private readonly ICaregiverProfileRepository _caregiverProfileRepo;
    private readonly ICaregiverSkillRepository _caregiverSkillRepo;
    private readonly ICaregiverAvailabilityRepository _caregiverAvailabilityRepo;
    private readonly ICareRepository _careRepo;
    private readonly ILogger<OnboardingService> _logger;


    public OnboardingService(
        IUserRepository userRepo,
        IFamilyRepository familyRepo,
        IElderRepository elderRepo,
        ICaregiverProfileRepository caregiverProfileRepo,
        ICaregiverSkillRepository caregiverSkillRepo,
        ICaregiverAvailabilityRepository caregiverAvailabilityRepo,
        ICareRepository careRepo,
        ILogger<OnboardingService> logger)
    {
        _userRepo = userRepo;
        _familyRepo = familyRepo;
        _elderRepo = elderRepo;
        _caregiverProfileRepo = caregiverProfileRepo;
        _caregiverSkillRepo = caregiverSkillRepo;
        _caregiverAvailabilityRepo = caregiverAvailabilityRepo;
        _careRepo = careRepo;
        _logger = logger;
    }


    public async Task<OnboardingStatusDto> GetStatusAsync(Guid userId)
    {
        var roles = await _userRepo.GetRolesAsync(userId);
        var role = roles.FirstOrDefault() ?? string.Empty;

        var user = await _userRepo.FindByIdAsync(userId)
            ?? throw new InvalidOperationException("Nguoi dung khong ton tai.");

        var hasBasicInfo =
            !string.IsNullOrWhiteSpace(user.FirstName) &&
            !string.IsNullOrWhiteSpace(user.LastName) &&
            ((role.Equals(SystemRoles.Family, StringComparison.OrdinalIgnoreCase) && string.IsNullOrWhiteSpace(user.PhoneNumber)) || Regex.IsMatch(user.PhoneNumber ?? "", @"^0[35789][0-9]{8}$")) &&
            user.DateOfBirth.HasValue && user.DateOfBirth.Value <= DateOnly.FromDateTime(DateTime.UtcNow).AddYears(-18) &&
            user.Gender is 0 or 1 or 2 &&
            (role.Equals(SystemRoles.Family, StringComparison.OrdinalIgnoreCase) || !string.IsNullOrWhiteSpace(user.Address)) &&
            !string.IsNullOrWhiteSpace(user.City) &&
            !string.IsNullOrWhiteSpace(user.District);

        // Nếu thiếu thông tin cơ bản, PHẢI chọn role trước 
        // (vì không thể điền FirstName/LastName/City/District mà không biết role)
        if (!hasBasicInfo)
        {
            if (string.IsNullOrEmpty(role))
            {
                return new OnboardingStatusDto
                {
                    Role = string.Empty,
                    RequiresOnboarding = true,
                    NextStep = "SelectRole"
                };
            }

            // Nếu user có role nhưng thiếu basic info, hãy tiến hành điền basic info
            var status = new OnboardingStatusDto
            {
                Role = role,
                RequiresOnboarding = true,
                NextStep = role.Equals("Caregiver", StringComparison.OrdinalIgnoreCase)
                    ? "CaregiverBasicInfo"
                    : "FamilyBasicInfo"
            };
            return status;
        }

        // Nếu chưa chọn role mà đã có thông tin cơ bản, yêu cầu chọn role
        if (string.IsNullOrEmpty(role))
        {
            return new OnboardingStatusDto
            {
                Role = string.Empty,
                RequiresOnboarding = true,
                NextStep = "SelectRole"
            };
        }

        var finalStatus = new OnboardingStatusDto
        {
            Role = role,
            RequiresOnboarding = false,
            NextStep = "Completed"
        };

        if (role.Equals("Family", StringComparison.OrdinalIgnoreCase))
        {
            var familyProfile = await _familyRepo.FindByUserIdAsync(userId);
            if (familyProfile == null)
            {
                finalStatus.RequiresOnboarding = true;
                finalStatus.NextStep = "FamilyProfile";
                return finalStatus;
            }

            if (string.IsNullOrWhiteSpace(familyProfile.FamilyDescription) || familyProfile.NumberOfElders is not (>= 1 and <= 20))
            {
                finalStatus.RequiresOnboarding = true;
                finalStatus.NextStep = "FamilyProfile";
                return finalStatus;
            }

            // Family đã đủ thông tin (children là tùy chọn, không bắt buộc để hoàn thành onboarding)
            finalStatus.RequiresOnboarding = false;
            finalStatus.NextStep = "Completed";
            return finalStatus;
        }

        if (role.Equals("Caregiver", StringComparison.OrdinalIgnoreCase))
        {
            var caregiverProfile = await _caregiverProfileRepo.FindByUserIdAsync(userId);
            if (caregiverProfile == null ||
                string.IsNullOrWhiteSpace(caregiverProfile.Bio) ||
                caregiverProfile.YearsOfExperience is not (>= 0 and <= 80) ||
                caregiverProfile.YearsOfExperience > Math.Max(0, CalculateAge(user.DateOfBirth!.Value, DateOnly.FromDateTime(DateTime.UtcNow)) - 18) ||
                caregiverProfile.EducationLevel is not (>= 0 and <= 4) ||
                caregiverProfile.ExpectedRateMin == null ||
                caregiverProfile.ExpectedRateMax == null ||
                RateValidationRules.GetFirstError(caregiverProfile.ExpectedRateMin, caregiverProfile.ExpectedRateMax, "Lương từ", "Đến") != null ||
                caregiverProfile.MaxTravelDistance is not (>= 0 and <= 1000))
            {
                finalStatus.RequiresOnboarding = true;
                finalStatus.NextStep = "CaregiverProfile";
                return finalStatus;
            }

            var skills = await _caregiverSkillRepo.GetByCaregiverProfileIdAsync(caregiverProfile.Id);
            if (skills.Count == 0)
            {
                finalStatus.RequiresOnboarding = true;
                finalStatus.NextStep = "CaregiverSkills";
                return finalStatus;
            }

            var availabilities = await _caregiverAvailabilityRepo.GetByCaregiverProfileIdAsync(caregiverProfile.Id);
            if (!availabilities.Any(a => a.IsAvailable))
            {
                finalStatus.RequiresOnboarding = true;
                finalStatus.NextStep = "CaregiverAvailability";
                return finalStatus;
            }

            finalStatus.RequiresOnboarding = false;
            finalStatus.NextStep = "Completed";
        }

        return finalStatus;
    }

    public async Task<List<SkillSelectionDto>> GetAllSkillsAsync()
    {
        var skills = await _careRepo.getActiveSkills();

        return skills.Select(s => new SkillSelectionDto
        {
            SkillId = s.Id,
            SkillName = s.Name,
            Category = s.Category
        }).ToList();
    }

    public async Task<CaregiverProfile> UpdateCaregiverProfileAsync(Guid userId, UpdateCaregiverProfileRequest request)
    {
        await EnsureCaregiverAsync(userId);
        var normalizedBio = NormalizeOptionalText(request.Bio, 2000, "Giới thiệu bản thân");
        if (request.YearsOfExperience is < 0 or > 80)
            throw new InvalidOperationException("Số năm kinh nghiệm phải trong khoảng 0-80.");

        if (request.MaxTravelDistance is < 0 or > 1000)
            throw new InvalidOperationException("Khoảng cách di chuyển tối đa phải trong khoảng 0-1000 km.");

        if (request.EducationLevel.HasValue &&
            !Enum.IsDefined(typeof(EducationLevel), request.EducationLevel.Value))
        {
            throw new InvalidOperationException("Trình độ học vấn không hợp lệ.");
        }

        var rateValidationError = RateValidationRules.GetFirstError(
            request.ExpectedRateMin,
            request.ExpectedRateMax,
            "Lương từ",
            "Đến");
        if (!string.IsNullOrWhiteSpace(rateValidationError))
            throw new InvalidOperationException(rateValidationError);

        var user = await _userRepo.FindByIdAsync(userId)
            ?? throw new InvalidOperationException("Không tìm thấy người dùng.");

        if (!user.DateOfBirth.HasValue)
            throw new InvalidOperationException("Vui lòng hoàn tất Bước 1 và nhập ngày sinh trước khi khai báo kinh nghiệm.");

        if (request.YearsOfExperience.HasValue)
        {
            var today = DateOnly.FromDateTime(DateTime.Today);
            var age = CalculateAge(user.DateOfBirth.Value, today);
            var maxLogicalExperience = Math.Max(0, age - MinWorkingAgeForExperience);

            if (request.YearsOfExperience.Value > maxLogicalExperience)
            {
                throw new InvalidOperationException(
                    $"Số năm kinh nghiệm không hợp lý với ngày sinh đã chọn.");
            }
        }

        var profile = await _caregiverProfileRepo.FindByUserIdAsync(userId);
        if (profile == null)
        {
            profile = new CaregiverProfile
            {
                Id = Guid.NewGuid(),
                UserId = userId,
                RateType = 0,
                ProfileCompleteness = 0,
                TotalReviews = 0,
                IsDeleted = false,
                CreatedAt = DateTime.UtcNow,
                CreatedBy = userId,
                VerificationStatus = (int)VerificationStatus.NotSubmitted
            };
            _caregiverProfileRepo.Add(profile);
        }

        profile.Bio = normalizedBio;
        profile.YearsOfExperience = request.YearsOfExperience;
        profile.EducationLevel = (int?)request.EducationLevel;
        profile.ExpectedRateMin = request.ExpectedRateMin;
        profile.ExpectedRateMax = request.ExpectedRateMax;
        profile.MaxTravelDistance = request.MaxTravelDistance;
        profile.UpdatedAt = DateTime.UtcNow;
        profile.UpdatedBy = userId;

        try
        {
            await _caregiverProfileRepo.SaveChangesAsync();
        }
        catch (DbUpdateException ex)
        {
            _logger.LogError(ex, "Lỗi lưu hồ sơ onboarding caregiver cho UserId={UserId}", userId);
            throw new InvalidOperationException(BuildFriendlyDbUpdateMessage(ex));
        }

        return profile;
    }

    public async Task UpdateCaregiverSkillsAsync(Guid userId, UpdateCaregiverSkillsRequest request)
    {
        await EnsureCaregiverAsync(userId);
        if (request.Skills == null || request.Skills.Any(s => s == null || s.SkillId == Guid.Empty ||
                (s.ProficiencyLevel.HasValue && !Enum.IsDefined(typeof(ProficiencyLevel), s.ProficiencyLevel.Value))))
            throw new InvalidOperationException("Kỹ năng hoặc trình độ kỹ năng không hợp lệ.");
        var skillIds = request.Skills.Select(s => s.SkillId).ToList();
        if (skillIds.Distinct().Count() != skillIds.Count)
            throw new InvalidOperationException("Danh sách kỹ năng không được trùng lặp.");
        if (skillIds.Count > 0 && (await _careRepo.GetActiveSkillsByIdsAsync(skillIds)).Count != skillIds.Count)
            throw new InvalidOperationException("Một số kỹ năng không tồn tại hoặc đã ngừng hoạt động. Vui lòng tải lại danh sách.");
        var profile = await _caregiverProfileRepo.FindByUserIdAsync(userId)
            ?? throw new InvalidOperationException("Chưa có hồ sơ caregiver.");

        var existing = await _caregiverSkillRepo.GetByCaregiverProfileIdAsync(profile.Id);
        if (existing.Any())
            _caregiverSkillRepo.RemoveRange(existing);
        var now = DateTime.UtcNow;
        var newSkills = request.Skills.Select(s => new CaregiverSkill
        {
            Id = Guid.NewGuid(),
            CaregiverProfileId = profile.Id,
            SkillId = s.SkillId,
            ProficiencyLevel = (int?)s.ProficiencyLevel,
            CreatedAt = now,
            CreatedBy = userId
        });

        _caregiverSkillRepo.AddRange(newSkills);
        try
        {
            await _caregiverSkillRepo.SaveChangesAsync();
        }
        catch (DbUpdateException ex)
        {
            _logger.LogError(ex, "Lỗi lưu kỹ năng onboarding caregiver cho UserId={UserId}", userId);
            throw new InvalidOperationException(BuildFriendlyDbUpdateMessage(ex));
        }
    }

    public async Task UpdateCaregiverAvailabilityAsync(Guid userId, UpdateCaregiverAvailabilityRequest request)
    {
        await EnsureCaregiverAsync(userId);
        if (request.Availability == null || request.Availability.Count > 7 ||
            request.Availability.Any(day => day == null || day.DayOfWeek is < 0 or > 6) ||
            request.Availability.Select(day => day.DayOfWeek).Distinct().Count() != request.Availability.Count)
            throw new InvalidOperationException("Lịch làm việc phải có ngày hợp lệ từ 0 đến 6 và không được trùng ngày.");
        var profile = await _caregiverProfileRepo.FindByUserIdAsync(userId)
            ?? throw new InvalidOperationException("Chưa có hồ sơ caregiver.");

        var existing = await _caregiverAvailabilityRepo.GetByCaregiverProfileIdAsync(profile.Id);
        if (existing.Any())
            _caregiverAvailabilityRepo.RemoveRange(existing);

        var items = new List<CaregiverAvailability>();
        var now = DateTime.UtcNow;

        foreach (var day in request.Availability)
        {
            // TimeSlot: 0=Morning, 1=Afternoon, 2=Evening, 3=Night
            if (day.Morning)
                items.Add(CreateAvailability(profile.Id, day.DayOfWeek, 0, userId, now));
            if (day.Afternoon)
                items.Add(CreateAvailability(profile.Id, day.DayOfWeek, 1, userId, now));
            if (day.Evening)
                items.Add(CreateAvailability(profile.Id, day.DayOfWeek, 2, userId, now));
            if (day.Night)
                items.Add(CreateAvailability(profile.Id, day.DayOfWeek, 3, userId, now));
        }

        if (items.Any())
            _caregiverAvailabilityRepo.AddRange(items);

        try
        {
            await _caregiverAvailabilityRepo.SaveChangesAsync();
        }
        catch (DbUpdateException ex)
        {
            _logger.LogError(ex, "Lỗi lưu lịch làm việc onboarding caregiver cho UserId={UserId}", userId);
            throw new InvalidOperationException(BuildFriendlyDbUpdateMessage(ex));
        }
    }

    private static CaregiverAvailability CreateAvailability(Guid caregiverProfileId, int dayOfWeek, int timeSlot, Guid userId, DateTime now) =>
        new()
        {
            Id = Guid.NewGuid(),
            CaregiverProfileId = caregiverProfileId,
            DayOfWeek = dayOfWeek,
            TimeSlot = timeSlot,
            IsAvailable = true,
            CreatedAt = now,
            CreatedBy = userId
        };

    private static string? NormalizeOptionalText(string? value, int maxLength, string fieldName)
    {
        if (string.IsNullOrWhiteSpace(value))
            return null;

        var normalized = value.Trim();
        if (normalized.Length > maxLength)
            throw new InvalidOperationException($"{fieldName} không được vượt quá {maxLength} ký tự.");

        return normalized;
    }

    private async Task EnsureCaregiverAsync(Guid userId)
    {
        if (!(await _userRepo.GetRolesAsync(userId)).Contains(SystemRoles.Caregiver, StringComparer.OrdinalIgnoreCase))
            throw new UnauthorizedAccessException("Bạn không có quyền cập nhật hồ sơ người chăm sóc.");
    }

    private static int CalculateAge(DateOnly dateOfBirth, DateOnly today)
    {
        var age = today.Year - dateOfBirth.Year;
        if (dateOfBirth > today.AddYears(-age))
            age--;
        return age;
    }

    private static string BuildFriendlyDbUpdateMessage(DbUpdateException ex)
    {
        var sqlEx = ex.GetBaseException() as SqlException;
        if (sqlEx == null)
            return "Không thể lưu dữ liệu hồ sơ. Vui lòng kiểm tra lại thông tin.";

        if ((sqlEx.Number == 2601 || sqlEx.Number == 2627) &&
            sqlEx.Message.Contains("UQ_NannyProfiles_UserId", StringComparison.OrdinalIgnoreCase))
        {
            return "Hồ sơ bảo mẫu đã tồn tại. Vui lòng tải lại trang và thử lại.";
        }

        if ((sqlEx.Number == 2601 || sqlEx.Number == 2627) &&
            sqlEx.Message.Contains("UQ_CaregiverSkills_CaregiverProfileId_SkillId", StringComparison.OrdinalIgnoreCase))
        {
            return "Danh sách kỹ năng có mục bị trùng. Vui lòng kiểm tra lại.";
        }

        if (sqlEx.Number == 515)
        {
            var (column, table) = TryExtractSqlColumnAndTable(sqlEx.Message);
            if (!string.IsNullOrWhiteSpace(column))
            {
                var target = string.IsNullOrWhiteSpace(table) ? column : $"{table}.{column}";
                return $"Thiếu dữ liệu bắt buộc: {target}.";
            }

            return "Thiếu dữ liệu bắt buộc để lưu hồ sơ.";
        }

        if (sqlEx.Number == 8152 || sqlEx.Number == 2628)
            return "Một số trường vượt quá độ dài cho phép. Vui lòng rút gọn nội dung và thử lại.";

        if (sqlEx.Number == 547)
            return "Dữ liệu cập nhật không hợp lệ theo ràng buộc hệ thống.";

        return $"Không thể lưu dữ liệu hồ sơ (SQL {sqlEx.Number}).";
    }

    private static (string? Column, string? Table) TryExtractSqlColumnAndTable(string? sqlMessage)
    {
        if (string.IsNullOrWhiteSpace(sqlMessage))
            return (null, null);

        var match = Regex.Match(sqlMessage, @"column '([^']+)'.*table '([^']+)'", RegexOptions.IgnoreCase);
        if (!match.Success)
            return (null, null);

        var column = match.Groups.Count > 1 ? match.Groups[1].Value : null;
        var table = match.Groups.Count > 2 ? match.Groups[2].Value : null;
        return (column, table);
    }
}

