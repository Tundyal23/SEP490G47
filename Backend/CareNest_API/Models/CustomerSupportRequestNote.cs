using System;

namespace CareNest_API.Models;

public partial class CustomerSupportRequestNote
{
    public Guid Id { get; set; }
    public Guid CustomerSupportRequestId { get; set; }
    public Guid AuthorUserId { get; set; }
    public string Content { get; set; } = null!;
    public bool IsInternal { get; set; }
    public DateTime CreatedAt { get; set; }
    public Guid? CreatedBy { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public bool IsDeleted { get; set; }

    public virtual CustomerSupportRequest CustomerSupportRequest { get; set; } = null!;
    public virtual User AuthorUser { get; set; } = null!;
}
