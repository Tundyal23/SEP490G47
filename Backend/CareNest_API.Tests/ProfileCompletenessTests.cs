using CareNest_API.Controllers;
using CareNest_API.DTOs.Profile;
using CareNest_API.Services;
using Microsoft.AspNetCore.Authorization;
using System.Reflection;

namespace CareNest_API.Tests;

public class ProfileCompletenessTests
{
    private static readonly DateOnly Today = new(2026, 10, 21);
    private static PersonalProfileDto Family() => new()
    {
        FirstName = "An", LastName = "Nguyen", Email = "an@example.com", PhoneNumber = "0912345678",
        DateOfBirth = Today.AddYears(-18), Gender = 0, City = "HCM", District = "Quan 1", Address = "12 ABC",
        Roles = ["Family"], FamilyDescription = "Gia dinh", NumberOfElders = 1
    };

    [Fact]
    public void FamilyDetailedAddressIsOptionalButCaregiverAddressIsStillRequired()
    {
        var profile = Family(); profile.Address = null;
        Assert.Equal(100, ProfileCompletenessPolicy.Calculate(profile, Today).Percentage);
        profile.Roles = ["Caregiver"];
        Assert.Contains("Địa chỉ chi tiết", ProfileCompletenessPolicy.Calculate(profile, Today).Sections.Single(s => s.Key == "address").MissingFields);
    }

    [Fact]
    public void FamilyPhoneIsOptionalButInvalidSuppliedPhoneDoesNotCompletePersonalSection()
    {
        var profile = Family(); profile.PhoneNumber = null;
        Assert.Equal(100, ProfileCompletenessPolicy.Calculate(profile, Today).Percentage);
        profile.PhoneNumber = "123";
        Assert.Equal(70, ProfileCompletenessPolicy.Calculate(profile, Today).Percentage);
        profile.PhoneNumber = null; profile.Roles = ["Caregiver"];
        Assert.False(ProfileCompletenessPolicy.Calculate(profile, Today).Sections.Single(s => s.Key == "personal").IsComplete);
    }

    [Fact]
    public void FamilyCanCompleteWithoutOptionalElderWardAvatarOrCertificates()
    {
        var result = ProfileCompletenessPolicy.Calculate(Family(), Today);
        Assert.Equal(100, result.Percentage);
        Assert.True(result.IsComplete);
        Assert.All(result.Sections, s => Assert.Empty(s.MissingFields));
    }

    [Fact]
    public void EmptyFamilyHasNoInventedProgress()
    {
        var result = ProfileCompletenessPolicy.Calculate(new() { Roles = ["Family"] }, Today);
        Assert.Equal(0, result.Percentage);
        Assert.All(result.Sections, s => Assert.False(s.IsComplete));
    }

    [Fact]
    public void MissingAddressRemovesOnlyAddressWeight()
    {
        var profile = Family(); profile.City = null;
        var result = ProfileCompletenessPolicy.Calculate(profile, Today);
        Assert.Equal(70, result.Percentage);
        Assert.Contains("Tỉnh/thành phố", result.Sections.Single(s => s.Key == "address").MissingFields);
    }

    [Theory]
    [InlineData("123")]
    [InlineData("+84912345678")]
    [InlineData("0212345678")]
    public void InvalidVietnamesePhoneDoesNotCompletePersonalSection(string phone)
    {
        var profile = Family(); profile.PhoneNumber = phone;
        Assert.Equal(70, ProfileCompletenessPolicy.Calculate(profile, Today).Percentage);
    }

    [Fact]
    public void AgeBoundaryIsCheckedAgainstTheCalendar()
    {
        var profile = Family(); profile.DateOfBirth = Today.AddYears(-18).AddDays(1);
        Assert.Equal(70, ProfileCompletenessPolicy.Calculate(profile, Today).Percentage);
    }

    [Fact]
    public void CaregiverCompletionDoesNotDependOnVerification()
    {
        var profile = Family(); profile.Roles = ["Caregiver"];
        profile.Bio = "Care"; profile.YearsOfExperience = 0; profile.EducationLevel = 0;
        profile.ExpectedSalaryMin = 8_000_000; profile.ExpectedSalaryMax = 10_000_000;
        profile.MaxTravelDistance = 0; profile.Skills = [new() { SkillId = Guid.NewGuid() }];
        profile.Availabilities = [new() { IsAvailable = true }];
        profile.VerificationStatusCode = 0;
        Assert.Equal(100, ProfileCompletenessPolicy.Calculate(profile, Today).Percentage);
        profile.YearsOfExperience = 1; // This account is exactly 18 years old.
        Assert.Equal(60, ProfileCompletenessPolicy.Calculate(profile, Today).Percentage);
        profile.YearsOfExperience = 0;
        profile.Availabilities[0].IsAvailable = false;
        Assert.Equal(60, ProfileCompletenessPolicy.Calculate(profile, Today).Percentage);
        profile.Availabilities[0].IsAvailable = true;
        profile.Skills = [];
        Assert.Equal(60, ProfileCompletenessPolicy.Calculate(profile, Today).Percentage);
    }

    [Theory]
    [InlineData("Admin")]
    [InlineData("Unassigned")]
    public void UnsupportedRolesCannotProduceACompletionScore(string role) =>
        Assert.Throws<InvalidOperationException>(() => ProfileCompletenessPolicy.Calculate(new() { Roles = [role] }, Today));

    [Fact]
    public void AmbiguousRolesAreRejected() => Assert.Throws<InvalidOperationException>(() =>
        ProfileCompletenessPolicy.Calculate(new() { Roles = ["Family", "Caregiver"] }, Today));

    [Fact]
    public void CompletenessAndRoleSelectionRequireAuthentication()
    {
        Assert.NotNull(typeof(ProfileController).GetCustomAttribute<AuthorizeAttribute>());
        Assert.NotNull(typeof(AuthController).GetMethod("SetRole")!.GetCustomAttribute<AuthorizeAttribute>());
        Assert.Null(typeof(ProfileController).GetMethod("GetCompleteness")!.GetCustomAttribute<AllowAnonymousAttribute>());
        Assert.Empty(typeof(ProfileController).GetMethod("GetCompleteness")!.GetParameters());
    }
}
