namespace CareNest_Web.Models;

public sealed class BlogItem
{
    public Guid Id { get; set; }
    public string Title { get; set; } = "";
    public string Slug { get; set; } = "";
    public string? Summary { get; set; }
    public string Content { get; set; } = "";
    public string? ThumbnailUrl { get; set; }
    public string? AuthorName { get; set; }
    public string? CategoryName { get; set; }
    public DateTime? PublishedAt { get; set; }
}

public sealed class BlogList
{
    public List<BlogItem> Items { get; set; } = [];
    public int TotalCount { get; set; }
}

public sealed class BlogPage
{
    public List<BlogItem> Items { get; set; } = [];
    public string? Search { get; set; }
    public int Page { get; set; }
    public int TotalCount { get; set; }
    public string? Error { get; set; }
}
