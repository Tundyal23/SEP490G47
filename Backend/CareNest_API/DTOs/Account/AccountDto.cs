namespace CareNest_API.DTOs.Account;

    public class AccountDto
    {
    public Guid Id { get; set; }
    public string FirstName { get; set; } = null!;
    public string LastName { get; set; } = null!;
    public string Email { get; set; } = null!;
    public string? PhoneNumber { get; set; }
    public string? AvatarUrl { get; set; }
    public DateOnly? DateOfBirth { get; set; }
    public int? Gender { get; set; }          // 0=Other, 1=Male, 2=Female
    public string? Address { get; set; }
    public string? City { get; set; }
    public string? District { get; set; }
    public string? Ward { get; set; }
    public int Status { get; set; }           // 1 = Active, 2 = Inactive, 3 = Pending, 4 = Banned
    public bool EmailConfirmed { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid? CreatedBy { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public List<string> Roles { get; set; } = new();
}

public class AccountListResponse
{
    public List<AccountDto> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalPages => (int)Math.Ceiling((double)TotalCount / PageSize);
}

public class UpdateAccountStatusRequest
{
    public int Status { get; set; }   // 1 = Active, 2 = Inactive, 3 = Pending, 4 = Banned
}

public class ManagerAccountStatusRequest
{
    public int Status { get; set; }   // 1 = Active, 2 = Inactive
    public string Reason { get; set; } = null!;
}

public class ManagerAccountStatusHistoryItemDto
{
    public Guid Id { get; set; }
    public Guid? ManagerUserId { get; set; }
    public string ManagerName { get; set; } = string.Empty;
    public string ManagerEmail { get; set; } = string.Empty;
    public int PreviousStatus { get; set; }
    public string PreviousStatusLabel { get; set; } = string.Empty;
    public int NewStatus { get; set; }
    public string NewStatusLabel { get; set; } = string.Empty;
    public string Reason { get; set; } = string.Empty;
    public DateTime ChangedAt { get; set; }
}

public class ManagerAccountStatusHistoryResponse
{
    public List<ManagerAccountStatusHistoryItemDto> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalPages => TotalCount == 0 ? 1 : (int)Math.Ceiling((double)TotalCount / PageSize);
}

public class CreateModeratorRequest
{
    public string Email { get; set; } = null!;
    public string Password { get; set; } = null!;
    public string FirstName { get; set; } = null!;
    public string LastName { get; set; } = null!;
    public string? PhoneNumber { get; set; }
}
