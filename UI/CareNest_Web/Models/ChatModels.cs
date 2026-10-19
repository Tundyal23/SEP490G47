namespace CareNest_Web.Models;

public sealed class ChatConversation
{
    public Guid Id { get; set; }
    public string OtherUserName { get; set; } = "";
    public string? OtherUserAvatar { get; set; }
    public Guid OtherUserId { get; set; }
    public string? LastMessage { get; set; }
    public DateTime? LastMessageAt { get; set; }
    public bool IsBlocked { get; set; }
    public Guid? BlockedByUserId { get; set; }
    public int UnreadCount { get; set; }
}

public sealed class ChatMessage
{
    public Guid Id { get; set; }
    public string SenderName { get; set; } = "";
    public string Content { get; set; } = "";
    public DateTime CreatedAt { get; set; }
    public bool IsMine { get; set; }
    public bool IsDeleted { get; set; }
}

public sealed class ChatHistory
{
    public Guid ConversationId { get; set; }
    public string OtherUserName { get; set; } = "";
    public bool IsBlocked { get; set; }
    public Guid? BlockedByUserId { get; set; }
    public List<ChatMessage> Messages { get; set; } = [];
    public int TotalCount { get; set; }
    public int Page { get; set; }
}
