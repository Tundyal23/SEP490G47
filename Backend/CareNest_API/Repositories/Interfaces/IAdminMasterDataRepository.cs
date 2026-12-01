using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IAdminMasterDataRepository
{
    Task<(List<Skill> Items, int Total)> GetSkillsAsync(string? search, bool? isActive, int page, int pageSize);
    Task<Skill?> GetSkillByIdAsync(Guid skillId);
    Task<bool> IsSkillNameInUseAsync(string name, Guid? excludedSkillId = null);
    Task<(int CareRequirementCount, int CaregiverSkillCount)> GetSkillUsageAsync(Guid skillId);
    void AddSkill(Skill skill);

    Task<(List<ContractTemplate> Items, int Total)> GetContractTemplatesAsync(
        string? search,
        bool? isActive,
        int page,
        int pageSize);
    Task<ContractTemplate?> GetContractTemplateByIdAsync(Guid templateId);
    Task<bool> IsContractTemplateNameVersionInUseAsync(string name, string version, Guid? excludedTemplateId = null);
    Task<(int BookingRecordCount, int ContractCount)> GetContractTemplateUsageAsync(Guid templateId);
    void AddContractTemplate(ContractTemplate template);
    Task ActivateContractTemplateAsync(ContractTemplate template);

    Task SaveChangesAsync();
}
