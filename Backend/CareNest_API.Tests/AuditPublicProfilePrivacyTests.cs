using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Logging.Abstractions;

namespace CareNest_API.Tests;

public class AuditPublicProfilePrivacyTests
{
    [Fact]
    public async Task AnonymousProfileMustNotExposePrivateElderCareDetails()
    {
        // Fictional data only. No HTTP, database or storage is accessed.
        var user = new User { Id = Guid.NewGuid(), Email = "audit@example.invalid" };
        var family = new FamilyProfile { Id = Guid.NewGuid(), UserId = user.Id };
        var elders = new List<ElderProfile>
        {
            new() { Id = Guid.NewGuid(), FamilyProfileId = family.Id,
                Notes = "private-test-note", SpecialNeeds = "private-test-care-need" }
        };
        var users = Stub<IUserRepository>.Create((method, _) => method.Name switch
        {
            "FindByIdAsync" => Task.FromResult<User?>(user),
            "GetRolesAsync" => Task.FromResult(new List<string> { "Family" }),
            _ => throw new NotSupportedException(method.Name)
        });
        var service = new ProfileService(users,
            Stub<IFamilyRepository>.Create((_, _) => Task.FromResult<FamilyProfile?>(family)),
            Stub<IElderRepository>.Create((_, _) => Task.FromResult(elders)),
            Stub<ICaregiverProfileRepository>.Create((_, _) => Task.FromResult<CaregiverProfile?>(null)),
            Stub<ICaregiverSkillRepository>.Create((m, _) => throw new NotSupportedException(m.Name)),
            Stub<ICaregiverCertificateRepository>.Create((m, _) => throw new NotSupportedException(m.Name)),
            Stub<ICaregiverAvailabilityRepository>.Create((m, _) => throw new NotSupportedException(m.Name)),
            Stub<IVerificationRepository>.Create((m, _) => throw new NotSupportedException(m.Name)),
            Stub<IAzureBlobStorageService>.Create((m, _) => throw new NotSupportedException(m.Name)),
            Stub<IAvatarUrlResolver>.Create((_, _) => null), NullLogger<ProfileService>.Instance);

        var profile = await service.GetPublicProfileAsync(null, user.Id);
        Assert.True(profile.Elders is null || profile.Elders.Count == 0,
            "AUD-PRIV-01: anonymous public profile contains private elder care details.");
        Assert.Null(profile.Notes);
        Assert.Null(profile.SpecialNeeds);
    }
}
