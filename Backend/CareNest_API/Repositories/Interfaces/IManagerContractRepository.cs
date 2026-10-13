using CareNest_API.DTOs.Contract;
using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;

public interface IManagerContractRepository
{
    Task<(List<Contract> Items, int Total)> GetContractsAsync(ManagerContractListQuery query, DateOnly currentDate);
    Task<Contract?> GetContractByIdAsync(Guid contractId);
    Task<ManagerContractOverviewResponse> GetOverviewAsync(DateOnly currentDate);
}
