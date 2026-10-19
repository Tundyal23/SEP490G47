namespace CareNest_Web.Models.Moderator;

public sealed class ModeratorSentNotice
{
    public Guid Id { get; set; }
    public Guid RecipientUserId { get; set; }
    public string RecipientName { get; set; } = "";
    public string RecipientEmail { get; set; } = "";
    public string RecipientRole { get; set; } = "";
    public string Title { get; set; } = "";
    public string Content { get; set; } = "";
    public bool IsRead { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed class ModeratorSentNoticeList
{
    public List<ModeratorSentNotice> Items { get; set; } = [];
    public int TotalCount { get; set; }
}

public sealed class ModeratorNoticePage
{
    public List<ModeratorSentNotice> Items { get; set; } = [];
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public string? Error { get; set; }
}
