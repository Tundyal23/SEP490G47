using CareNest_API.Data;
using CareNest_API.DTOs.Contract;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class ManagerContractRepository : IManagerContractRepository
{
    private readonly CareNestDbContext _db;

    public ManagerContractRepository(CareNestDbContext db) => _db = db;

    public async Task<(List<Contract> Items, int Total)> GetContractsAsync(
        ManagerContractListQuery query,
        DateOnly currentDate)
    {
        var contracts = BuildContractQuery();

        if (query.FamilyUserId.HasValue)
            contracts = contracts.Where(contract => contract.BookingRecord.FamilyProfile.UserId == query.FamilyUserId.Value);
        if (query.CaregiverUserId.HasValue)
            contracts = contracts.Where(contract => contract.BookingRecord.CaregiverProfile.UserId == query.CaregiverUserId.Value);
        if (query.CareRequestId.HasValue)
            contracts = contracts.Where(contract => contract.BookingRecord.CareApplication.CareRequestId == query.CareRequestId.Value);
        if (query.BookingId.HasValue)
            contracts = contracts.Where(contract => contract.BookingRecordId == query.BookingId.Value);
        if (query.StartFrom.HasValue)
            contracts = contracts.Where(contract => contract.BookingRecord.StartDate >= query.StartFrom.Value);
        if (query.StartTo.HasValue)
            contracts = contracts.Where(contract => contract.BookingRecord.StartDate <= query.StartTo.Value);

        contracts = query.SignatureState switch
        {
            "pending_signature" => contracts.Where(contract => contract.Status == (int)ContractStatus.PendingSignatures),
            "fully_signed" => contracts.Where(contract => contract.Status == (int)ContractStatus.FullySigned),
            _ => contracts
        };

        contracts = query.Lifecycle switch
        {
            "upcoming" => contracts.Where(contract =>
                contract.Status == (int)ContractStatus.FullySigned &&
                contract.BookingRecord.StartDate > currentDate),
            "active" => contracts.Where(contract =>
                contract.Status == (int)ContractStatus.FullySigned &&
                contract.BookingRecord.StartDate <= currentDate &&
                (!contract.BookingRecord.EndDate.HasValue || contract.BookingRecord.EndDate.Value >= currentDate)),
            "completed" => contracts.Where(contract =>
                contract.Status == (int)ContractStatus.FullySigned &&
                contract.BookingRecord.EndDate.HasValue && contract.BookingRecord.EndDate.Value < currentDate),
            _ => contracts
        };

        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var search = query.Search.Trim();
            contracts = contracts.Where(contract =>
                contract.BookingRecord.CareApplication.CareRequest.Title.Contains(search) ||
                contract.BookingRecord.FamilyProfile.User.Email.Contains(search) ||
                contract.BookingRecord.CaregiverProfile.User.Email.Contains(search) ||
                (contract.BookingRecord.FamilyProfile.User.FirstName + " " + contract.BookingRecord.FamilyProfile.User.LastName).Contains(search) ||
                (contract.BookingRecord.CaregiverProfile.User.FirstName + " " + contract.BookingRecord.CaregiverProfile.User.LastName).Contains(search));
        }

        var total = await contracts.CountAsync();
        var items = await IncludeContractGraph(contracts)
            .OrderByDescending(contract => contract.CreatedAt)
            .ThenBy(contract => contract.Id)
            .Skip((query.Page - 1) * query.PageSize)
            .Take(query.PageSize)
            .AsSplitQuery()
            .ToListAsync();

        return (items, total);
    }

    public Task<Contract?> GetContractByIdAsync(Guid contractId) =>
        IncludeContractGraph(BuildContractQuery().Where(contract => contract.Id == contractId))
            .Include(contract => contract.ContractScheduleSlots.Where(slot => !slot.IsDeleted))
            .AsSplitQuery()
            .FirstOrDefaultAsync();

    public async Task<ManagerContractOverviewResponse> GetOverviewAsync(DateOnly currentDate)
    {
        var contracts = BuildContractQuery();

        return new ManagerContractOverviewResponse
        {
            TotalContracts = await contracts.CountAsync(),
            PendingSignatureContracts = await contracts.CountAsync(contract => contract.Status == (int)ContractStatus.PendingSignatures),
            FullySignedContracts = await contracts.CountAsync(contract => contract.Status == (int)ContractStatus.FullySigned),
            UpcomingContracts = await contracts.CountAsync(contract =>
                contract.Status == (int)ContractStatus.FullySigned &&
                contract.BookingRecord.StartDate > currentDate),
            ActiveContracts = await contracts.CountAsync(contract =>
                contract.Status == (int)ContractStatus.FullySigned &&
                contract.BookingRecord.StartDate <= currentDate &&
                (!contract.BookingRecord.EndDate.HasValue || contract.BookingRecord.EndDate.Value >= currentDate)),
            CompletedContracts = await contracts.CountAsync(contract =>
                contract.Status == (int)ContractStatus.FullySigned &&
                contract.BookingRecord.EndDate.HasValue && contract.BookingRecord.EndDate.Value < currentDate)
        };
    }

    private IQueryable<Contract> BuildContractQuery() =>
        _db.Contracts.AsNoTracking().Where(contract => !contract.IsDeleted && !contract.BookingRecord.IsDeleted);

    private static IQueryable<Contract> IncludeContractGraph(IQueryable<Contract> contracts) =>
        contracts
            .Include(contract => contract.ContractTemplate)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.FamilyProfile)
                    .ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.CaregiverProfile)
                    .ThenInclude(profile => profile.User)
            .Include(contract => contract.BookingRecord)
                .ThenInclude(booking => booking.CareApplication)
                    .ThenInclude(application => application.CareRequest);
}
