using System.Net.Mail;
using CareNest_API.DTOs.Admin;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class AdminSystemConfigurationService(
    ISystemSettingRepository repository,
    ISystemConfigurationProvider configurationProvider,
    IAuditLogService auditLogService,
    IConfiguration configuration) : IAdminSystemConfigurationService
{
    public async Task<IReadOnlyList<SystemConfigurationResponse>> GetAllAsync()
    {
        var settings = await repository.GetAllAsync();
        var settingByKey = settings.ToDictionary(setting => setting.Key, StringComparer.OrdinalIgnoreCase);
        return SystemConfigurationRegistry.Definitions
            .OrderBy(definition => definition.SortOrder)
            .Select(definition => Map(definition, settingByKey.GetValueOrDefault(definition.Key)))
            .ToList();
    }

    public async Task<SystemConfigurationResponse?> GetByKeyAsync(string key)
    {
        if (!SystemConfigurationRegistry.TryGet(key, out var definition))
            return null;

        var setting = await repository.GetByKeyAsync(definition!.Key);
        return Map(definition, setting);
    }

    public async Task<(bool Success, int StatusCode, string Message, SystemConfigurationResponse? Data)> UpdateAsync(
        Guid adminUserId,
        string key,
        UpdateSystemConfigurationRequest? request)
    {
        if (!SystemConfigurationRegistry.TryGet(key, out var definition))
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy cấu hình hệ thống được phép quản lý.", null);
        if (request == null)
            return (false, StatusCodes.Status400BadRequest, "Dữ liệu cập nhật cấu hình là bắt buộc.", null);
        if (string.IsNullOrWhiteSpace(request.Reason) || request.Reason.Trim().Length > 500)
            return (false, StatusCodes.Status400BadRequest, "Lý do là bắt buộc và không được vượt quá 500 ký tự.", null);

        var validationMessage = ValidateValue(definition!, request.Value, out var normalizedValue);
        if (validationMessage != null)
            return (false, StatusCodes.Status400BadRequest, validationMessage, null);

        var setting = await repository.GetByKeyAsync(definition!.Key);
        if (setting != null && string.Equals(setting.Value, normalizedValue, StringComparison.Ordinal))
            return (false, StatusCodes.Status400BadRequest, "Cấu hình đang có giá trị được yêu cầu.", null);

        var nowUtc = DateTime.UtcNow;
        var oldValue = setting == null ? definition.DefaultValue : setting.Value;
        if (setting == null)
        {
            setting = new SystemSetting
            {
                Id = Guid.NewGuid(),
                Key = definition.Key,
                Value = normalizedValue!,
                DataType = definition.DataType,
                Description = definition.Description,
                CreatedAt = nowUtc,
                CreatedBy = adminUserId,
                IsDeleted = false
            };
            repository.Add(setting);
        }
        else
        {
            setting.Value = normalizedValue!;
            setting.DataType = definition.DataType;
            setting.Description = definition.Description;
            setting.UpdatedAt = nowUtc;
            setting.UpdatedBy = adminUserId;
        }

        auditLogService.Record(
            adminUserId,
            AdminSystemConfigurationAuditActions.Updated,
            "SystemSetting",
            setting.Id,
            new { key = definition.Key, value = oldValue },
            new { key = definition.Key, value = normalizedValue, reason = request.Reason.Trim() });
        await repository.SaveChangesAsync();
        configurationProvider.Set(definition.Key, normalizedValue!);

        return (true, StatusCodes.Status200OK, "Đã cập nhật cấu hình hệ thống.", Map(definition, setting));
    }

    public SystemConfigurationSecurityStatusResponse GetSecurityStatus() => new()
    {
        JwtSigningKeyConfigured = IsConfigured("Jwt:Key"),
        SmtpHostConfigured = IsConfigured("EmailSettings:SmtpHost"),
        SmtpCredentialConfigured = IsConfigured("EmailSettings:SmtpUser") && IsConfigured("EmailSettings:SmtpPassword"),
        AzureBlobConfigured = IsConfigured("AzureBlob:ConnectionString"),
        DatabaseConnectionConfigured = IsConfigured("ConnectionStrings:DefaultConnection"),
        GoogleClientIdConfigured = IsConfigured("Google:ClientId", "your-google-client-id"),
        PayOsCredentialConfigured = IsConfigured("PayOs:ClientId") && IsConfigured("PayOs:ApiKey") && IsConfigured("PayOs:ChecksumKey"),
        CassoCredentialConfigured = IsConfigured("Casso:ApiKey") && IsConfigured("Casso:BankAccountId")
    };

    private bool IsConfigured(string key, params string[] invalidValues)
    {
        var value = configuration[key];
        return !string.IsNullOrWhiteSpace(value) && !invalidValues.Contains(value, StringComparer.OrdinalIgnoreCase);
    }

    private static SystemConfigurationResponse Map(SystemConfigurationDefinition definition, SystemSetting? setting) => new()
    {
        Key = definition.Key,
        Group = definition.Group,
        Value = setting?.Value ?? definition.DefaultValue,
        DataType = definition.DataType,
        Description = definition.Description,
        SortOrder = definition.SortOrder,
        Minimum = definition.Minimum,
        Maximum = definition.Maximum,
        UpdatedAt = setting?.UpdatedAt,
        UpdatedBy = setting?.UpdatedBy
    };

    private static string? ValidateValue(SystemConfigurationDefinition definition, string? rawValue, out string? normalizedValue)
    {
        normalizedValue = null;
        var value = rawValue?.Trim();
        if (string.IsNullOrWhiteSpace(value))
            return "Giá trị cấu hình là bắt buộc.";

        if (definition.DataType == "Integer")
        {
            if (!int.TryParse(value, out var parsed))
                return "Giá trị cấu hình phải là số nguyên.";
            if (definition.Minimum.HasValue && parsed < definition.Minimum.Value ||
                definition.Maximum.HasValue && parsed > definition.Maximum.Value)
            {
                return $"Giá trị phải nằm trong khoảng {definition.Minimum} đến {definition.Maximum}.";
            }

            normalizedValue = parsed.ToString();
            return null;
        }

        if (definition.DataType == "Boolean")
        {
            if (!bool.TryParse(value, out var parsed))
                return "Giá trị cấu hình phải là true hoặc false.";
            normalizedValue = parsed ? "true" : "false";
            return null;
        }

        if (definition.DataType == "Email")
        {
            try
            {
                var email = new MailAddress(value);
                if (!string.Equals(email.Address, value, StringComparison.OrdinalIgnoreCase))
                    return "Địa chỉ email không hợp lệ.";
            }
            catch
            {
                return "Địa chỉ email không hợp lệ.";
            }
        }

        if (value.Length > 256)
            return "Giá trị cấu hình không được vượt quá 256 ký tự.";

        normalizedValue = value;
        return null;
    }
}
