using System.ComponentModel.DataAnnotations;

namespace CareNest_Web.Models;

public sealed class FaqItem
{
    public Guid Id { get; set; }
    public string Question { get; set; } = "";
    public string Answer { get; set; } = "";
    public string? Category { get; set; }
    public bool IsActive { get; set; }
    public int SortOrder { get; set; }
}

public sealed class FaqList
{
    public List<FaqItem> Items { get; set; } = [];
    public int TotalCount { get; set; }
}

public sealed class FaqPage
{
    public List<FaqItem> Items { get; set; } = [];
    public string? Search { get; set; }
    public int Page { get; set; }
    public int TotalCount { get; set; }
    public string? Error { get; set; }
}

public sealed class FaqForm
{
    public Guid? Id { get; set; }
    [Required, StringLength(500)] public string Question { get; set; } = "";
    [Required] public string Answer { get; set; } = "";
    [Required] public string Category { get; set; } = "";
    public bool IsActive { get; set; } = true;
}
