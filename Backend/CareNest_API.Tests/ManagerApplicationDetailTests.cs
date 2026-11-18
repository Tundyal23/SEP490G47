using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;

namespace CareNest_API.Tests;

public sealed class ManagerApplicationDetailTests
{
    [Fact]
    public async Task DetailIncludesWorkScheduleLocationAndRequestTerms()
    {
        var family = new User { Id = Guid.NewGuid(), FirstName = "Family", LastName = "One", Email = "family@example.com" };
        var caregiver = new User { Id = Guid.NewGuid(), FirstName = "Caregiver", LastName = "One", Email = "caregiver@example.com" };
        var request = new CareRequest
        {
            Id = Guid.NewGuid(), Title = "Chăm sóc ban ngày", Description = "Hỗ trợ sinh hoạt",
            CareType = 2, Location = "12 Đường A", District = "Quận 1", City = "TP HCM",
            RateMin = 200000, RateMax = 300000, RateType = 1, NumberOfElders = 1,
            FamilyProfile = new FamilyProfile { User = family },
            CareScheduleRequirements =
            [
                new CareScheduleRequirement { DayOfWeek = 1, TimeSlot = 0, IsRequired = true },
                new CareScheduleRequirement { DayOfWeek = 3, TimeSlot = 1, IsRequired = false }
            ],
            CareRequirements =
            [
                new CareRequirement { SkillId = Guid.NewGuid(), IsRequired = true,
                    Skill = new Skill { Name = "Sơ cứu cơ bản", Category = "Safety" } }
            ]
        };
        var application = new CareApplication
        {
            Id = Guid.NewGuid(), CreatedAt = DateTime.UtcNow,
            CareRequest = request,
            CaregiverProfile = new CaregiverProfile { User = caregiver, YearsOfExperience = 4 }
        };
        var repository = Stub<IManagerApplicationBookingRepository>.Create((method, _) =>
            method.Name == "GetApplicationByIdAsync"
                ? Task.FromResult<CareApplication?>(application)
                : throw new NotSupportedException(method.Name));

        var detail = await new ManagerApplicationBookingService(repository)
            .GetApplicationDetailAsync(application.Id);

        Assert.NotNull(detail);
        Assert.Equal("12 Đường A", detail.CareRequest.Location);
        Assert.Equal("Hỗ trợ sinh hoạt", detail.CareRequestDetail.Description);
        Assert.Equal(200000, detail.CareRequestDetail.RateMin);
        Assert.Equal(2, detail.CareRequestDetail.ScheduleSlots.Count);
        Assert.Equal(1, detail.CareRequestDetail.ScheduleSlots[0].DayOfWeek);
        Assert.Equal("Sơ cứu cơ bản", detail.CareRequestDetail.Requirements[0].SkillName);
        Assert.Equal(4, detail.CaregiverYearsOfExperience);
    }
}
