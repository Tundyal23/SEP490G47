using System.Collections.Concurrent;

namespace CareNest_API.Services;

// Connections are registered while holding the account credential lock. Capture under that
// same lock, then abort only that snapshot after commit so newly authenticated sessions survive.
public sealed class SessionConnectionRegistry
{
    public sealed record Connection(Guid UserId, string ConnectionId, Action Abort);
    private readonly ConcurrentDictionary<string, Connection> _connections = new();

    public void Register(Guid userId, string connectionId, Action abort) =>
        _connections[connectionId] = new(userId, connectionId, abort);

    public void Remove(string connectionId) => _connections.TryRemove(connectionId, out _);

    public IReadOnlyList<Connection> Capture(Guid userId) =>
        _connections.Values.Where(connection => connection.UserId == userId).ToArray();

    public void Abort(IReadOnlyList<Connection> connections)
    {
        foreach (var connection in connections)
        {
            if (_connections.TryRemove(connection.ConnectionId, out var current))
                current.Abort();
        }
    }
}
