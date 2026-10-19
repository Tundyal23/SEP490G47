namespace CareNest_Web.Models.Moderator;

public sealed class ModeratorAccount
{
    public Guid Id { get; set; }
    public string FirstName { get; set; } = "";
    public string LastName { get; set; } = "";
    public string Email { get; set; } = "";
    public string? PhoneNumber { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public int Status { get; set; }
    public bool EmailConfirmed { get; set; }
    public DateTime CreatedAt { get; set; }
    public List<string> Roles { get; set; } = [];
    public string FullName => $"{FirstName} {LastName}".Trim();
}

public sealed class ModeratorAccountList
{
    public List<ModeratorAccount> Items { get; set; } = [];
    public int TotalCount { get; set; }
}

public sealed class ModeratorAccountPage
{
    public List<ModeratorAccount> Items { get; set; } = [];
    public string? Search { get; set; }
    public string? Role { get; set; }
    public int? Status { get; set; }
    public int Page { get; set; }
    public int TotalCount { get; set; }
    public string? Error { get; set; }
}
