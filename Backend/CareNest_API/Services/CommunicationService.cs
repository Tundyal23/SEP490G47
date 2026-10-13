using CareNest_API.DTOs.Communication;
using CareNest_API.Helpers;
using CareNest_API.Hubs;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.SignalR;

namespace CareNest_API.Services;

public class CommunicationService : ICommunicationService
{
    private readonly ICommunicationRepository _repo;
    private readonly INotificationService _notificationService;
    private readonly IUserRepository _userRepo;
    private readonly IHubContext<ChatHub> _chatHub;
    private readonly IAvatarUrlResolver _avatarUrlResolver;

    public CommunicationService(
        ICommunicationRepository repo,
        INotificationService notificationService,
        IUserRepository userRepo,
        IHubContext<ChatHub> chatHub,
        IAvatarUrlResolver avatarUrlResolver)
    {
        _repo = repo;
        _notificationService = notificationService;
        _userRepo = userRepo;
        _chatHub = chatHub;
        _avatarUrlResolver = avatarUrlResolver;
    }

    public async Task BroadcastPersistedMessageAsync(Guid messageId)
    {
        var message = await _repo.GetMessageByIdForHubAsync(messageId);
        if (message == null) return;

        await _chatHub.Clients.Group(message.ConversationId.ToString())
            .SendAsync("ReceiveMessage", MapMessage(message, message.SenderUserId));
    }

    public async Task<List<ConversationDto>> GetConversationsAsync(Guid userId)
    {
        var conversations = await _repo.GetConversationsByUserIdAsync(userId);
        return conversations.Select(c => MapConversation(c, userId)).ToList();
    }

    public Task<int> GetTotalUnreadMessageCountAsync(Guid userId) =>
        _repo.CountUnreadMessagesForUserAsync(userId);

    public async Task<int> MarkConversationReadAsync(Guid conversationId, Guid userId)
    {
        if (await _repo.GetParticipantAsync(conversationId, userId) == null)
            throw new UnauthorizedAccessException("Bạn không phải thành viên của cuộc hội thoại này.");

        return await _repo.MarkConversationMessagesReadForUserAsync(conversationId, userId);
    }

    public async Task<MessageHistoryDto> GetMessageHistoryAsync(
        Guid conversationId, Guid currentUserId, int page, int pageSize)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var conversation = await _repo.GetConversationByIdAsync(conversationId)
            ?? throw new KeyNotFoundException("Không tìm thấy cuộc hội thoại.");

        var myParticipant = conversation.ConversationParticipants
            .FirstOrDefault(p => p.UserId == currentUserId)
            ?? throw new UnauthorizedAccessException("Bạn không phải thành viên của cuộc hội thoại này.");

        var otherParticipant = conversation.ConversationParticipants
            .FirstOrDefault(p => p.UserId != currentUserId);

        var (messages, total) = await _repo.GetMessagesByConversationIdAsync(
            conversationId, (page - 1) * pageSize, pageSize);

        return new MessageHistoryDto
        {
            ConversationId = conversationId,
            OtherUserName = GetDisplayName(otherParticipant?.User),
            OtherUserId = otherParticipant?.UserId ?? Guid.Empty,
            IsBlocked = myParticipant.IsBlocked,
            BlockedByUserId = myParticipant.IsBlocked ? myParticipant.UpdatedBy : null,
            IsHidden = myParticipant.IsHidden,
            Messages = messages.Select(m => MapMessage(m, currentUserId)).ToList(),
            TotalCount = total,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<ConversationDto> GetOrCreateConversationAsync(Guid currentUserId, Guid otherUserId)
    {
        if (currentUserId == otherUserId)
            throw new InvalidOperationException("Không thể tự nhắn tin với chính mình.");

        if (await _userRepo.FindByIdAsync(otherUserId) == null)
            throw new InvalidOperationException("Không tìm thấy người dùng nhận tin nhắn.");

        var existing = await _repo.FindOneToOneConversationAsync(currentUserId, otherUserId);
        if (existing != null)
            return MapConversation(existing, currentUserId);

        var now = DateTime.UtcNow;
        var conversation = new Conversation
        {
            Id = Guid.NewGuid(),
            Type = 1,
            CreatedAt = now,
            CreatedBy = currentUserId,
            IsDeleted = false
        };
        _repo.AddConversation(conversation);

        _repo.AddParticipant(CreateParticipant(conversation.Id, currentUserId, currentUserId, now));
        _repo.AddParticipant(CreateParticipant(conversation.Id, otherUserId, currentUserId, now));

        await _repo.SaveChangesAsync();

        var created = await _repo.GetConversationByIdAsync(conversation.Id)
            ?? throw new InvalidOperationException("Không thể tạo cuộc hội thoại.");
        return MapConversation(created, currentUserId);
    }

    public async Task<MessageDto> SendMessageAsync(SendMessageDto dto, Guid senderId)
    {
        if (string.IsNullOrWhiteSpace(dto.Content))
            throw new ArgumentException("Nội dung tin nhắn không được để trống.");
        if (dto.MessageType is < 1 or > 3)
            throw new ArgumentException("Loại tin nhắn không hợp lệ.");

        var senderParticipant = await _repo.GetParticipantAsync(dto.ConversationId, senderId)
            ?? throw new UnauthorizedAccessException("Bạn không phải thành viên của cuộc hội thoại này.");

        if (senderParticipant.IsBlocked)
            throw new InvalidOperationException("Cuộc hội thoại này đang bị chặn. Bạn không thể gửi tin nhắn.");

        var now = DateTime.UtcNow;
        var message = new Message
        {
            Id = Guid.NewGuid(),
            ConversationId = dto.ConversationId,
            SenderUserId = senderId,
            Content = dto.Content.Trim(),
            MessageType = dto.MessageType,
            AttachmentUrl = dto.AttachmentUrl?.Trim(),
            CreatedAt = now,
            IsDeleted = false
        };
        _repo.AddMessage(message);

        var conversation = await _repo.GetConversationByIdAsync(dto.ConversationId);
        if (conversation != null)
        {
            conversation.LastMessageAt = now;
            conversation.UpdatedAt = now;
            conversation.UpdatedBy = senderId;
        }

        await _repo.SaveChangesAsync();

        var saved = await _repo.GetMessageByIdAsync(message.Id) ?? message;
        saved.SenderUser ??= senderParticipant.User ?? new User
        {
            Id = senderId,
            FirstName = "Người",
            LastName = "dùng",
            Email = string.Empty
        };

        var participants = await _repo.GetParticipantsByConversationIdAsync(dto.ConversationId);
        var moderatorIds = new List<Guid>();
        foreach (var participant in participants.Where(p => p.UserId != senderId))
        {
            if (await _userRepo.HasRolesAsync(participant.UserId, ["Moderator"]))
                moderatorIds.Add(participant.UserId);
        }

        if (moderatorIds.Count > 0)
        {
            await _notificationService.createNotificationForUsers(
                moderatorIds,
                "Có tin nhắn mới gửi tới moderator",
                $"{GetDisplayName(saved.SenderUser)} vừa gửi một tin nhắn mới cần phản hồi.",
                NotificationTypes.MessageToModerator,
                dto.ConversationId,
                "Conversation",
                senderId);
        }

        return MapMessage(saved, senderId);
    }

    public async Task<(Guid ConversationId, Guid MessageId)> DeleteMessageAsync(Guid messageId, Guid userId)
    {
        var message = await _repo.GetMessageByIdAsync(messageId)
            ?? throw new KeyNotFoundException("Không tìm thấy tin nhắn.");
        if (message.IsDeleted)
            throw new KeyNotFoundException("Tin nhắn đã bị xóa.");
        if (message.SenderUserId != userId)
            throw new UnauthorizedAccessException("Bạn không có quyền xóa tin nhắn này.");

        message.IsDeleted = true;
        message.UpdatedAt = DateTime.UtcNow;
        await _repo.SaveChangesAsync();
        return (message.ConversationId, message.Id);
    }

    public async Task ReportMessageAsync(Guid messageId, Guid reporterUserId, ReportMessageDto dto)
    {
        var message = await _repo.GetMessageByIdAsync(messageId)
            ?? throw new KeyNotFoundException("Không tìm thấy tin nhắn.");
        if (message.IsDeleted)
            throw new KeyNotFoundException("Tin nhắn đã bị xóa.");
        if (message.SenderUserId == reporterUserId)
            throw new InvalidOperationException("Bạn không thể báo cáo tin nhắn của chính mình.");
        if (string.IsNullOrWhiteSpace(dto.Reason))
            throw new ArgumentException("Lý do báo cáo không được để trống.");

        _repo.AddReport(new Report
        {
            Id = Guid.NewGuid(),
            ReporterUserId = reporterUserId,
            ReportedEntityId = messageId,
            ReportedEntityType = "Message",
            Reason = dto.Reason.Trim(),
            Evidence = dto.Evidence?.Trim(),
            Status = 0,
            CreatedAt = DateTime.UtcNow,
            CreatedBy = reporterUserId,
            IsDeleted = false
        });
        await _repo.SaveChangesAsync();
    }

    public async Task<(bool IsBlocked, bool IsHidden, Guid? BlockedByUserId)> UpdateConversationStatusAsync(
        Guid conversationId, Guid userId, UpdateConversationStatusDto dto)
    {
        var participant = await _repo.GetParticipantAsync(conversationId, userId)
            ?? throw new UnauthorizedAccessException("Bạn không phải thành viên của cuộc hội thoại này.");
        if (string.IsNullOrWhiteSpace(dto.Action))
            throw new ArgumentException("Hành động không được để trống.");

        var participants = await _repo.GetParticipantsByConversationIdAsync(conversationId);
        var now = DateTime.UtcNow;
        switch (dto.Action.Trim().ToLowerInvariant())
        {
            case "block":
                foreach (var item in participants)
                {
                    item.IsBlocked = true;
                    item.UpdatedAt = now;
                    item.UpdatedBy = userId;
                }
                break;
            case "unblock":
                if (participant.UpdatedBy != userId)
                    throw new InvalidOperationException("Chỉ người đã chặn cuộc trò chuyện mới có quyền mở chặn.");
                foreach (var item in participants)
                {
                    item.IsBlocked = false;
                    item.UpdatedAt = now;
                    item.UpdatedBy = userId;
                }
                break;
            default:
                throw new ArgumentException("Hành động không hợp lệ. Chỉ chấp nhận block hoặc unblock.");
        }

        await _repo.SaveChangesAsync();
        return (participant.IsBlocked, participant.IsHidden, participant.IsBlocked ? participant.UpdatedBy : null);
    }

    public async Task<bool> IsParticipantAsync(Guid conversationId, Guid userId) =>
        await _repo.GetParticipantAsync(conversationId, userId) != null;

    private static ConversationParticipant CreateParticipant(Guid conversationId, Guid userId, Guid createdBy, DateTime now) => new()
    {
        Id = Guid.NewGuid(),
        ConversationId = conversationId,
        UserId = userId,
        JoinedAt = now,
        CreatedAt = now,
        CreatedBy = createdBy,
        IsHidden = false,
        IsBlocked = false,
        IsDeleted = false
    };

    private ConversationDto MapConversation(Conversation conversation, Guid currentUserId)
    {
        var mine = conversation.ConversationParticipants.FirstOrDefault(p => p.UserId == currentUserId);
        var other = conversation.ConversationParticipants.FirstOrDefault(p => p.UserId != currentUserId);
        var lastMessage = conversation.Messages.OrderByDescending(m => m.CreatedAt).FirstOrDefault();

        return new ConversationDto
        {
            Id = conversation.Id,
            OtherUserId = other?.UserId ?? Guid.Empty,
            OtherUserName = GetDisplayName(other?.User),
            OtherUserAvatar = _avatarUrlResolver.Resolve(other?.User?.AvatarUrl),
            LastMessage = lastMessage?.IsDeleted == true ? "[Tin nhắn đã bị xóa]" : lastMessage?.Content,
            LastMessageAt = conversation.LastMessageAt,
            IsBlocked = mine?.IsBlocked ?? false,
            IsHidden = mine?.IsHidden ?? false,
            UnreadCount = conversation.Messages.Count(m => !m.IsDeleted && m.ReadAt == null && m.SenderUserId != currentUserId)
        };
    }

    private MessageDto MapMessage(Message message, Guid currentUserId) => new()
    {
        Id = message.Id,
        ConversationId = message.ConversationId,
        SenderId = message.SenderUserId,
        SenderName = GetDisplayName(message.SenderUser),
        SenderAvatar = _avatarUrlResolver.Resolve(message.SenderUser?.AvatarUrl),
        Content = message.IsDeleted ? "[Tin nhắn đã bị xóa]" : message.Content,
        MessageType = message.MessageType,
        AttachmentUrl = message.IsDeleted ? null : message.AttachmentUrl,
        ReadAt = message.ReadAt,
        CreatedAt = message.CreatedAt,
        IsDeleted = message.IsDeleted,
        IsMine = message.SenderUserId == currentUserId
    };

    private static string GetDisplayName(User? user)
    {
        if (user == null) return "Người dùng";
        var name = $"{user.FirstName} {user.LastName}".Trim();
        return string.IsNullOrWhiteSpace(name) ? user.Email : name;
    }
}
