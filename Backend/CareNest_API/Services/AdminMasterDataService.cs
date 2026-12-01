using CareNest_API.DTOs.Admin;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class AdminMasterDataService(
    IAdminMasterDataRepository repository,
    IAuditLogService auditLogService) : IAdminMasterDataService
{
    public async Task<MasterDataListResponse<SkillMasterDataResponse>> GetSkillsAsync(MasterDataListQuery query)
    {
        var (page, pageSize) = NormalizePage(query);
        var (items, total) = await repository.GetSkillsAsync(query.Search, query.IsActive, page, pageSize);
        var mapped = new List<SkillMasterDataResponse>(items.Count);
        foreach (var item in items)
            mapped.Add(await MapSkillAsync(item));
        return new MasterDataListResponse<SkillMasterDataResponse>
        {
            Total = total,
            Page = page,
            PageSize = pageSize,
            Items = mapped
        };
    }

    public async Task<SkillMasterDataResponse?> GetSkillByIdAsync(Guid skillId)
    {
        var skill = await repository.GetSkillByIdAsync(skillId);
        return skill == null ? null : await MapSkillAsync(skill);
    }

    public async Task<(bool Success, int StatusCode, string Message, SkillMasterDataResponse? Data)> CreateSkillAsync(
        Guid adminUserId,
        CreateSkillMasterDataRequest? request)
    {
        var validationMessage = ValidateSkillFields(request?.Name, request?.Category, request?.Description, request?.SortOrder ?? 0,
            out var name, out var category, out var description);
        if (request == null || validationMessage != null)
            return (false, StatusCodes.Status400BadRequest, validationMessage ?? "Dữ liệu kỹ năng là bắt buộc.", null);
        if (await repository.IsSkillNameInUseAsync(name!))
            return (false, StatusCodes.Status409Conflict, "Tên kỹ năng đã tồn tại.", null);

        var nowUtc = DateTime.UtcNow;
        var skill = new Skill
        {
            Id = Guid.NewGuid(),
            Name = name!,
            Category = category!,
            Description = description,
            SortOrder = request.SortOrder,
            IsActive = true,
            CreatedAt = nowUtc,
            CreatedBy = adminUserId,
            IsDeleted = false
        };
        repository.AddSkill(skill);
        auditLogService.Record(adminUserId, ManagerAuditActions.SkillCreated, "Skill", skill.Id,
            newValue: SkillSnapshot(skill));
        await repository.SaveChangesAsync();

        return (true, StatusCodes.Status201Created, "Đã tạo kỹ năng.", await MapSkillAsync(skill));
    }

    public async Task<(bool Success, int StatusCode, string Message, SkillMasterDataResponse? Data)> UpdateSkillAsync(
        Guid adminUserId,
        Guid skillId,
        UpdateSkillMasterDataRequest? request)
    {
        var validationMessage = ValidateSkillFields(request?.Name, request?.Category, request?.Description, request?.SortOrder ?? 0,
            out var name, out var category, out var description);
        if (request == null || validationMessage != null)
            return (false, StatusCodes.Status400BadRequest, validationMessage ?? "Dữ liệu kỹ năng là bắt buộc.", null);

        var skill = await repository.GetSkillByIdAsync(skillId);
        if (skill == null)
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy kỹ năng.", null);
        if (await repository.IsSkillNameInUseAsync(name!, skillId))
            return (false, StatusCodes.Status409Conflict, "Tên kỹ năng đã tồn tại.", null);

        var oldValue = SkillSnapshot(skill);
        skill.Name = name!;
        skill.Category = category!;
        skill.Description = description;
        skill.SortOrder = request.SortOrder;
        skill.UpdatedAt = DateTime.UtcNow;
        skill.UpdatedBy = adminUserId;
        auditLogService.Record(adminUserId, ManagerAuditActions.SkillUpdated, "Skill", skill.Id,
            oldValue, SkillSnapshot(skill));
        await repository.SaveChangesAsync();

        return (true, StatusCodes.Status200OK, "Đã cập nhật kỹ năng.", await MapSkillAsync(skill));
    }

    public async Task<(bool Success, int StatusCode, string Message, SkillMasterDataResponse? Data)> UpdateSkillStatusAsync(
        Guid adminUserId,
        Guid skillId,
        UpdateMasterDataStatusRequest? request)
    {
        var statusValidation = ValidateStatusRequest(request);
        if (statusValidation != null)
            return (false, StatusCodes.Status400BadRequest, statusValidation, null);

        var skill = await repository.GetSkillByIdAsync(skillId);
        if (skill == null)
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy kỹ năng.", null);
        if (skill.IsActive == request!.IsActive)
            return (false, StatusCodes.Status400BadRequest, "Kỹ năng đang ở trạng thái được yêu cầu.", null);

        var oldValue = SkillSnapshot(skill);
        skill.IsActive = request.IsActive;
        skill.UpdatedAt = DateTime.UtcNow;
        skill.UpdatedBy = adminUserId;
        auditLogService.Record(adminUserId, ManagerAuditActions.SkillStatusChanged, "Skill", skill.Id,
            oldValue, new { isActive = skill.IsActive, reason = request.Reason.Trim() });
        await repository.SaveChangesAsync();

        var message = skill.IsActive ? "Đã kích hoạt kỹ năng." : "Đã vô hiệu hóa kỹ năng cho dữ liệu mới.";
        return (true, StatusCodes.Status200OK, message, await MapSkillAsync(skill));
    }

    public async Task<MasterDataListResponse<ContractTemplateMasterDataResponse>> GetContractTemplatesAsync(MasterDataListQuery query)
    {
        var (page, pageSize) = NormalizePage(query);
        var (items, total) = await repository.GetContractTemplatesAsync(query.Search, query.IsActive, page, pageSize);
        var mapped = new List<ContractTemplateMasterDataResponse>(items.Count);
        foreach (var item in items)
            mapped.Add(await MapContractTemplateAsync(item));
        return new MasterDataListResponse<ContractTemplateMasterDataResponse>
        {
            Total = total,
            Page = page,
            PageSize = pageSize,
            Items = mapped
        };
    }

    public async Task<ContractTemplateMasterDataResponse?> GetContractTemplateByIdAsync(Guid templateId)
    {
        var template = await repository.GetContractTemplateByIdAsync(templateId);
        return template == null ? null : await MapContractTemplateAsync(template);
    }

    public async Task<(bool Success, int StatusCode, string Message, ContractTemplateMasterDataResponse? Data)> CreateContractTemplateAsync(
        Guid adminUserId,
        CreateContractTemplateMasterDataRequest? request)
    {
        var validationMessage = ValidateContractTemplateFields(request?.Name, request?.Version, request?.Content,
            out var name, out var version, out var content);
        if (request == null || validationMessage != null)
            return (false, StatusCodes.Status400BadRequest, validationMessage ?? "Dữ liệu mẫu hợp đồng là bắt buộc.", null);
        if (await repository.IsContractTemplateNameVersionInUseAsync(name!, version!))
            return (false, StatusCodes.Status409Conflict, "Tên và phiên bản mẫu hợp đồng đã tồn tại.", null);

        var nowUtc = DateTime.UtcNow;
        var template = new ContractTemplate
        {
            Id = Guid.NewGuid(),
            Name = name!,
            Version = version!,
            Content = content!,
            IsActive = true,
            CreatedAt = nowUtc,
            CreatedBy = adminUserId,
            IsDeleted = false
        };
        repository.AddContractTemplate(template);
        auditLogService.Record(adminUserId, ManagerAuditActions.ContractTemplateCreated, "ContractTemplate", template.Id,
            newValue: ContractTemplateSnapshot(template));
        await repository.ActivateContractTemplateAsync(template);

        return (true, StatusCodes.Status201Created, "Đã tạo mẫu hợp đồng.", await MapContractTemplateAsync(template));
    }

    public async Task<(bool Success, int StatusCode, string Message, ContractTemplateMasterDataResponse? Data)> UpdateContractTemplateAsync(
        Guid adminUserId,
        Guid templateId,
        UpdateContractTemplateMasterDataRequest? request)
    {
        var validationMessage = ValidateContractTemplateFields(request?.Name, request?.Version, request?.Content,
            out var name, out var version, out var content);
        if (request == null || validationMessage != null)
            return (false, StatusCodes.Status400BadRequest, validationMessage ?? "Dữ liệu mẫu hợp đồng là bắt buộc.", null);

        var template = await repository.GetContractTemplateByIdAsync(templateId);
        if (template == null)
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy mẫu hợp đồng.", null);
        if (await repository.IsContractTemplateNameVersionInUseAsync(name!, version!, templateId))
            return (false, StatusCodes.Status409Conflict, "Tên và phiên bản mẫu hợp đồng đã tồn tại.", null);

        var oldValue = ContractTemplateSnapshot(template);
        template.Name = name!;
        template.Version = version!;
        template.Content = content!;
        template.UpdatedAt = DateTime.UtcNow;
        template.UpdatedBy = adminUserId;
        auditLogService.Record(adminUserId, ManagerAuditActions.ContractTemplateUpdated, "ContractTemplate", template.Id,
            oldValue, ContractTemplateSnapshot(template));
        await repository.SaveChangesAsync();

        return (true, StatusCodes.Status200OK, "Đã cập nhật mẫu hợp đồng.", await MapContractTemplateAsync(template));
    }

    public async Task<(bool Success, int StatusCode, string Message, ContractTemplateMasterDataResponse? Data)> UpdateContractTemplateStatusAsync(
        Guid adminUserId,
        Guid templateId,
        UpdateMasterDataStatusRequest? request)
    {
        var statusValidation = ValidateStatusRequest(request);
        if (statusValidation != null)
            return (false, StatusCodes.Status400BadRequest, statusValidation, null);

        var template = await repository.GetContractTemplateByIdAsync(templateId);
        if (template == null)
            return (false, StatusCodes.Status404NotFound, "Không tìm thấy mẫu hợp đồng.", null);
        if (template.IsActive == request!.IsActive)
            return (false, StatusCodes.Status400BadRequest, "Mẫu hợp đồng đang ở trạng thái được yêu cầu.", null);
        if (request.IsActive && ContractTemplateContentValidator.Validate(template.Content) is { } contentError)
            return (false, StatusCodes.Status400BadRequest, contentError, null);

        if (!request.IsActive)
            return (false, StatusCodes.Status409Conflict,
                "Không thể vô hiệu hóa mẫu hợp đồng đang hoạt động. Hãy kích hoạt mẫu khác để thay thế.", null);

        var oldValue = ContractTemplateSnapshot(template);
        template.IsActive = request.IsActive;
        template.UpdatedAt = DateTime.UtcNow;
        template.UpdatedBy = adminUserId;
        auditLogService.Record(adminUserId, ManagerAuditActions.ContractTemplateStatusChanged, "ContractTemplate", template.Id,
            oldValue, new { isActive = template.IsActive, reason = request.Reason.Trim() });
        await repository.ActivateContractTemplateAsync(template);

        return (true, StatusCodes.Status200OK,
            "Đã kích hoạt mẫu hợp đồng và vô hiệu hóa mẫu hoạt động trước đó.",
            await MapContractTemplateAsync(template));
    }

    private async Task<SkillMasterDataResponse> MapSkillAsync(Skill skill)
    {
        var usage = await repository.GetSkillUsageAsync(skill.Id);
        return new SkillMasterDataResponse
        {
            Id = skill.Id,
            Name = skill.Name,
            Category = skill.Category,
            Description = skill.Description,
            SortOrder = skill.SortOrder,
            IsActive = skill.IsActive,
            CareRequirementCount = usage.CareRequirementCount,
            CaregiverSkillCount = usage.CaregiverSkillCount,
            CreatedAt = skill.CreatedAt,
            CreatedBy = skill.CreatedBy,
            UpdatedAt = skill.UpdatedAt,
            UpdatedBy = skill.UpdatedBy
        };
    }

    private async Task<ContractTemplateMasterDataResponse> MapContractTemplateAsync(ContractTemplate template)
    {
        var usage = await repository.GetContractTemplateUsageAsync(template.Id);
        return new ContractTemplateMasterDataResponse
        {
            Id = template.Id,
            Name = template.Name,
            Version = template.Version,
            Content = template.Content,
            IsActive = template.IsActive,
            BookingRecordCount = usage.BookingRecordCount,
            ContractCount = usage.ContractCount,
            CreatedAt = template.CreatedAt,
            CreatedBy = template.CreatedBy,
            UpdatedAt = template.UpdatedAt,
            UpdatedBy = template.UpdatedBy
        };
    }

    private static (int Page, int PageSize) NormalizePage(MasterDataListQuery? query)
    {
        query ??= new MasterDataListQuery();
        return (Math.Max(query.Page, 1), Math.Clamp(query.PageSize, 1, 100));
    }

    private static string? ValidateSkillFields(
        string? rawName,
        string? rawCategory,
        string? rawDescription,
        int sortOrder,
        out string? name,
        out string? category,
        out string? description)
    {
        name = string.IsNullOrWhiteSpace(rawName) ? null : rawName.Trim();
        category = string.IsNullOrWhiteSpace(rawCategory) ? null : rawCategory.Trim();
        description = string.IsNullOrWhiteSpace(rawDescription) ? null : rawDescription.Trim();
        if (name == null || name.Length > 100)
            return "Tên kỹ năng là bắt buộc và không được vượt quá 100 ký tự.";
        if (category == null || category.Length > 50)
            return "Nhóm kỹ năng là bắt buộc và không được vượt quá 50 ký tự.";
        if (description?.Length > 500)
            return "Mô tả kỹ năng không được vượt quá 500 ký tự.";
        return sortOrder < 0 ? "Thứ tự hiển thị không được nhỏ hơn 0." : null;
    }

    private static string? ValidateContractTemplateFields(
        string? rawName,
        string? rawVersion,
        string? rawContent,
        out string? name,
        out string? version,
        out string? content)
    {
        name = string.IsNullOrWhiteSpace(rawName) ? null : rawName.Trim();
        version = string.IsNullOrWhiteSpace(rawVersion) ? null : rawVersion.Trim();
        content = string.IsNullOrWhiteSpace(rawContent) ? null : rawContent.Trim();
        if (name == null || name.Length > 200)
            return "Tên mẫu hợp đồng là bắt buộc và không được vượt quá 200 ký tự.";
        if (version == null || version.Length > 50)
            return "Phiên bản là bắt buộc và không được vượt quá 50 ký tự.";
        if (content == null)
            return "Nội dung mẫu hợp đồng là bắt buộc.";
        if (content.Length > 100_000)
            return "Nội dung mẫu hợp đồng không được vượt quá 100.000 ký tự.";
        return ContractTemplateContentValidator.Validate(content);
    }

    private static string? ValidateStatusRequest(UpdateMasterDataStatusRequest? request)
    {
        if (request == null)
            return "Dữ liệu cập nhật trạng thái là bắt buộc.";
        return string.IsNullOrWhiteSpace(request.Reason) || request.Reason.Trim().Length > 500
            ? "Lý do là bắt buộc và không được vượt quá 500 ký tự."
            : null;
    }

    private static object SkillSnapshot(Skill skill) => new
    {
        skill.Name,
        skill.Category,
        skill.Description,
        skill.SortOrder,
        skill.IsActive
    };

    private static object ContractTemplateSnapshot(ContractTemplate template) => new
    {
        template.Name,
        template.Version,
        template.Content,
        template.IsActive
    };
}
