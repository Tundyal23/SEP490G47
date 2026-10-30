using System.Reflection;
using System.Security.Cryptography;
using CareNest_API.Data;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;

[assembly: CollectionBehavior(DisableTestParallelization = true)]

// Opt-in SQL integration tests. No appsettings or application startup is used.
// Generated fixtures have no password/login/role assignments, and are retained only
// in the marked rehearsal database for inspection. No development seed is executed.
public partial class SqlServerRehearsalTests
{
    private const string Database = "CareNestDB_Rehearsal_20261023_202657";
    private const string Run = "20261023_202657";
    private static string Connection => Environment.GetEnvironmentVariable("CARENEST_REHEARSAL_CONNECTION")
        ?? throw new InvalidOperationException("Explicit rehearsal connection required.");

    private static async Task<CareNestDbContext> Open()
    {
        var cs = new SqlConnectionStringBuilder(Connection);
        if (cs.InitialCatalog != Database || cs.InitialCatalog == "CareNestDB" || cs.DataSource != "lpc:.\\SQLEXPRESS")
            throw new InvalidOperationException("Original database or unexpected server forbidden.");
        var db = new CareNestDbContext(new DbContextOptionsBuilder<CareNestDbContext>().UseSqlServer(Connection).Options);
        await db.Database.OpenConnectionAsync();
        using var command = db.Database.GetDbConnection().CreateCommand();
        command.CommandText = "SELECT CONVERT(nvarchar(128),value) FROM sys.extended_properties WHERE class=0 AND name=N'CareNest.RehearsalRunId';";
        if ((string?)await command.ExecuteScalarAsync() != Run)
        {
            await db.DisposeAsync();
            throw new InvalidOperationException("Rehearsal database marker missing.");
        }
        return db;
    }

    private sealed record Fixture(Guid UserId, Guid PlanId, Guid TransactionId, int OrderCode, string Code);
    private static async Task<Fixture> FixtureRow()
    {
        await using var db = await Open();
        var user = new User { Id=Guid.NewGuid(),Email=$"rehearsal-{Guid.NewGuid():N}@example.invalid",FirstName="SQL fixture",LastName="No login",Status=2,CreatedAt=DateTime.UtcNow };
        var code = "REH_" + Guid.NewGuid().ToString("N")[..12].ToUpperInvariant();
        var plan = new SubscriptionPlan { Id=Guid.NewGuid(),Name=code,Price=123456m,DurationDays=17,IsActive=true,CreatedAt=DateTime.UtcNow,
            Features=SubscriptionPlanMetadataHelper.Serialize(new SubscriptionPlanMetadata { Code=code,TargetRole="Family" }) };
        var order = RandomNumberGenerator.GetInt32(100000000,2000000000);
        var payment = new Transaction { Id=Guid.NewGuid(),UserId=user.Id,Amount=plan.Price,PaymentGatewayTransactionId=order.ToString(),PaymentProvider=0,Status=1,Type=1,Description=$"NM {code} {order}",CreatedAt=DateTime.UtcNow };
        db.Users.Add(user); db.FamilyProfiles.Add(new FamilyProfile { Id=Guid.NewGuid(),UserId=user.Id,CreatedAt=DateTime.UtcNow });
        db.SubscriptionPlans.Add(plan); db.Transactions.Add(payment);
        await db.SaveChangesAsync();
        Assert.Equal(8,payment.RowVersion.Length);
        return new(user.Id,plan.Id,payment.Id,order,code);
    }

    private static SubscriptionService Service(CareNestDbContext db) => new(
        new SubscriptionRepository(db),
        RehearsalProxy<IUserRepository>.Create((m,_) => m.Name=="GetRolesAsync" ? Task.FromResult(new List<string>{"Family"}) : throw new InvalidOperationException(m.Name)),
        RehearsalProxy<INotificationService>.Create((m,_) => m.Name=="createNotification" ? Task.CompletedTask : throw new InvalidOperationException(m.Name)),
        RehearsalProxy<ICassoService>.Create((m,_) => throw new InvalidOperationException("External gateway forbidden: "+m.Name)),
        RehearsalProxy<IPayOsService>.Create((m,_) => throw new InvalidOperationException("External gateway forbidden: "+m.Name)),
        Options.Create(new PayOsOptions()),NullLogger<SubscriptionService>.Instance);

    private static PayOsWebhookRequest Callback(Fixture f,decimal amount=123456m) => new() {
        Success=true,Data=new() { OrderCode=f.OrderCode,Amount=amount,Code="00",Currency="VND",PaymentLinkId="rehearsal-only",Description=$"NM {f.Code} {f.OrderCode}" }
    };

    [Fact]
    public async Task RowVersionRejectsStaleWriterAcrossTwoConnections()
    {
        var f=await FixtureRow();
        await using var first=await Open(); await using var second=await Open();
        var a=await first.Transactions.SingleAsync(t=>t.Id==f.TransactionId);
        var b=await second.Transactions.SingleAsync(t=>t.Id==f.TransactionId);
        var before=a.RowVersion.ToArray();
        a.Description="rehearsal winner"; await first.SaveChangesAsync();
        Assert.False(before.SequenceEqual(a.RowVersion));
        b.Description="rehearsal stale writer";
        await Assert.ThrowsAsync<DbUpdateConcurrencyException>(()=>second.SaveChangesAsync());
        await using var check=await Open();
        Assert.Equal("rehearsal winner",(await check.Transactions.SingleAsync(t=>t.Id==f.TransactionId)).Description);
    }

    [Fact]
    public async Task ConcurrentAndRepeatedPayOsCallbacksActivateOnlyOnce()
    {
        var f=await FixtureRow();
        var start=new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        async Task<int> Worker() { await using var db=await Open(); await start.Task; return await Service(db).handlePayOsWebhook(Callback(f)); }
        var a=Worker(); var b=Worker(); start.SetResult();
        var results=await Task.WhenAll(a,b);
        Assert.All(results,r=>Assert.Equal(1,r));
        await using var check=await Open();
        Assert.Equal(1,await check.UserSubscriptions.CountAsync(s=>s.PaymentTransactionId==f.TransactionId && !s.IsDeleted));
        var payment=await check.Transactions.SingleAsync(t=>t.Id==f.TransactionId);
        Assert.Equal(2,payment.Status);Assert.Equal(1,payment.PaymentProvider);Assert.Equal(123456m,payment.Amount);
        Assert.Equal(1,await Service(check).handlePayOsWebhook(Callback(f)));
        Assert.Equal(1,await check.UserSubscriptions.CountAsync(s=>s.PaymentTransactionId==f.TransactionId));
    }

    [Fact]
    public async Task CassoCallbackActivatesOnceAndPreservesProvider()
    {
        var f=await FixtureRow();
        await using var db=await Open();
        var request=new CassoWebhookRequest { Error=0,Data=[new() { Description=$"NM {f.Code} {f.OrderCode}",Amount=123456m,Tid="rehearsal-casso" }] };
        Assert.Equal(1,await Service(db).handleCassoWebhook(request));
        Assert.Equal(1,await Service(db).handleCassoWebhook(request));
        await using var check=await Open();
        Assert.Equal(2,(await check.Transactions.SingleAsync(t=>t.Id==f.TransactionId)).PaymentProvider);
        Assert.Equal(1,await check.UserSubscriptions.CountAsync(s=>s.PaymentTransactionId==f.TransactionId));
    }

    [Fact]
    public async Task WrongAmountCannotActivateSubscription()
    {
        var f=await FixtureRow();
        await using var db=await Open();
        Assert.Equal(0,await Service(db).handlePayOsWebhook(Callback(f,1m)));
        await using var check=await Open();
        Assert.Equal(0,await check.UserSubscriptions.CountAsync(s=>s.PaymentTransactionId==f.TransactionId));
        Assert.Equal(3,(await check.Transactions.SingleAsync(t=>t.Id==f.TransactionId)).Status);
    }

    [Fact]
    public async Task BothFinancialUniqueIndexesRejectDuplicates()
    {
        var f=await FixtureRow();
        await using(var db=await Open()) {
            db.Transactions.Add(new Transaction { Id=Guid.NewGuid(),UserId=f.UserId,Amount=1,Type=1,Status=1,CreatedAt=DateTime.UtcNow,PaymentGatewayTransactionId=f.OrderCode.ToString() });
            var ex=await Assert.ThrowsAsync<DbUpdateException>(()=>db.SaveChangesAsync());
            Assert.True(ex.InnerException is SqlException s && s.Number is 2601 or 2627);
        }
        await using(var db=await Open()) {
            db.UserSubscriptions.Add(new UserSubscription { Id=Guid.NewGuid(),UserId=f.UserId,SubscriptionPlanId=f.PlanId,PaymentTransactionId=f.TransactionId,Status=1,StartDate=DateTime.UtcNow,EndDate=DateTime.UtcNow.AddDays(17),CreatedAt=DateTime.UtcNow });
            await db.SaveChangesAsync();
        }
        await using(var db=await Open()) {
            db.UserSubscriptions.Add(new UserSubscription { Id=Guid.NewGuid(),UserId=f.UserId,SubscriptionPlanId=f.PlanId,PaymentTransactionId=f.TransactionId,Status=1,StartDate=DateTime.UtcNow,EndDate=DateTime.UtcNow.AddDays(17),CreatedAt=DateTime.UtcNow });
            var ex=await Assert.ThrowsAsync<DbUpdateException>(()=>db.SaveChangesAsync());
            Assert.True(ex.InnerException is SqlException s && s.Number is 2601 or 2627);
        }
    }

    [Fact]
    public async Task FailedExplicitTransactionRollsBackWithoutDeletingExistingRows()
    {
        var f=await FixtureRow();Guid extra=Guid.NewGuid();
        await using(var db=await Open()) {
            await using var tx=await db.Database.BeginTransactionAsync();
            db.Transactions.Add(new Transaction { Id=extra,UserId=f.UserId,Amount=42,Type=1,Status=1,CreatedAt=DateTime.UtcNow });
            await db.SaveChangesAsync();
            // An expected failing CHECK must not commit the earlier insert.
            await Assert.ThrowsAsync<SqlException>(()=>db.Database.ExecuteSqlRawAsync("THROW 51600, 'Intentional rehearsal rollback', 1;"));
            await tx.RollbackAsync();
        }
        await using var check=await Open();
        Assert.False(await check.Transactions.AnyAsync(t=>t.Id==extra));
        Assert.True(await check.Transactions.AnyAsync(t=>t.Id==f.TransactionId));
    }
}

public class RehearsalProxy<T> : DispatchProxy where T:class
{
    public Func<MethodInfo,object?[]?,object?> Handler {get;set;}=null!;
    public static T Create(Func<MethodInfo,object?[]?,object?> handler) {
        var result=Create<T,RehearsalProxy<T>>();((RehearsalProxy<T>)(object)result).Handler=handler;return result;
    }
    protected override object? Invoke(MethodInfo? targetMethod,object?[]? args)=>Handler(targetMethod!,args);
}
