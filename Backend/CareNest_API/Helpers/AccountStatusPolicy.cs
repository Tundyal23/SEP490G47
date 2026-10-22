namespace CareNest_API.Helpers;

public static class AccountStatusPolicy
{
    public static bool CanAdministrativelyConfirmEmail(IReadOnlyCollection<string> roles) =>
        roles.Count > 0 && roles.All(role =>
            SystemRoles.All.Contains(role) && !SystemRoles.Public.Contains(role));
}
