using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;
using System.Data;

namespace CareNest_API.Repositories;

public sealed class AdminMasterDataRepository(CareNestDbContext db) : IAdminMasterDataRepository
{
    public async Task<(List<Skill> Items, int Total)> GetSkillsAsync(
        string? search,
        bool? isActive,
        int page,
        int pageSize)
    {
        var query = db.Skills.AsNoTracking().Where(skill => !skill.IsDeleted);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var normalized = search.Trim().ToLower();
            query = query.Where(skill => skill.Name.ToLower().Contains(normalized) ||
                                        skill.Category.ToLower().Contains(normalized));
        }
        if (isActive.HasValue)
            query = query.Where(skill => skill.IsActive == isActive.Value);

        var total = await query.CountAsync();
        var items = await query
            .OrderBy(skill => skill.SortOrder)
            .ThenBy(skill => skill.Name)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();
        return (items, total);
    }

    public Task<Skill?> GetSkillByIdAsync(Guid skillId) =>
        db.Skills.FirstOrDefaultAsync(skill => skill.Id == skillId && !skill.IsDeleted);

    public Task<bool> IsSkillNameInUseAsync(string name, Guid? excludedSkillId = null)
    {
        var normalized = name.Trim().ToLower();
        return db.Skills.AnyAsync(skill => !skill.IsDeleted &&
            skill.Name.ToLower() == normalized &&
            (!excludedSkillId.HasValue || skill.Id != excludedSkillId.Value));
    }

    public async Task<(int CareRequirementCount, int CaregiverSkillCount)> GetSkillUsageAsync(Guid skillId) =>
        (await db.CareRequirements.CountAsync(requirement => requirement.SkillId == skillId && !requirement.IsDeleted),
         await db.CaregiverSkills.CountAsync(skill => skill.SkillId == skillId && !skill.IsDeleted));

    public void AddSkill(Skill skill) => db.Skills.Add(skill);

    public async Task<(List<ContractTemplate> Items, int Total)> GetContractTemplatesAsync(
        string? search,
        bool? isActive,
        int page,
        int pageSize)
    {
        var query = db.ContractTemplates.AsNoTracking().Where(template => !template.IsDeleted);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var normalized = search.Trim().ToLower();
            query = query.Where(template => template.Name.ToLower().Contains(normalized) ||
                                            template.Version.ToLower().Contains(normalized));
        }
        if (isActive.HasValue)
            query = query.Where(template => template.IsActive == isActive.Value);

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(template => template.IsActive)
            .ThenBy(template => template.Name)
            .ThenByDescending(template => template.Version)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();
        return (items, total);
    }

    public Task<ContractTemplate?> GetContractTemplateByIdAsync(Guid templateId) =>
        db.ContractTemplates.FirstOrDefaultAsync(template => template.Id == templateId && !template.IsDeleted);

    public Task<bool> IsContractTemplateNameVersionInUseAsync(
        string name,
        string version,
        Guid? excludedTemplateId = null)
    {
        var normalizedName = name.Trim().ToLower();
        var normalizedVersion = version.Trim().ToLower();
        return db.ContractTemplates.AnyAsync(template => !template.IsDeleted &&
            template.Name.ToLower() == normalizedName &&
            template.Version.ToLower() == normalizedVersion &&
            (!excludedTemplateId.HasValue || template.Id != excludedTemplateId.Value));
    }

    public async Task<(int BookingRecordCount, int ContractCount)> GetContractTemplateUsageAsync(Guid templateId) =>
        (await db.BookingRecords.CountAsync(record => record.ContractTemplateId == templateId && !record.IsDeleted),
         await db.Contracts.CountAsync(contract => contract.ContractTemplateId == templateId && !contract.IsDeleted));

    public void AddContractTemplate(ContractTemplate template) => db.ContractTemplates.Add(template);

    public async Task ActivateContractTemplateAsync(ContractTemplate template)
    {
        await using var transaction = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable);
        // Serialize switches across app instances, including when there is no active row yet.
        await db.Database.ExecuteSqlRawAsync("""
            DECLARE @result int;
            EXEC @result = sp_getapplock
                @Resource = 'CareNest.ActiveContractTemplate',
                @LockMode = 'Exclusive',
                @LockOwner = 'Transaction';
            IF @result < 0 THROW 50001, 'Cannot lock active contract template.', 1;
            """);

        await db.ContractTemplates
            .Where(current => current.IsActive && !current.IsDeleted && current.Id != template.Id)
            .ExecuteUpdateAsync(setters => setters.SetProperty(current => current.IsActive, false));

        template.IsActive = true;
        await db.SaveChangesAsync();
        await transaction.CommitAsync();
    }

    public Task SaveChangesAsync() => db.SaveChangesAsync();
}
