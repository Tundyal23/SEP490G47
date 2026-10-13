using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class CustomerSupportRequest
{
    public Guid Id { get; set; }
    public Guid RequesterUserId { get; set; }
    public Guid? AssignedSupportUserId { get; set; }
    public Guid? RelatedEntityId { get; set; }
    public string? RelatedEntityType { get; set; }
    public string Category { get; set; } = null!;
    public string Subject { get; set; } = null!;
    public string Description { get; set; } = null!;
    public int Status { get; set; }
    public string? Resolution { get; set; }
    public DateTime? ResolvedAt { get; set; }
    public DateTime? ClosedAt { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid? CreatedBy { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public bool IsDeleted { get; set; }

    public virtual User RequesterUser { get; set; } = null!;
    public virtual User? AssignedSupportUser { get; set; }
    public virtual ICollection<CustomerSupportRequestNote> CustomerSupportRequestNotes { get; set; } = new List<CustomerSupportRequestNote>();
}
