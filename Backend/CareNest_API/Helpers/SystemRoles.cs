namespace CareNest_API.Helpers;

public static class SystemRoles
{
    public const string Family = "Family";
    public const string Caregiver = "Caregiver";
    public const string Moderator = "Moderator";
    public const string Manager = "Manager";
    public const string Admin = "Admin";
    public const string FinanceStaff = "FinanceStaff";

    public static readonly string[] All = [Family, Caregiver, Moderator, Manager, Admin, FinanceStaff];
    public static readonly string[] Public = [Family, Caregiver];

    public static string? Normalize(string? value) =>
        All.FirstOrDefault(role => string.Equals(role, value?.Trim(), StringComparison.OrdinalIgnoreCase));
}
