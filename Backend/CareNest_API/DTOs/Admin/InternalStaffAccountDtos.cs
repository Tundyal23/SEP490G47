namespace CareNest_API.DTOs.Admin;

public sealed class AdminInternalStaffListQuery
{
    public string? Role { get; set; }
    public int? Status { get; set; }
    public string? Search { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public sealed class CreateInternalStaffAccountRequest
{
    public string Email { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public string Role { get; set; } = string.Empty;
}

public sealed class UpdateInternalStaffAccountRequest
{
    public string Email { get; set; } = string.Empty;
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
}

public sealed class UpdateInternalStaffAccountStatusRequest
{
    public int Status { get; set; }
    public string Reason { get; set; } = string.Empty;
}

public sealed class ChangeInternalStaffRoleRequest
{
    public string Role { get; set; } = string.Empty;
    public string Reason { get; set; } = string.Empty;
}

public sealed class AdminInternalStaffAccountResponse
{
    public Guid Id { get; set; }
    public string Email { get; set; } = string.Empty;
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public int Status { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public bool EmailConfirmed { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid? CreatedBy { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public IReadOnlyList<string> Roles { get; set; } = [];
}

public sealed class AdminInternalStaffAccountListResponse
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalPages => Total == 0 ? 1 : (int)Math.Ceiling((double)Total / PageSize);
    public IReadOnlyList<AdminInternalStaffAccountResponse> Items { get; set; } = [];
}
