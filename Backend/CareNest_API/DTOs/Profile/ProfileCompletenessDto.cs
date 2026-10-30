namespace CareNest_API.DTOs.Profile;

public sealed record ProfileSectionStatus(string Key, string Title, int Weight, List<string> MissingFields)
{
    public bool IsComplete => MissingFields.Count == 0;
}

public sealed record ProfileCompletenessDto(PersonalProfileDto Profile, string Role, List<ProfileSectionStatus> Sections)
{
    public int Percentage => Sections.Where(s => s.IsComplete).Sum(s => s.Weight);
    public bool IsComplete => Sections.Count == 3 && Sections.All(s => s.IsComplete);
}
