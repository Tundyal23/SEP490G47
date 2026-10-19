namespace CareNest_Web.Models;

public sealed class BlogCategoryItem
{
    public Guid Id { get; set; }
    public string Name { get; set; } = "";
    public string Slug { get; set; } = "";
    public int BlogCount { get; set; }
    public bool IsDeleted { get; set; }
}

public sealed class BlogCategoryList
{
    public List<BlogCategoryItem> Items { get; set; } = [];
    public int TotalCount { get; set; }
}

public sealed class BlogCategoryPage
{
    public List<BlogCategoryItem> Items { get; set; } = [];
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public string? Error { get; set; }
}

public sealed class BlogCategoryForm
{
    public Guid? Id { get; set; }
    public string Name { get; set; } = "";
    public string Slug { get; set; } = "";
    public string? Error { get; set; }
}
