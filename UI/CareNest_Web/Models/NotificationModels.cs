namespace CareNest_Web.Models;

public sealed class NotificationItem
{
    public Guid Id { get; set; }
    public string Title { get; set; } = "";
    public string Content { get; set; } = "";
    public string TypeLabel { get; set; } = "";
    public bool IsRead { get; set; }
    public string SenderLabel { get; set; } = "";
    public string? ActionUrl { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed class NotificationPage
{
    public List<NotificationItem> Items { get; set; } = [];
    public int Total { get; set; }
    public int UnreadCount { get; set; }
    public int Page { get; set; } = 1;
    public string? Error { get; set; }
}
