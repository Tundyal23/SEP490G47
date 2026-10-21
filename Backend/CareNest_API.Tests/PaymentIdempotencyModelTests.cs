using CareNest_API.Data;
using CareNest_API.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata;

namespace CareNest_API.Tests;

public class PaymentIdempotencyModelTests
{
    [Fact]
    public void PaymentGatewayCodeHasAnActiveUniqueIndex()
    {
        using var db = createContext();

        var entity = db.Model.FindEntityType(typeof(Transaction));
        var index = Assert.Single(entity!.GetIndexes(), item =>
            item.GetDatabaseName() == "UX_Transactions_PaymentGatewayTransactionId");

        Assert.True(index.IsUnique);
        Assert.Equal("([PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted]=(0))", index.GetFilter());
    }

    [Fact]
    public void PaymentTransactionCanBeLinkedToOnlyOneActiveSubscription()
    {
        using var db = createContext();

        var entity = db.Model.FindEntityType(typeof(UserSubscription));
        var index = Assert.Single(entity!.GetIndexes(), item =>
            item.GetDatabaseName() == "UX_UserSubscriptions_PaymentTransactionId");

        Assert.True(index.IsUnique);
        Assert.Equal("([PaymentTransactionId] IS NOT NULL AND [IsDeleted]=(0))", index.GetFilter());
    }

    [Fact]
    public void TransactionRowVersionIsConfiguredForOptimisticConcurrency()
    {
        using var db = createContext();

        var property = db.Model.FindEntityType(typeof(Transaction))!
            .FindProperty(nameof(Transaction.RowVersion));

        Assert.NotNull(property);
        Assert.True(property!.IsConcurrencyToken);
        Assert.Equal(ValueGenerated.OnAddOrUpdate, property.ValueGenerated);
    }

    private static CareNestDbContext createContext() => new(
        new DbContextOptionsBuilder<CareNestDbContext>()
            .UseSqlServer("Server=(localdb)\\mssqllocaldb;Database=CareNestModelTests;Trusted_Connection=True;")
            .Options);
}
