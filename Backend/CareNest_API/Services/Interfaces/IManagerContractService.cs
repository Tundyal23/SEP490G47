using CareNest_API.DTOs.Contract;

namespace CareNest_API.Services.Interfaces;

public interface IManagerContractService
{
    Task<ManagerContractOverviewResponse> GetOverviewAsync();
    Task<ManagerContractListResponse> GetContractsAsync(ManagerContractListQuery query);
    Task<ManagerContractDetailResponse?> GetContractDetailAsync(Guid contractId);
}
