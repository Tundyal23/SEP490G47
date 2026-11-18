using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;

namespace CareNest_API.Tests;

public sealed class ManagerContractScheduleTests
{
    [Fact]
    public async Task ContractDetailIncludesOnlyActiveAgreedWeeklySlots()
    {
        var careRequest = new CareRequest { Id = Guid.NewGuid(), Title = "Chăm sóc tại nhà" };
        var booking = new BookingRecord
        {
            Id = Guid.NewGuid(),
            StartDate = DateOnly.FromDateTime(DateTime.UtcNow),
            CareApplication = new CareApplication { CareRequest = careRequest },
            FamilyProfile = new FamilyProfile
            {
                User = new User { FirstName = "Gia", LastName = "Đình", Email = "family@example.invalid" }
            },
            CaregiverProfile = new CaregiverProfile
            {
                User = new User { FirstName = "Người", LastName = "Chăm", Email = "caregiver@example.invalid" }
            }
        };
        var contract = new Contract
        {
            Id = Guid.NewGuid(), BookingRecord = booking,
            ContractContent = "Nội dung hợp đồng",
            ContractScheduleSlots =
            [
                new ContractScheduleSlot { Id = Guid.NewGuid(), DayOfWeek = 3, TimeSlot = 1 },
                new ContractScheduleSlot { Id = Guid.NewGuid(), DayOfWeek = 1, TimeSlot = 0 },
                new ContractScheduleSlot { Id = Guid.NewGuid(), DayOfWeek = 2, TimeSlot = 2, IsDeleted = true }
            ]
        };
        var repository = Stub<IManagerContractRepository>.Create((method, _) =>
            method.Name == "GetContractByIdAsync"
                ? Task.FromResult<Contract?>(contract)
                : throw new NotSupportedException(method.Name));

        var detail = await new ManagerContractService(repository).GetContractDetailAsync(contract.Id);

        Assert.NotNull(detail);
        Assert.Equal(2, detail.ScheduleSlots.Count);
        Assert.Equal((1, 0), (detail.ScheduleSlots[0].DayOfWeek, detail.ScheduleSlots[0].TimeSlot));
        Assert.Equal((3, 1), (detail.ScheduleSlots[1].DayOfWeek, detail.ScheduleSlots[1].TimeSlot));
    }
}
