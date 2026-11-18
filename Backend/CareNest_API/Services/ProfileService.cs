using CareNest_API.DTOs.Profile;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Helpers;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public class ProfileService : IProfileService
{
    private readonly IUserRepository _userRepository;
    private readonly IFamilyRepository _familyRepository;
    private readonly IElderRepository _elderRepository;
    private readonly ICaregiverProfileRepository _caregiverProfileRepository;
    private readonly ICaregiverSkillRepository _caregiverSkillRepository;
    private readonly ICaregiverCertificateRepository _caregiverCertificateRepository;
    private readonly ICaregiverAvailabilityRepository _caregiverAvailabilityRepository;
    private readonly IVerificationRepository _verificationRepository;
    private readonly IAzureBlobStorageService _blobStorageService;
    private readonly IAvatarUrlResolver _avatarUrlResolver;
    private readonly ILogger<ProfileService> _logger;

    public ProfileService(
        IUserRepository userRepository,
        IFamilyRepository familyRepository,
        IElderRepository elderRepository,
        ICaregiverProfileRepository caregiverProfileRepository,
        ICaregiverSkillRepository caregiverSkillRepository,
        ICaregiverCertificateRepository caregiverCertificateRepository,
        ICaregiverAvailabilityRepository caregiverAvailabilityRepository,
        IVerificationRepository verificationRepository,
        IAzureBlobStorageService blobStorageService,
        IAvatarUrlResolver avatarUrlResolver,
        ILogger<ProfileService> logger)
    {
        _userRepository = userRepository;
        _familyRepository = familyRepository;
        _elderRepository = elderRepository;
        _caregiverProfileRepository = caregiverProfileRepository;
        _caregiverSkillRepository = caregiverSkillRepository;
        _caregiverCertificateRepository = caregiverCertificateRepository;
        _caregiverAvailabilityRepository = caregiverAvailabilityRepository;
        _verificationRepository = verificationRepository;
        _blobStorageService = blobStorageService;
        _avatarUrlResolver = avatarUrlResolver;
        _logger = logger;
    }

    public async Task<PersonalProfileDto> GetPersonalProfileAsync(Guid userId) =>
        await BuildProfileAsync(userId);

    public async Task<PersonalProfileDto> GetPublicProfileAsync(Guid? requesterUserId, Guid targetUserId)
    {
        var profile = await BuildProfileAsync(targetUserId);
        if (requesterUserId == targetUserId)
            return profile;

        var canViewFamilyCareDetails = false;
        if (requesterUserId.HasValue && HasRole(profile.Roles, "Family"))
        {
            var requester = await _userRepository.FindByIdAsync(requesterUserId.Value);
            if (requester is { IsDeleted: false, Status: (int)UserStatus.Active })
            {
                var requesterRoles = await _userRepository.GetRolesAsync(requesterUserId.Value);
                canViewFamilyCareDetails = HasRole(requesterRoles, "Caregiver") ||
                    HasRole(requesterRoles, "Moderator");
            }
        }

        profile.PhoneNumber = MaskPhone(profile.PhoneNumber);
        if (!canViewFamilyCareDetails)
        {
            profile.Elders = null;
            profile.Notes = null;
            profile.SpecialNeeds = null;
            profile.Characteristic = null;
            profile.ElderCareLevel = null;
            profile.Address = null;
            profile.Ward = null;
            profile.Latitude = null;
            profile.Longitude = null;
        }
        return profile;
    }

    public async Task<PersonalProfileDto> UpdatePersonalInfoAsync(Guid userId, UpdatePersonalInfoRequest request)
    {
        var user = await GetUserAsync(userId);
        var firstName = request.FirstName?.Trim();
        var lastName = request.LastName?.Trim();

        if (string.IsNullOrWhiteSpace(firstName) || string.IsNullOrWhiteSpace(lastName))
            throw new InvalidOperationException("Họ và tên là bắt buộc.");

        if (request.DateOfBirth.HasValue && request.DateOfBirth.Value > DateOnly.FromDateTime(DateTime.UtcNow))
            throw new InvalidOperationException("Ngày sinh không được lớn hơn ngày hiện tại.");
        if (request.DateOfBirth.HasValue && request.DateOfBirth.Value > DateOnly.FromDateTime(DateTime.UtcNow).AddYears(-18))
            throw new InvalidOperationException("Người dùng phải từ 18 tuổi trở lên.");
        if (request.Gender.HasValue && request.Gender is not (0 or 1 or 2))
            throw new InvalidOperationException("Giới tính không hợp lệ.");

        var phoneNumber = NormalizePhone(request.PhoneNumber);
        if (!string.IsNullOrWhiteSpace(phoneNumber) &&
            !string.Equals(phoneNumber, user.PhoneNumber, StringComparison.Ordinal) &&
            await _userRepository.IsPhoneInUseAsync(phoneNumber))
        {
            throw new InvalidOperationException("Số điện thoại đã được sử dụng bởi tài khoản khác.");
        }

        var previousAvatarReference = user.AvatarUrl;
        var avatarChanged = false;

        user.FirstName = firstName;
        user.LastName = lastName;
        user.PhoneNumber = phoneNumber;
        if (request.AvatarUrl is not null)
        {
            var avatarUrl = NormalizeOptional(request.AvatarUrl, 500, "Đường dẫn ảnh đại diện");
            if (avatarUrl?.StartsWith("blob://", StringComparison.OrdinalIgnoreCase) == true)
            {
                throw new InvalidOperationException("Vui lòng sử dụng chức năng tải ảnh đại diện để thay đổi avatar.");
            }

            // Profile responses expose a short-lived SAS URL. Receiving that URL back must not replace the stored blob key.
            if (!IsAzureBlobUrl(avatarUrl))
            {
                avatarChanged = !string.Equals(user.AvatarUrl, avatarUrl, StringComparison.Ordinal);
                user.AvatarUrl = avatarUrl;
            }
        }
        user.DateOfBirth = request.DateOfBirth;
        user.Gender = request.Gender;
        user.Address = NormalizeOptional(request.Address, 500, "Địa chỉ");
        user.City = NormalizeOptional(request.City, 100, "Tỉnh/thành phố");
        user.District = NormalizeOptional(request.District, 100, "Quận/huyện");
        user.Ward = NormalizeOptional(request.Ward, 100, "Phường/xã");
        user.Latitude = request.Latitude;
        user.Longitude = request.Longitude;
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = userId;

        var roles = await _userRepository.GetRolesAsync(userId);
        if (HasRole(roles, "Caregiver"))
            await UpdateCaregiverFieldsAsync(user, userId, request);

        await _userRepository.SaveChangesAsync();
        if (avatarChanged)
            await DeletePreviousAvatarBestEffortAsync(previousAvatarReference);
        return await BuildProfileAsync(userId);
    }

    public async Task<string> UploadAvatarAsync(Guid userId, IFormFile file)
    {
        var user = await GetUserAsync(userId);
        var previousAvatarReference = user.AvatarUrl;
        var avatarReference = await _blobStorageService.UploadAvatarAsync(userId, file);

        user.AvatarUrl = avatarReference;
        user.UpdatedAt = DateTime.UtcNow;
        user.UpdatedBy = userId;
        try
        {
            await _userRepository.SaveChangesAsync();
        }
        catch
        {
            await _blobStorageService.DeleteAvatarIfManagedAsync(avatarReference);
            throw;
        }

        await DeletePreviousAvatarBestEffortAsync(previousAvatarReference);
        return _avatarUrlResolver.Resolve(avatarReference)
            ?? throw new InvalidOperationException("Không thể tạo liên kết ảnh đại diện.");
    }

    public async Task AddCaregiverCertificateAsync(Guid userId, CreateCaregiverCertificateRequest request)
    {
        await EnsureRoleAsync(userId, "Caregiver");
        var profile = await _caregiverProfileRepository.FindByUserIdAsync(userId)
            ?? throw new InvalidOperationException("Vui lòng hoàn tất hồ sơ caregiver trước khi thêm chứng chỉ.");

        var name = NormalizeOptional(request.Name, 200, "Tên chứng chỉ");
        if (string.IsNullOrWhiteSpace(name))
            throw new InvalidOperationException("Tên chứng chỉ là bắt buộc.");

        _caregiverCertificateRepository.Add(new CaregiverCertificate
        {
            Id = Guid.NewGuid(),
            CaregiverProfileId = profile.Id,
            Name = name,
            IssuingOrganization = NormalizeOptional(request.IssuingOrganization, 200, "Tổ chức cấp"),
            CertificateUrl = NormalizeOptional(request.CertificateUrl, 500, "Đường dẫn chứng chỉ"),
            VerificationStatus = (int)VerificationStatus.NotSubmitted,
            CreatedAt = DateTime.UtcNow,
            CreatedBy = userId,
            IsDeleted = false
        });
        await _caregiverCertificateRepository.SaveChangesAsync();
    }

    public async Task<List<ElderProfileDto>> GetElderProfilesAsync(Guid userId)
    {
        var family = await GetFamilyProfileForOwnerAsync(userId);
        var elders = await _elderRepository.GetByFamilyProfileIdAsync(family.Id);
        return elders.OrderBy(e => e.CreatedAt).Select(MapElder).ToList();
    }

    public async Task<ElderProfileDto> CreateElderProfileAsync(Guid userId, CreateElderProfileRequest request)
    {
        var family = await GetFamilyProfileForOwnerAsync(userId);
        var elder = new ElderProfile
        {
            Id = Guid.NewGuid(),
            FamilyProfileId = family.Id,
            SpecialNeeds = NormalizeOptional(request.SpecialNeeds, 1000, "Nhu cầu đặc biệt"),
            Notes = NormalizeOptional(request.Notes, 1000, "Ghi chú"),
            Characteristic = NormalizeOptional(request.Characteristic, 1000, "Đặc điểm"),
            ElderCareLevel = ValidateCareLevel(request.ElderCareLevel),
            CreatedAt = DateTime.UtcNow,
            CreatedBy = userId,
            IsDeleted = false
        };

        _elderRepository.Add(elder);
        await _elderRepository.SaveChangesAsync();
        return MapElder(elder);
    }

    public async Task<ElderProfileDto> UpdateElderProfileAsync(Guid userId, Guid elderId, UpdateElderProfileRequest request)
    {
        var family = await GetFamilyProfileForOwnerAsync(userId);
        var elder = await _elderRepository.FindByIdAndFamilyAsync(elderId, family.Id)
            ?? throw new InvalidOperationException("Không tìm thấy hồ sơ người cao tuổi.");

        elder.SpecialNeeds = NormalizeOptional(request.SpecialNeeds, 1000, "Nhu cầu đặc biệt");
        elder.Notes = NormalizeOptional(request.Notes, 1000, "Ghi chú");
        elder.Characteristic = NormalizeOptional(request.Characteristic, 1000, "Đặc điểm");
        elder.ElderCareLevel = ValidateCareLevel(request.ElderCareLevel);
        elder.UpdatedAt = DateTime.UtcNow;
        elder.UpdatedBy = userId;

        _elderRepository.Update(elder);
        await _elderRepository.SaveChangesAsync();
        return MapElder(elder);
    }

    public async Task DeleteElderProfileAsync(Guid userId, Guid elderId)
    {
        var family = await GetFamilyProfileForOwnerAsync(userId);
        var elder = await _elderRepository.FindByIdAndFamilyAsync(elderId, family.Id)
            ?? throw new InvalidOperationException("Không tìm thấy hồ sơ người cao tuổi.");

        _elderRepository.SoftDelete(elder, userId);
        await _elderRepository.SaveChangesAsync();
    }

    public async Task<FamilyProfile?> GetFamilyProfileByUserIdAsync(Guid userId) =>
        await _familyRepository.FindByUserIdAsync(userId);

    public async Task<Guid?> GetFamilyProfileIdByUserIdAsync(Guid userId) =>
        (await _familyRepository.FindByUserIdAsync(userId))?.Id;

    public async Task UpdateFamilyOnboardingProfileAsync(Guid userId, UpdateFamilyProfileRequest request)
    {
        await EnsureRoleAsync(userId, "Family");
        var description = NormalizeOptional(request.FamilyDescription, 1000, "Mô tả gia đình");
        if (string.IsNullOrWhiteSpace(description) || request.NumberOfElders is < 1 or > 20)
            throw new InvalidOperationException("Vui lòng nhập mô tả gia đình và số người cần chăm sóc từ 1 đến 20.");

        var family = await _familyRepository.FindByUserIdAsync(userId);
        if (family == null)
        {
            family = new FamilyProfile
            {
                Id = Guid.NewGuid(),
                UserId = userId,
                CreatedAt = DateTime.UtcNow,
                CreatedBy = userId,
                IsDeleted = false
            };
            _familyRepository.Add(family);
        }

        family.FamilyDescription = description;
        family.NumberOfElders = request.NumberOfElders;
        family.UpdatedAt = DateTime.UtcNow;
        family.UpdatedBy = userId;
        await _familyRepository.SaveChangesAsync();
    }

    private async Task<PersonalProfileDto> BuildProfileAsync(Guid userId)
    {
        var user = await GetUserAsync(userId);
        var roles = await _userRepository.GetRolesAsync(userId);
        var dto = new PersonalProfileDto
        {
            UserId = user.Id,
            Email = user.Email,
            FirstName = user.FirstName,
            LastName = user.LastName,
            PhoneNumber = user.PhoneNumber,
            AvatarUrl = _avatarUrlResolver.Resolve(user.AvatarUrl),
            DateOfBirth = user.DateOfBirth,
            Age = CalculateAge(user.DateOfBirth),
            Gender = user.Gender,
            Address = user.Address,
            City = user.City,
            District = user.District,
            Ward = user.Ward,
            Latitude = user.Latitude,
            Longitude = user.Longitude,
            Roles = roles
        };

        var family = await _familyRepository.FindByUserIdAsync(userId);
        if (family != null)
        {
            var elders = await _elderRepository.GetByFamilyProfileIdAsync(family.Id);
            dto.FamilyDescription = family.FamilyDescription;
            dto.NumberOfElders = family.NumberOfElders;
            dto.Elders = elders.OrderBy(e => e.CreatedAt).Select(MapElder).ToList();
            var firstElder = dto.Elders.FirstOrDefault();
            dto.SpecialNeeds = firstElder?.SpecialNeeds;
            dto.Notes = firstElder?.Notes;
            dto.Characteristic = firstElder?.Characteristic;
            dto.ElderCareLevel = firstElder?.ElderCareLevel;
        }

        var caregiver = await _caregiverProfileRepository.FindByUserIdAsync(userId);
        if (caregiver != null)
        {
            var skills = await _caregiverSkillRepository.GetByCaregiverProfileIdAsync(caregiver.Id);
            var availability = await _caregiverAvailabilityRepository.GetByCaregiverProfileIdAsync(caregiver.Id);
            var certificates = await _caregiverCertificateRepository.GetByCaregiverProfileIdAsync(caregiver.Id);
            dto.CaregiverProfileId = caregiver.Id;
            dto.Bio = caregiver.Bio;
            dto.YearsOfExperience = caregiver.YearsOfExperience;
            dto.EducationLevel = caregiver.EducationLevel;
            dto.ExpectedSalaryMin = caregiver.ExpectedRateMin;
            dto.ExpectedSalaryMax = caregiver.ExpectedRateMax;
            dto.MaxTravelDistance = caregiver.MaxTravelDistance;
            dto.RateType = caregiver.RateType;
            dto.VerificationStatusCode = caregiver.VerificationStatus;
            dto.VerificationStatus = Enum.IsDefined(typeof(VerificationStatus), caregiver.VerificationStatus)
                ? ((VerificationStatus)caregiver.VerificationStatus).ToString()
                : VerificationStatus.NotSubmitted.ToString();
            dto.HasHealthCertificate = await _verificationRepository.HasApprovedHealthCertificateAsync(
                caregiver.Id, DateTime.UtcNow.Date);
            dto.AverageRating = caregiver.AverageRating;
            dto.TotalReviews = caregiver.TotalReviews;
            dto.Skills = skills.Select(s => new CaregiverSkillItemDto
            {
                SkillId = s.SkillId,
                SkillName = s.Skill.Name,
                ProficiencyLevel = s.ProficiencyLevel
            }).ToList();
            dto.Availabilities = availability.Select(a => new CaregiverAvailabilityItemDto
            {
                DayOfWeek = a.DayOfWeek,
                TimeSlot = a.TimeSlot,
                IsAvailable = a.IsAvailable
            }).ToList();
            dto.Certificates = certificates.Select(c => new CaregiverCertificateItemDto
            {
                Id = c.Id,
                Name = c.Name,
                IssuingOrganization = c.IssuingOrganization,
                CertificateUrl = c.CertificateUrl,
                VerificationStatus = c.VerificationStatus
            }).ToList();
        }

        return dto;
    }

    private async Task UpdateCaregiverFieldsAsync(User user, Guid userId, UpdatePersonalInfoRequest request)
    {
        var rateError = RateValidationRules.GetFirstError(request.ExpectedSalaryMin, request.ExpectedSalaryMax, "Lương từ", "Đến");
        if (rateError != null) throw new InvalidOperationException(rateError);
        if (request.EducationLevel.HasValue && request.EducationLevel is not (>= 0 and <= 4))
            throw new InvalidOperationException("Trình độ học vấn không hợp lệ.");
        if (request.YearsOfExperience.HasValue && user.DateOfBirth.HasValue &&
            request.YearsOfExperience.Value > Math.Max(0, CalculateAge(user.DateOfBirth)!.Value - 18))
            throw new InvalidOperationException("Số năm kinh nghiệm không hợp lý với ngày sinh đã chọn.");
        if (request.YearsOfExperience is < 0 or > 80 || request.MaxTravelDistance is < 0 or > 1000)
            throw new InvalidOperationException("Kinh nghiệm hoặc khoảng cách di chuyển không hợp lệ.");
        if (request.ExpectedSalaryMin.HasValue && request.ExpectedSalaryMax.HasValue &&
            request.ExpectedSalaryMin > request.ExpectedSalaryMax)
            throw new InvalidOperationException("Mức lương tối thiểu không được lớn hơn mức lương tối đa.");

        var profile = await _caregiverProfileRepository.FindByUserIdAsync(userId);
        if (profile == null)
        {
            profile = new CaregiverProfile
            {
                Id = Guid.NewGuid(),
                UserId = userId,
                RateType = 0,
                VerificationStatus = (int)VerificationStatus.NotSubmitted,
                CreatedAt = DateTime.UtcNow,
                CreatedBy = userId,
                IsDeleted = false
            };
            _caregiverProfileRepository.Add(profile);
        }

        profile.Bio = NormalizeOptional(request.Bio, 2000, "Giới thiệu bản thân");
        profile.YearsOfExperience = request.YearsOfExperience;
        profile.EducationLevel = request.EducationLevel;
        profile.ExpectedRateMin = request.ExpectedSalaryMin;
        profile.ExpectedRateMax = request.ExpectedSalaryMax;
        profile.MaxTravelDistance = request.MaxTravelDistance;
        profile.Embedding = null;
        profile.EmbeddingUpdatedAt = null;
        profile.UpdatedAt = DateTime.UtcNow;
        profile.UpdatedBy = userId;
    }

    private async Task<FamilyProfile> GetFamilyProfileForOwnerAsync(Guid userId)
    {
        await EnsureRoleAsync(userId, "Family");
        return await _familyRepository.FindByUserIdAsync(userId)
            ?? throw new InvalidOperationException("Vui lòng hoàn tất Family Profile trước khi quản lý hồ sơ người cao tuổi.");
    }

    private async Task EnsureRoleAsync(Guid userId, string role)
    {
        var roles = await _userRepository.GetRolesAsync(userId);
        if (!HasRole(roles, role))
            throw new UnauthorizedAccessException("Bạn không có quyền thực hiện chức năng này.");
    }

    private async Task<User> GetUserAsync(Guid userId) =>
        await _userRepository.FindByIdAsync(userId)
        ?? throw new InvalidOperationException("Không tìm thấy người dùng.");

    private static bool HasRole(IEnumerable<string> roles, string role) =>
        roles.Any(item => item.Equals(role, StringComparison.OrdinalIgnoreCase));

    private static ElderProfileDto MapElder(ElderProfile elder) => new()
    {
        Id = elder.Id,
        FamilyProfileId = elder.FamilyProfileId,
        SpecialNeeds = elder.SpecialNeeds,
        Notes = elder.Notes,
        Characteristic = elder.Characteristic,
        ElderCareLevel = elder.ElderCareLevel,
        CreatedAt = elder.CreatedAt
    };

    private static byte ValidateCareLevel(ElderCareLevel? careLevel)
    {
        if (!careLevel.HasValue || !Enum.IsDefined(careLevel.Value))
            throw new InvalidOperationException("Mức độ chăm sóc không hợp lệ.");
        return (byte)careLevel.Value;
    }

    private static string? NormalizeOptional(string? value, int maxLength, string fieldName)
    {
        if (string.IsNullOrWhiteSpace(value))
            return null;
        var normalized = value.Trim();
        if (normalized.Length > maxLength)
            throw new InvalidOperationException($"{fieldName} không được vượt quá {maxLength} ký tự.");
        return normalized;
    }

    private static string? NormalizePhone(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
            return null;
        var phone = value.Trim();
        if (!System.Text.RegularExpressions.Regex.IsMatch(phone, @"^0[35789][0-9]{8}$"))
            throw new InvalidOperationException("Nhập 10 chữ số, bắt đầu bằng 03, 05, 07, 08 hoặc 09.");
        return phone;
    }

    private async Task DeletePreviousAvatarBestEffortAsync(string? avatarReference)
    {
        try
        {
            await _blobStorageService.DeleteAvatarIfManagedAsync(avatarReference);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Unable to delete the previous managed avatar.");
        }
    }

    private static bool IsAzureBlobUrl(string? value) =>
        value?.Contains(".blob.core.windows.net", StringComparison.OrdinalIgnoreCase) == true;

    private static int? CalculateAge(DateOnly? dateOfBirth)
    {
        if (!dateOfBirth.HasValue)
            return null;
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var age = today.Year - dateOfBirth.Value.Year;
        if (dateOfBirth.Value > today.AddYears(-age))
            age--;
        return age < 0 ? null : age;
    }

    private static string? MaskPhone(string? phoneNumber)
    {
        if (string.IsNullOrWhiteSpace(phoneNumber))
            return phoneNumber;
        var visible = Math.Min(4, phoneNumber.Length);
        return new string('*', Math.Max(0, phoneNumber.Length - visible)) + phoneNumber[^visible..];
    }
}
