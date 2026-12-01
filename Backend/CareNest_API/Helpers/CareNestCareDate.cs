namespace CareNest_API.Helpers;

public static class CareNestCareDate
{
    // Contract dates are calendar dates in Vietnam, including on Azure hosts running in UTC.
    public static DateOnly Today() => DateOnly.FromDateTime(DateTime.UtcNow.AddHours(7));
}
