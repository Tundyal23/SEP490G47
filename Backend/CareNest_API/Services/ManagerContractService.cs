using CareNest_API.DTOs.Contract;
using CareNest_API.DTOs.Booking;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class ManagerContractService : IManagerContractService
{
    private readonly IManagerContractRepository _repository;

    public ManagerContractService(IManagerContractRepository repository) => _repository = repository;

    public Task<ManagerContractOverviewResponse> GetOverviewAsync() =>
        _repository.GetOverviewAsync(GetCurrentDate());

    public async Task<ManagerContractListResponse> GetContractsAsync(ManagerContractListQuery query)
    {
        ValidateQuery(query);
        var (items, total) = await _repository.GetContractsAsync(query, GetCurrentDate());
        return new ManagerContractListResponse
        {
            Total = total,
            Page = query.Page,
            PageSize = query.PageSize,
            Items = items.Select(contract => MapContract(contract, GetCurrentDate())).ToList()
        };
    }

    public async Task<ManagerContractDetailResponse?> GetContractDetailAsync(Guid contractId)
    {
        var contract = await _repository.GetContractByIdAsync(contractId);
        if (contract == null)
            return null;

        var result = MapContract(contract, GetCurrentDate());
        return new ManagerContractDetailResponse
        {
            Id = result.Id,
            BookingRecordId = result.BookingRecordId,
            ContractTemplateId = result.ContractTemplateId,
            ContractTemplateName = result.ContractTemplateName,
            ContractTemplateVersion = result.ContractTemplateVersion,
            Status = result.Status,
            SignatureState = result.SignatureState,
            SignatureStateLabel = result.SignatureStateLabel,
            Lifecycle = result.Lifecycle,
            LifecycleLabel = result.LifecycleLabel,
            SignedByFamily = result.SignedByFamily,
            FamilySignedAt = result.FamilySignedAt,
            SignedByCaregiver = result.SignedByCaregiver,
            CaregiverSignedAt = result.CaregiverSignedAt,
            SignedAt = result.SignedAt,
            CreatedAt = result.CreatedAt,
            HasPdfFile = result.HasPdfFile,
            StartDate = result.StartDate,
            EndDate = result.EndDate,
            ContractDuration = result.ContractDuration,
            FamilyConfirmedAt = result.FamilyConfirmedAt,
            CaregiverConfirmedAt = result.CaregiverConfirmedAt,
            Family = result.Family,
            Caregiver = result.Caregiver,
            CareRequest = result.CareRequest,
            ContractContent = contract.ContractContent,
            PdfUrl = contract.PdfUrl,
            ScheduleSlots = contract.ContractScheduleSlots
                .Where(slot => !slot.IsDeleted)
                .OrderBy(slot => slot.DayOfWeek)
                .ThenBy(slot => slot.TimeSlot)
                .Select(slot => new ContractScheduleSlotResponse
                {
                    Id = slot.Id,
                    DayOfWeek = slot.DayOfWeek,
                    TimeSlot = slot.TimeSlot
                })
                .ToList()
        };
    }

    private static void ValidateQuery(ManagerContractListQuery query)
    {
        if (query.StartFrom.HasValue && query.StartTo.HasValue && query.StartFrom > query.StartTo)
            throw new ArgumentException("Ngày bắt đầu từ phải nhỏ hơn hoặc bằng ngày bắt đầu đến.");

        query.SignatureState = NormalizeSignatureState(query.SignatureState);
        query.Lifecycle = NormalizeLifecycle(query.Lifecycle);
        query.Page = Math.Max(query.Page, 1);
        query.PageSize = Math.Clamp(query.PageSize, 1, 100);
    }

    private static string? NormalizeSignatureState(string? signatureState)
    {
        if (string.IsNullOrWhiteSpace(signatureState))
            return null;

        return signatureState.Trim().ToLowerInvariant() switch
        {
            "pending" or "pending_signature" => "pending_signature",
            "signed" or "fully_signed" => "fully_signed",
            _ => throw new ArgumentException("SignatureState không hợp lệ. Dùng pending_signature hoặc fully_signed.")
        };
    }

    private static string? NormalizeLifecycle(string? lifecycle)
    {
        if (string.IsNullOrWhiteSpace(lifecycle))
            return null;

        return lifecycle.Trim().ToLowerInvariant() switch
        {
            "upcoming" => "upcoming",
            "active" => "active",
            "completed" => "completed",
            _ => throw new ArgumentException("Lifecycle không hợp lệ. Dùng upcoming, active hoặc completed.")
        };
    }

    private static ManagerContractListItemResponse MapContract(Contract contract, DateOnly currentDate)
    {
        var booking = contract.BookingRecord;
        var (signatureState, signatureStateLabel) = GetSignatureState(contract);
        var (lifecycle, lifecycleLabel) = GetLifecycle(contract, currentDate);

        return new ManagerContractListItemResponse
        {
            Id = contract.Id,
            BookingRecordId = booking.Id,
            ContractTemplateId = contract.ContractTemplateId,
            ContractTemplateName = contract.ContractTemplate?.Name,
            ContractTemplateVersion = contract.ContractTemplate?.Version,
            Status = contract.Status,
            SignatureState = signatureState,
            SignatureStateLabel = signatureStateLabel,
            Lifecycle = lifecycle,
            LifecycleLabel = lifecycleLabel,
            SignedByFamily = contract.SignedByFamily,
            FamilySignedAt = contract.FamilySignedAt,
            SignedByCaregiver = contract.SignedByCaregiver,
            CaregiverSignedAt = contract.CaregiverSignedAt,
            SignedAt = contract.SignedAt,
            CreatedAt = contract.CreatedAt,
            HasPdfFile = !string.IsNullOrWhiteSpace(contract.PdfUrl),
            StartDate = contract.StartDateSnapshot ?? booking.StartDate,
            EndDate = contract.EndDateSnapshot ?? booking.EndDate,
            AgreedRate = contract.StartDateSnapshot.HasValue ? contract.AgreedRateSnapshot : booking.AgreedRate,
            RateType = contract.RateTypeSnapshot ?? booking.CareApplication.CareRequest.RateType,
            ContractDuration = booking.ContractDuration,
            FamilyConfirmedAt = booking.FamilyConfirmedAt,
            CaregiverConfirmedAt = booking.CaregiverConfirmedAt,
            Family = MapPerson(booking.FamilyProfile.User, contract.FamilyNameSnapshot),
            Caregiver = MapPerson(booking.CaregiverProfile.User, contract.CaregiverNameSnapshot),
            CareRequest = new ManagerContractCareRequestResponse
            {
                Id = booking.CareApplication.CareRequest.Id,
                Title = booking.CareApplication.CareRequest.Title,
                City = booking.CareApplication.CareRequest.City,
                District = booking.CareApplication.CareRequest.District,
                Location = booking.CareApplication.CareRequest.Location
            }
        };
    }

    private static ManagerContractPersonResponse MapPerson(User user, string? nameSnapshot = null) => new()
    {
        UserId = user.Id,
        FullName = nameSnapshot ?? $"{user.FirstName} {user.LastName}".Trim(),
        Email = user.Email,
        PhoneNumber = user.PhoneNumber
    };

    private static (string State, string Label) GetSignatureState(Contract contract) =>
        (ContractStatus)contract.Status switch
        {
            ContractStatus.Cancelled => ("cancelled", "Đã hủy"),
            ContractStatus.FullySigned => ("fully_signed", "Đã ký đầy đủ"),
            _ => ("pending_signature", "Chờ ký")
        };

    private static (string Lifecycle, string Label) GetLifecycle(Contract contract, DateOnly currentDate)
    {
        if ((ContractStatus)contract.Status == ContractStatus.Cancelled)
            return ("cancelled", "Đã hủy");
        if ((ContractStatus)contract.Status != ContractStatus.FullySigned)
            return ("pending_signature", "Chờ ký");

        var booking = contract.BookingRecord;
        if (booking.StartDate > currentDate)
            return ("upcoming", "Sắp diễn ra");
        if (booking.EndDate.HasValue && booking.EndDate.Value < currentDate)
            return ("completed", "Đã hoàn thành");
        return ("active", "Đang chăm sóc");
    }

    private static DateOnly GetCurrentDate() => DateOnly.FromDateTime(DateTime.UtcNow);
}
