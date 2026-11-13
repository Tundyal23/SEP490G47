using CareNest_API.Data;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class CareTaskRepository : ICareTaskRepository
{
    private readonly CareNestDbContext _db;

    public CareTaskRepository(CareNestDbContext db) => _db = db;

    public Task<List<Contract>> GetFamilyContractsAsync(Guid familyUserId) =>
        ContractWithParticipants()
            .Where(contract => contract.SignedByFamily && contract.SignedByCaregiver &&
                contract.BookingRecord.FamilyProfile.UserId == familyUserId)
            .OrderByDescending(contract => contract.SignedAt ?? contract.CreatedAt)
            .ToListAsync();

    public Task<Contract?> GetContractForFamilyAsync(Guid contractId, Guid familyUserId) =>
        ContractWithParticipants().FirstOrDefaultAsync(contract =>
            contract.Id == contractId && contract.SignedByFamily && contract.SignedByCaregiver &&
            contract.BookingRecord.FamilyProfile.UserId == familyUserId);

    public Task<ElderProfile?> GetElderForFamilyAsync(Guid elderProfileId, Guid familyUserId) =>
        _db.ElderProfiles
            .Include(elder => elder.FamilyProfile)
            .FirstOrDefaultAsync(elder => !elder.IsDeleted && elder.Id == elderProfileId && elder.FamilyProfile.UserId == familyUserId);

    public Task<CareTaskTemplate?> GetTemplateForFamilyAsync(Guid templateId, Guid familyUserId) =>
        _db.CareTaskTemplates
            .Include(template => template.Contract)
                .ThenInclude(contract => contract.BookingRecord)
                    .ThenInclude(booking => booking.FamilyProfile)
            .Include(template => template.CareTaskOccurrences.Where(occurrence => !occurrence.IsDeleted))
            .FirstOrDefaultAsync(template => !template.IsDeleted && template.Id == templateId &&
                template.Contract.BookingRecord.FamilyProfile.UserId == familyUserId);

    public Task<CareTaskOccurrence?> GetOccurrenceForParticipantAsync(Guid occurrenceId, Guid userId) =>
        OccurrenceWithDetails().FirstOrDefaultAsync(occurrence =>
            occurrence.Id == occurrenceId &&
            (occurrence.CareTaskTemplate.Contract.BookingRecord.FamilyProfile.UserId == userId ||
             occurrence.CareTaskTemplate.Contract.BookingRecord.CaregiverProfile.UserId == userId));

    public Task<List<CareTaskOccurrence>> GetFamilyOccurrencesAsync(Guid familyUserId, Guid contractId, DateTime fromUtc, DateTime toUtc) =>
        OccurrenceForList()
            .Where(occurrence => occurrence.CareTaskTemplate.ContractId == contractId &&
                occurrence.CareTaskTemplate.Contract.BookingRecord.FamilyProfile.UserId == familyUserId &&
                occurrence.ScheduledStartAtUtc >= fromUtc && occurrence.ScheduledStartAtUtc < toUtc)
            .OrderBy(occurrence => occurrence.ScheduledStartAtUtc)
            .ToListAsync();

    public Task<List<CareTaskOccurrence>> GetCaregiverOccurrencesAsync(Guid caregiverUserId, DateTime fromUtc, DateTime toUtc) =>
        OccurrenceForList()
            .Where(occurrence => occurrence.CareTaskTemplate.Contract.BookingRecord.CaregiverProfile.UserId == caregiverUserId &&
                occurrence.ScheduledStartAtUtc >= fromUtc && occurrence.ScheduledStartAtUtc < toUtc)
            .OrderBy(occurrence => occurrence.ScheduledStartAtUtc)
            .ToListAsync();

    public Task<List<CareTaskOccurrence>> GetOccurrencesNeedingReminderAsync(DateTime nowUtc) =>
        OccurrenceForReminder()
            .Where(occurrence => occurrence.Status == (byte)CareTaskOccurrenceStatus.Pending &&
                occurrence.ReminderSentAt == null &&
                occurrence.ScheduledStartAtUtc <= nowUtc.AddMinutes(occurrence.CareTaskTemplate.ReminderOffsetMinutes) &&
                occurrence.ScheduledEndAtUtc > nowUtc)
            .ToListAsync();

    public Task<List<CareTaskOccurrence>> GetOccurrencesNeedingStatusUpdateAsync(DateTime nowUtc) =>
        OccurrenceForStatusUpdate()
            .Where(occurrence =>
                (occurrence.Status == (byte)CareTaskOccurrenceStatus.Pending || occurrence.Status == (byte)CareTaskOccurrenceStatus.Overdue) &&
                (occurrence.ScheduledStartAtUtc <= nowUtc || occurrence.ScheduledEndAtUtc <= nowUtc))
            .ToListAsync();

    public void AddTemplate(CareTaskTemplate template) => _db.CareTaskTemplates.Add(template);
    public void AddOccurrences(IEnumerable<CareTaskOccurrence> occurrences) => _db.CareTaskOccurrences.AddRange(occurrences);
    public void AddEvidence(CareTaskEvidence evidence) => _db.CareTaskEvidences.Add(evidence);
    public void AddHistory(CareTaskStatusHistory history) => _db.CareTaskStatusHistories.Add(history);
    public Task SaveChangesAsync() => _db.SaveChangesAsync();

    private IQueryable<Contract> ContractWithParticipants() => _db.Contracts
        .Where(contract => !contract.IsDeleted && !contract.BookingRecord.IsDeleted)
        .Include(contract => contract.ContractScheduleSlots.Where(slot => !slot.IsDeleted))
        .Include(contract => contract.BookingRecord)
            .ThenInclude(booking => booking.FamilyProfile)
        .Include(contract => contract.BookingRecord)
            .ThenInclude(booking => booking.CaregiverProfile);

    private IQueryable<CareTaskOccurrence> OccurrenceForList() => _db.CareTaskOccurrences
        .AsNoTracking()
        .Where(occurrence => !occurrence.IsDeleted && !occurrence.CareTaskTemplate.IsDeleted)
        .Include(occurrence => occurrence.CareTaskTemplate)
        .Include(occurrence => occurrence.CareTaskEvidences.Where(evidence => !evidence.IsDeleted));

    private IQueryable<CareTaskOccurrence> OccurrenceForReminder() => _db.CareTaskOccurrences
        .Where(occurrence => !occurrence.IsDeleted && !occurrence.CareTaskTemplate.IsDeleted)
        .Include(occurrence => occurrence.CareTaskTemplate)
            .ThenInclude(template => template.Contract)
                .ThenInclude(contract => contract.ContractScheduleSlots.Where(slot => !slot.IsDeleted))
        .Include(occurrence => occurrence.CareTaskTemplate)
            .ThenInclude(template => template.Contract)
                .ThenInclude(contract => contract.BookingRecord)
                    .ThenInclude(booking => booking.CaregiverProfile);

    private IQueryable<CareTaskOccurrence> OccurrenceForStatusUpdate() => _db.CareTaskOccurrences
        .Where(occurrence => !occurrence.IsDeleted && !occurrence.CareTaskTemplate.IsDeleted)
        .Include(occurrence => occurrence.CareTaskTemplate)
            .ThenInclude(template => template.Contract)
                .ThenInclude(contract => contract.BookingRecord)
                    .ThenInclude(booking => booking.FamilyProfile);

    private IQueryable<CareTaskOccurrence> OccurrenceWithDetails() => _db.CareTaskOccurrences
        .Where(occurrence => !occurrence.IsDeleted && !occurrence.CareTaskTemplate.IsDeleted)
        .Include(occurrence => occurrence.CareTaskTemplate)
            .ThenInclude(template => template.Contract)
                .ThenInclude(contract => contract.ContractScheduleSlots.Where(slot => !slot.IsDeleted))
        .Include(occurrence => occurrence.CareTaskTemplate)
            .ThenInclude(template => template.Contract)
                .ThenInclude(contract => contract.BookingRecord)
                    .ThenInclude(booking => booking.FamilyProfile)
        .Include(occurrence => occurrence.CareTaskTemplate)
            .ThenInclude(template => template.Contract)
                .ThenInclude(contract => contract.BookingRecord)
                    .ThenInclude(booking => booking.CaregiverProfile)
        .Include(occurrence => occurrence.CareTaskEvidences.Where(evidence => !evidence.IsDeleted))
        .Include(occurrence => occurrence.CareTaskStatusHistories)
        .Include(occurrence => occurrence.CompletedByUser)
        .AsSplitQuery();
}
