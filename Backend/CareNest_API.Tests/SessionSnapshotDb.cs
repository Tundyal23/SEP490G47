using System.Collections;
using System.Linq.Expressions;
using CareNest_API.Data;
using CareNest_API.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Query;

namespace CareNest_API.Tests;

// Only supplies in-memory query data. JWT signature/authentication/authorization middleware is real.
internal sealed class SessionSnapshotDb : CareNestDbContext
{
    public SessionSnapshotDb(User user, List<RefreshToken> tokens)
    {
        Users = new SnapshotSet<User>([user]);
        RefreshTokens = new SnapshotSet<RefreshToken>(tokens);
    }
    public override DbSet<User> Users { get; set; }
    public override DbSet<RefreshToken> RefreshTokens { get; set; }

    private sealed class SnapshotSet<T>(IEnumerable<T> items) : DbSet<T>, IQueryable<T> where T : class
    {
        public override Microsoft.EntityFrameworkCore.Metadata.IEntityType EntityType => throw new NotSupportedException();
        private readonly IQueryable<T> _query = items.AsQueryable();
        Type IQueryable.ElementType => typeof(T);
        Expression IQueryable.Expression => _query.Expression;
        IQueryProvider IQueryable.Provider => new SnapshotProvider(_query.Provider);
        IEnumerator<T> IEnumerable<T>.GetEnumerator() => _query.GetEnumerator();
        IEnumerator IEnumerable.GetEnumerator() => _query.GetEnumerator();
    }

    private sealed class SnapshotProvider(IQueryProvider inner) : IAsyncQueryProvider
    {
        public IQueryable CreateQuery(Expression expression) => inner.CreateQuery(expression);
        public IQueryable<TElement> CreateQuery<TElement>(Expression expression) => inner.CreateQuery<TElement>(expression);
        public object? Execute(Expression expression) => inner.Execute(expression);
        public TResult Execute<TResult>(Expression expression) => inner.Execute<TResult>(expression);
        public TResult ExecuteAsync<TResult>(Expression expression, CancellationToken cancellationToken = default) =>
            (TResult)(object)Task.FromResult(inner.Execute<bool>(expression));
    }
}
