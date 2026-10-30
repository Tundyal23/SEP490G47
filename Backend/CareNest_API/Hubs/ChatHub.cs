using System.Security.Claims;
using CareNest_API.DTOs.Communication;
using CareNest_API.Services.Interfaces;
using CareNest_API.Data;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Hubs;

[Authorize]
public class ChatHub : Hub
{
    private const int RateLimitMax = 30;
    private const int RateLimitWindowSeconds = 60;

    private readonly ICommunicationService _communicationService;
    private readonly IMemoryCache _cache;
    private readonly IUserRepository _users;
    private readonly CareNestDbContext _db;
    private readonly SessionConnectionRegistry _sessionConnections;

    public ChatHub(ICommunicationService communicationService, IMemoryCache cache,
        IUserRepository users, CareNestDbContext db, SessionConnectionRegistry sessionConnections)
    {
        _communicationService = communicationService;
        _cache = cache;
        _users = users;
        _db = db;
        _sessionConnections = sessionConnections;
    }

    public override async Task OnConnectedAsync()
    {
        var userId = GetCurrentUserId();
        var jwtId = Context.User?.FindFirst(System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Jti)?.Value
            ?? Context.User?.FindFirst(ClaimTypes.SerialNumber)?.Value;
        if (!userId.HasValue || string.IsNullOrWhiteSpace(jwtId))
        {
            Context.Abort();
            return;
        }
        // A JWT may have passed the handshake just before a password change committed.
        bool registered;
        try
        {
            registered = await _users.WithCredentialLockAsync(userId.Value, async user =>
            {
                if (user.Status != 1 || user.IsDeleted || user.LockedUntilUtc > DateTime.UtcNow ||
                    !await _db.RefreshTokens.AsNoTracking().AnyAsync(token =>
                        token.UserId == userId.Value && token.JwtId == jwtId && !token.IsDeleted &&
                        !token.IsRevoked && !token.IsUsed && token.ExpiresAt >= DateTime.UtcNow))
                    return false;
                _sessionConnections.Register(userId.Value, Context.ConnectionId, Context.Abort);
                return true;
            });
        }
        catch
        {
            _sessionConnections.Remove(Context.ConnectionId);
            Context.Abort();
            throw;
        }
        if (!registered)
        {
            Context.Abort();
            return;
        }
        await Groups.AddToGroupAsync(Context.ConnectionId, userId.Value.ToString());
        await base.OnConnectedAsync();
    }

    public override async Task OnDisconnectedAsync(Exception? exception)
    {
        _sessionConnections.Remove(Context.ConnectionId);
        var userId = GetCurrentUserId();
        if (userId.HasValue)
            await Groups.RemoveFromGroupAsync(Context.ConnectionId, userId.Value.ToString());
        await base.OnDisconnectedAsync(exception);
    }

    public async Task SendMessage(Guid conversationId, string content, int messageType = 1)
    {
        var senderId = GetCurrentUserId();
        if (!senderId.HasValue)
        {
            await Clients.Caller.SendAsync("Error", "Không xác định được người dùng.");
            return;
        }

        if (!CanSendMessage(senderId.Value))
            throw new HubException("Bạn gửi tin nhắn quá nhanh. Vui lòng thử lại sau 1 phút.");

        try
        {
            var message = await _communicationService.SendMessageAsync(new SendMessageDto
            {
                ConversationId = conversationId,
                Content = content,
                MessageType = messageType
            }, senderId.Value);

            await Clients.Group(conversationId.ToString()).SendAsync("ReceiveMessage", message);
        }
        catch (InvalidOperationException ex)
        {
            await Clients.Caller.SendAsync("Error", ex.Message);
        }
        catch (ArgumentException ex)
        {
            await Clients.Caller.SendAsync("Error", ex.Message);
        }
        catch (UnauthorizedAccessException)
        {
            await Clients.Caller.SendAsync("Error", "Bạn không có quyền trong cuộc hội thoại này.");
        }
    }

    public async Task JoinConversation(Guid conversationId)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue)
        {
            await Clients.Caller.SendAsync("Error", "Không xác định được người dùng.");
            return;
        }

        if (!await _communicationService.IsParticipantAsync(conversationId, userId.Value))
        {
            await Clients.Caller.SendAsync("Error", "Bạn không có quyền truy cập hội thoại này.");
            return;
        }

        await Groups.AddToGroupAsync(Context.ConnectionId, conversationId.ToString());
    }

    public Task LeaveConversation(Guid conversationId) =>
        Groups.RemoveFromGroupAsync(Context.ConnectionId, conversationId.ToString());

    public async Task MarkRead(Guid conversationId, Guid messageId)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue || !await _communicationService.IsParticipantAsync(conversationId, userId.Value))
            return;

        await Clients.Group(conversationId.ToString())
            .SendAsync("MessageRead", new { messageId, readBy = userId.Value });
    }

    private Guid? GetCurrentUserId()
    {
        var value = Context.User?.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? Context.User?.FindFirst("sub")?.Value;
        return Guid.TryParse(value, out var userId) ? userId : null;
    }

    private bool CanSendMessage(Guid userId)
    {
        var key = $"hub:message:{userId}";
        var windowEnd = DateTimeOffset.UtcNow.AddSeconds(RateLimitWindowSeconds);
        var state = _cache.GetOrCreate(key, entry =>
        {
            entry.AbsoluteExpiration = windowEnd;
            return (Count: 0, WindowEnd: windowEnd);
        });

        if (state.Count >= RateLimitMax) return false;

        _cache.Set(key, (state.Count + 1, state.WindowEnd),
            new MemoryCacheEntryOptions { AbsoluteExpiration = state.WindowEnd });
        return true;
    }
}
