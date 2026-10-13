using CareNest_API.DTOs.Admin;

namespace CareNest_API.Services.Interfaces;

public interface IAdminMasterDataService
{
    Task<MasterDataListResponse<SkillMasterDataResponse>> GetSkillsAsync(MasterDataListQuery query);
    Task<SkillMasterDataResponse?> GetSkillByIdAsync(Guid skillId);
    Task<(bool Success, int StatusCode, string Message, SkillMasterDataResponse? Data)> CreateSkillAsync(
        Guid adminUserId,
        CreateSkillMasterDataRequest? request);
    Task<(bool Success, int StatusCode, string Message, SkillMasterDataResponse? Data)> UpdateSkillAsync(
        Guid adminUserId,
        Guid skillId,
        UpdateSkillMasterDataRequest? request);
    Task<(bool Success, int StatusCode, string Message, SkillMasterDataResponse? Data)> UpdateSkillStatusAsync(
        Guid adminUserId,
        Guid skillId,
        UpdateMasterDataStatusRequest? request);

    Task<MasterDataListResponse<ContractTemplateMasterDataResponse>> GetContractTemplatesAsync(MasterDataListQuery query);
    Task<ContractTemplateMasterDataResponse?> GetContractTemplateByIdAsync(Guid templateId);
    Task<(bool Success, int StatusCode, string Message, ContractTemplateMasterDataResponse? Data)> CreateContractTemplateAsync(
        Guid adminUserId,
        CreateContractTemplateMasterDataRequest? request);
    Task<(bool Success, int StatusCode, string Message, ContractTemplateMasterDataResponse? Data)> UpdateContractTemplateAsync(
        Guid adminUserId,
        Guid templateId,
        UpdateContractTemplateMasterDataRequest? request);
    Task<(bool Success, int StatusCode, string Message, ContractTemplateMasterDataResponse? Data)> UpdateContractTemplateStatusAsync(
        Guid adminUserId,
        Guid templateId,
        UpdateMasterDataStatusRequest? request);
}
