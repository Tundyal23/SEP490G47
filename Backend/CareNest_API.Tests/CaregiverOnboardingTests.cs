using CareNest_API.DTOs.Profile;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using Microsoft.Extensions.Logging.Abstractions;
namespace CareNest_API.Tests;

public class CaregiverOnboardingTests
{
    private static OnboardingService Service(bool caregiver = true, bool active = true) => new(
        Stub<IUserRepository>.Create((m,a) => m.Name == "GetRolesAsync" ? Task.FromResult(new List<string>{caregiver?"Caregiver":"Family"}) : throw new Exception("Unexpected user write")),
        Stub<IFamilyRepository>.Create((m,a)=>throw new Exception("Unexpected family access")),
        Stub<IElderRepository>.Create((m,a)=>throw new Exception("Unexpected elder access")),
        Stub<ICaregiverProfileRepository>.Create((m,a)=>throw new Exception("Validation must happen before profile lookup or mutation")),
        Stub<ICaregiverSkillRepository>.Create((m,a)=>throw new Exception("Existing skills must remain intact")),
        Stub<ICaregiverAvailabilityRepository>.Create((m,a)=>throw new Exception("Existing schedule must remain intact")),
        Stub<ICareRepository>.Create((m,a)=>m.Name=="GetActiveSkillsByIdsAsync" ? Task.FromResult(active?((IEnumerable<Guid>)a![0]!).Select(id=>new Skill{Id=id}).ToList():new List<Skill>()) : throw new Exception("Unexpected skill operation")),
        NullLogger<OnboardingService>.Instance);

    [Fact] public async Task InactiveSkillIsRejectedBeforeReplacingSavedSkills() =>
        await Assert.ThrowsAsync<InvalidOperationException>(()=>Service(active:false).UpdateCaregiverSkillsAsync(Guid.NewGuid(),new(){Skills=[new(){SkillId=Guid.NewGuid()}]}));
    [Fact] public async Task DuplicateSkillsAreRejectedBeforeMutation()
    {
        var id=Guid.NewGuid();
        await Assert.ThrowsAsync<InvalidOperationException>(()=>Service().UpdateCaregiverSkillsAsync(Guid.NewGuid(),new(){Skills=[new(){SkillId=id},new(){SkillId=id}]}));
    }
    [Fact] public async Task InvalidProficiencyIsRejectedBeforeMutation() =>
        await Assert.ThrowsAsync<InvalidOperationException>(()=>Service().UpdateCaregiverSkillsAsync(Guid.NewGuid(),new(){Skills=[new(){SkillId=Guid.NewGuid(),ProficiencyLevel=(ProficiencyLevel)99}]}));
    [Theory] [InlineData(-1)] [InlineData(7)]
    public async Task InvalidWeekdayIsRejectedBeforeMutation(int day) =>
        await Assert.ThrowsAsync<InvalidOperationException>(()=>Service().UpdateCaregiverAvailabilityAsync(Guid.NewGuid(),new(){Availability=[new(){DayOfWeek=day,Morning=true}]}));
    [Fact] public async Task DuplicateWeekdaysAreRejectedBeforeMutation() =>
        await Assert.ThrowsAsync<InvalidOperationException>(()=>Service().UpdateCaregiverAvailabilityAsync(Guid.NewGuid(),new(){Availability=[new(){DayOfWeek=0},new(){DayOfWeek=0}]}));
    [Fact] public async Task FamilyCannotWriteCaregiverSkillsOrSchedule()
    {
        await Assert.ThrowsAsync<UnauthorizedAccessException>(()=>Service(false).UpdateCaregiverSkillsAsync(Guid.NewGuid(),new()));
        await Assert.ThrowsAsync<UnauthorizedAccessException>(()=>Service(false).UpdateCaregiverAvailabilityAsync(Guid.NewGuid(),new()));
        await Assert.ThrowsAsync<UnauthorizedAccessException>(()=>Service(false).UpdateCaregiverProfileAsync(Guid.NewGuid(),new()));
    }
}
