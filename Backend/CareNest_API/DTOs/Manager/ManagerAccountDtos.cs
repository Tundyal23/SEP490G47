namespace CareNest_API.DTOs.Manager;

public sealed class ManagerAccountListQuery
{
    public string? Role { get; set; }
    public int? Status { get; set; }
    public string? Search { get; set; }
    public bool IncludeDeleted { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class ManagerCreateAccountRequest
{
    public string Email { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public string Role { get; set; } = string.Empty;
}

public sealed class ManagerUpdateAccountRequest
{
    public string Email { get; set; } = string.Empty;
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
}

public sealed class ManagerChangeRoleRequest
{
    public string Role { get; set; } = string.Empty;
    public string Reason { get; set; } = string.Empty;
}

public sealed class ManagerUpdateAccountStatusRequest
{
    public int Status { get; set; }
    public string Reason { get; set; } = string.Empty;
}

public sealed class ManagerResetPasswordRequest
{
    public string NewPassword { get; set; } = string.Empty;
    public string Reason { get; set; } = string.Empty;
}

public sealed class ManagerAccountResponse
{
    public Guid Id { get; set; }
    public string Email { get; set; } = string.Empty;
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public int Status { get; set; }
    public bool EmailConfirmed { get; set; }
    public bool IsDeleted { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public List<string> Roles { get; set; } = [];
}

public sealed class ManagerAccountPage
{
    public List<ManagerAccountResponse> Items { get; set; } = [];
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
}
