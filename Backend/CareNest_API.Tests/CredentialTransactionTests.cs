using System.Data;
using System.Data.Common;
using System.Diagnostics.CodeAnalysis;
using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Repositories;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;

namespace CareNest_API.Tests;

// Exercises the production repository + EF SQL Server provider with a fake ADO connection.
// Verifies transaction lifecycle/SQL construction, not real SQL Server locks or durability.
public sealed class CredentialTransactionTests
{
    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task CallbackOrCommitFailureRollsBackAndClearsTrackedChanges(bool failCommit)
    {
        using var connection = new TransactionConnection { FailCommit = failCommit };
        await using var db = CreateContext(connection);
        connection.UserColumns = db.Model.FindEntityType(typeof(User))!.GetProperties()
            .Select(p => (p.Name, p.ClrType, p.IsNullable)).ToArray();
        var repository = new UserRepository(db);
        await Assert.ThrowsAsync<IOException>(() => repository.WithCredentialLockAsync(connection.UserId, user =>
        {
            Assert.NotNull(db.Database.CurrentTransaction);
            if (!failCommit)
            {
                user.PasswordHash = "uncommitted-password";
                throw new IOException("Injected callback failure");
            }
            return Task.FromResult(true);
        }));
        Assert.True(connection.Transaction!.RolledBack);
        Assert.False(connection.Transaction.Committed);
        Assert.Empty(db.ChangeTracker.Entries());
        Assert.Contains(connection.Commands, sql => sql.Contains("WITH (UPDLOCK, HOLDLOCK)", StringComparison.Ordinal));
    }

    [Fact]
    public async Task SuccessfulCallbackCommitsOnTheSameConnectionAfterReloadUnderLock()
    {
        using var connection = new TransactionConnection();
        await using var db = CreateContext(connection);
        connection.UserColumns = db.Model.FindEntityType(typeof(User))!.GetProperties()
            .Select(p => (p.Name, p.ClrType, p.IsNullable)).ToArray();
        var result = await new UserRepository(db).WithCredentialLockAsync(connection.UserId, user =>
        {
            Assert.Same(connection.Transaction, db.Database.CurrentTransaction!.GetDbTransaction());
            return Task.FromResult(user.Id);
        });
        Assert.Equal(connection.UserId, result);
        Assert.True(connection.Transaction!.Committed);
        Assert.False(connection.Transaction.RolledBack);
        Assert.True(connection.Commands.Count >= 2); // Lock query and fresh reload.
    }

    private static CareNestDbContext CreateContext(DbConnection connection) => new(
        new DbContextOptionsBuilder<CareNestDbContext>().UseSqlServer(connection).Options);

    private sealed class TransactionConnection : DbConnection
    {
        public Guid UserId { get; } = Guid.NewGuid();
        public (string Name, Type Type, bool Nullable)[] UserColumns { get; set; } = [];
        public List<string> Commands { get; } = [];
        public TransactionDouble? Transaction { get; private set; }
        public bool FailCommit { get; init; }
        private ConnectionState _state;
        [AllowNull] public override string ConnectionString { get; set; } = "Server=double;Database=double";
        public override string Database => "double";
        public override string DataSource => "double";
        public override string ServerVersion => "16.0.1000.6";
        public override ConnectionState State => _state;
        public override void ChangeDatabase(string databaseName) => throw new NotSupportedException();
        public override void Open() => _state = ConnectionState.Open;
        public override void Close() => _state = ConnectionState.Closed;
        protected override DbTransaction BeginDbTransaction(IsolationLevel isolationLevel) =>
            Transaction = new TransactionDouble(this, isolationLevel, FailCommit);
        protected override DbCommand CreateDbCommand() => new ReaderCommand(this);

        public DbDataReader ReadUser(string sql)
        {
            Commands.Add(sql);
            var table = new DataTable();
            var values = new List<object>();
            foreach (var column in UserColumns)
            {
                var type = Nullable.GetUnderlyingType(column.Type) ?? column.Type;
                table.Columns.Add(column.Name, type);
                values.Add(column.Name == "Id" ? UserId : column.Name == "Email" ? "unit@example.com" :
                    column.Nullable ? DBNull.Value : type == typeof(string) ? string.Empty : Activator.CreateInstance(type)!);
            }
            table.Rows.Add(values.ToArray());
            return table.CreateDataReader();
        }
    }

    private sealed class TransactionDouble(TransactionConnection connection, IsolationLevel isolation, bool failCommit) : DbTransaction
    {
        public bool Committed, RolledBack;
        public override IsolationLevel IsolationLevel => isolation;
        protected override DbConnection DbConnection => connection;
        public override void Commit()
        {
            if (failCommit) throw new IOException("Injected commit failure");
            Committed = true;
        }
        public override void Rollback() => RolledBack = true;
    }

    private sealed class ReaderCommand(TransactionConnection connection) : DbCommand
    {
        private readonly SqlCommand _parameterOwner = new();
        [AllowNull] public override string CommandText { get; set; } = "";
        public override int CommandTimeout { get; set; }
        public override CommandType CommandType { get; set; }
        public override bool DesignTimeVisible { get; set; }
        public override UpdateRowSource UpdatedRowSource { get; set; }
        protected override DbConnection? DbConnection { get; set; } = connection;
        protected override DbTransaction? DbTransaction { get; set; }
        protected override DbParameterCollection DbParameterCollection => _parameterOwner.Parameters;
        protected override DbParameter CreateDbParameter() => new SqlParameter();
        protected override DbDataReader ExecuteDbDataReader(CommandBehavior behavior) => connection.ReadUser(CommandText);
        public override void Cancel() { }
        public override int ExecuteNonQuery() => throw new NotSupportedException();
        public override object ExecuteScalar() => throw new NotSupportedException();
        public override void Prepare() => throw new NotSupportedException();
        protected override void Dispose(bool disposing)
        {
            if (disposing) _parameterOwner.Dispose();
            base.Dispose(disposing);
        }
    }
}
