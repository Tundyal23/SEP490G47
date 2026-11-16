using CareNest_API.DTOs.Subcription;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Logging.Abstractions;
using System.Reflection;
namespace CareNest_API.Tests;

public class SubscriptionFeatureTests
{
    private sealed class Fixture
    {
        public Guid UserId = Guid.NewGuid();
        public Guid FamilyProfileId = Guid.NewGuid();
        public Guid CaregiverProfileId = Guid.NewGuid();
        public string Role = "Family";
        public bool Configured = true, FailGateway, NetworkFailure;
        public List<SubscriptionPlan> Plans = [];
        public List<Transaction> Transactions = [];
        public List<UserSubscription> Subscriptions = [];
        public List<decimal> Charged = [];
        public string ProviderStatus = "PENDING";
        public SubscriptionService Service;
        public SubscriptionPlan Plan(string role="Family", decimal price=123456, string code="FAMILY_CUSTOM") {
            var p = new SubscriptionPlan { Id=Guid.NewGuid(),Name="Gói thực tế",Price=price,DurationDays=17,IsActive=true,
                Features=SubscriptionPlanMetadataHelper.Serialize(new(){Code=code,TargetRole=role,Features=["Quyền lợi từ hệ thống"],Benefits=new(){MonthlyCareRequestLimit=4,MonthlyContactRequestLimit=3,MonthlyApplicationLimit=7,ListingDurationDays=14}}) };
            Plans.Add(p);return p;
        }
        private Task<T> Complete<T>(T value)=>Task.FromResult(value);
        public Fixture()
        {
            var repo = Stub<ISubscriptionRepository>.Create((m,a)=>m.Name switch {
                "withUserLock" => ((Delegate)a![1]!).DynamicInvoke(),
                "reserveGatewayCode" => Task.CompletedTask,
                "getActivePlans" => Complete(Plans.Where(p=>p.IsActive&&!p.IsDeleted).ToList()),
                "getAdminPlans" => Complete(Plans.Where(p=>!p.IsDeleted).ToList()),
                "findPlanById" => Complete(Plans.FirstOrDefault(p=>p.Id==(Guid)a![0]!&&p.IsActive&&!p.IsDeleted)),
                "hasFamilyProfile" => Complete(Role=="Family"), "hasCaregiverProfile"=>Complete(Role=="Caregiver"),
                "getExpiredActiveSubscriptions"=>Complete(Subscriptions.Where(s=>s.Status==1&&s.EndDate<(DateTime)a![1]!).ToList()),
                "findCurrentSubscription"=>Complete(Subscriptions.FirstOrDefault(s=>s.UserId==(Guid)a![0]!&&s.Status==1&&s.EndDate>=(DateTime)a![1]!)),
                "findCurrentSubscriptionByFamilyProfile"=>Complete(!Equals(a![0],FamilyProfileId) ? null : Subscriptions.FirstOrDefault(s=>s.UserId==UserId&&s.Status==1&&s.EndDate>=(DateTime)a![1]!)),
                "findCurrentSubscriptionByCaregiverProfile"=>Complete(!Equals(a![0],CaregiverProfileId) ? null : Subscriptions.FirstOrDefault(s=>s.UserId==UserId&&s.Status==1&&s.EndDate>=(DateTime)a![1]!)),
                "getPendingSubscriptionTransactions"=>Complete(Transactions.Where(t=>t.UserId==(Guid)a![0]!&&t.Status is 1 or 5).ToList()),
                "existsGatewayTransactionCode"=>Complete(Transactions.Any(t=>t.PaymentGatewayTransactionId==(string)a![0]!)),
                "findTransactionById"=>Complete(Transactions.FirstOrDefault(t=>t.Id==(Guid)a![0]!&&t.UserId==(Guid)a![1]!)),
                "findTransactionByGatewayCode"=>Complete(Transactions.FirstOrDefault(t=>t.PaymentGatewayTransactionId==(string)a![0]!)),
                "findTransactionOwner"=>Complete(Transactions.FirstOrDefault(t=>t.PaymentGatewayTransactionId==(string)a![0]!)?.UserId),
                "hasAnySubscriptionLinkedToTransaction"=>Complete(Subscriptions.Any(s=>s.PaymentTransactionId==(Guid)a![0]!)),
                "getSubscriptionHistory"=>Complete(Subscriptions.Where(s=>s.UserId==(Guid)a![0]!).ToList()),
                "getTransactionPage"=>Complete(Transactions.Where(t=>t.UserId==(Guid)a![0]!).Skip((int)a![1]!).Take((int)a![2]!).ToList()),
                "addTransaction"=>Add(Transactions,(Transaction)a![0]!),
                "addUserSubscription"=>AddSubscription((UserSubscription)a![0]!),
                "saveChanges"=>Task.CompletedTask,
                _=>throw new NotSupportedException(m.Name)
            });
            var user=Stub<IUserRepository>.Create((m,a)=>m.Name=="GetRolesAsync"?Complete(new List<string>{Role}):throw new NotSupportedException(m.Name));
            var payos=Stub<IPayOsService>.Create((m,a)=>m.Name switch {
                "isConfigured"=>Configured,
                "getPaymentInstruction"=>Complete<PayOsPaymentInstruction?>(null),
                "createPaymentInstruction"=>Instruction(a!),
                "getPaymentStatus"=>Complete<PayOsPaymentStatusResult?>(new(){OrderCode=(int)a![0]!,Status=ProviderStatus,Amount=Transactions.First(t=>t.PaymentGatewayTransactionId==a![0]!.ToString()).Amount,PaymentLinkId="provider-id"}),
                _=>throw new NotSupportedException(m.Name)
            });
            Service=new(repo,user,Stub<INotificationService>.Create((m,a)=>Task.CompletedTask),Stub<ICassoService>.Create((m,a)=>throw new NotSupportedException(m.Name)),payos,
                Microsoft.Extensions.Options.Options.Create(new PayOsOptions{SuccessUrl="https://example.com/#/payment-result",CancelUrl="https://example.com/#/payment-result"}),NullLogger<SubscriptionService>.Instance);
        }
        private object? Add<T>(List<T> list,T value){list.Add(value);return null;}
        private object? AddSubscription(UserSubscription value){value.SubscriptionPlan=Plans.Single(p=>p.Id==value.SubscriptionPlanId);Subscriptions.Add(value);return null;}
        private Task<PayOsPaymentInstruction> Instruction(object?[] args){if(NetworkFailure)throw new HttpRequestException("Network unavailable");if(FailGateway)throw new InvalidOperationException("Gateway unavailable");Charged.Add((decimal)args[2]!);return Complete(new PayOsPaymentInstruction{OrderCode=(int)args[1]!,Amount=(decimal)args[2]!,CheckoutUrl="https://pay.payos.vn/test-only",QrPayload="TEST-ONLY",PaymentLinkId="provider-id",ExpiresAt=DateTime.UtcNow.AddMinutes(15)});}
        public Task<SubscriptionPaymentSessionResponse> Purchase(SubscriptionPlan p)=>Service.createPayment(UserId,new(){SubscriptionPlanId=p.Id});
        public PayOsWebhookRequest Webhook(SubscriptionPaymentSessionResponse s,decimal? amount=null)=>new(){Success=true,Data=new(){OrderCode=s.OrderCode,Amount=amount??s.Amount,Code="00",PaymentLinkId="provider-id"}};
    }
    [Theory][InlineData("Family")][InlineData("Caregiver")]
    public async Task ContextFiltersRolesAndReturnsServerDefaultWithoutFreeRecord(string role){var f=new Fixture{Role=role};f.Plan();f.Plan("Caregiver",234567,"CAREGIVER_CUSTOM");var data=await f.Service.getContext(f.UserId);Assert.Null(data.CurrentSubscription);Assert.Single(data.Plans);Assert.Equal(role,data.Plans[0].TargetRole);Assert.True(data.PaymentAvailable);Assert.Equal(role=="Family"?1:0,data.DefaultBenefits.MonthlyCareRequestLimit);}
    [Fact] public async Task PaidSubscribeCannotBypassGateway(){var f=new Fixture();var p=f.Plan();await Assert.ThrowsAsync<InvalidOperationException>(()=>f.Service.subscribe(f.UserId,new(){SubscriptionPlanId=p.Id,PaymentGatewayTransactionId="invented"}));Assert.Empty(f.Transactions);Assert.Empty(f.Subscriptions);}
    [Fact] public async Task PurchaseUsesServerPriceAndReusesPendingOrder(){var f=new Fixture();var p=f.Plan();var first=await f.Purchase(p);var second=await f.Purchase(p);Assert.Equal(first.TransactionId,second.TransactionId);Assert.Single(f.Transactions);Assert.All(f.Charged,a=>Assert.Equal(p.Price,a));Assert.Empty(f.Subscriptions);Assert.Equal(17,p.DurationDays);}
    [Fact] public async Task WrongRoleAndInactivePlansAreRejected(){var f=new Fixture();var p=f.Plan("Caregiver");await Assert.ThrowsAsync<InvalidOperationException>(()=>f.Purchase(p));p.IsActive=false;await Assert.ThrowsAsync<KeyNotFoundException>(()=>f.Purchase(p));Assert.Empty(f.Transactions);}
    [Fact] public async Task GatewayFailurePersistsFailedTransactionWithoutActivation(){var f=new Fixture{FailGateway=true};await Assert.ThrowsAsync<InvalidOperationException>(()=>f.Purchase(f.Plan()));Assert.Equal(3,Assert.Single(f.Transactions).Status);Assert.Empty(f.Subscriptions);}
    [Fact] public async Task RepeatedCallbackActivatesOnceWithServerDuration(){var f=new Fixture();var p=f.Plan();var session=await f.Purchase(p);await f.Service.handlePayOsWebhook(f.Webhook(session));await f.Service.handlePayOsWebhook(f.Webhook(session));var sub=Assert.Single(f.Subscriptions);Assert.Equal(17,(sub.EndDate-sub.StartDate).TotalDays);Assert.Equal(2,Assert.Single(f.Transactions).Status);}
    [Theory][InlineData("Family")][InlineData("Caregiver")]
    public async Task ConfirmedPaymentMakesConfiguredBenefitsAvailableToOwner(string role)
    {
        var fixture = new Fixture { Role = role };
        var plan = fixture.Plan(role);
        var session = await fixture.Purchase(plan);
        var before = role == "Family"
            ? await fixture.Service.getBenefitsForFamilyProfile(fixture.FamilyProfileId)
            : await fixture.Service.getBenefitsForCaregiverProfile(fixture.CaregiverProfileId);
        Assert.Equal(role == "Family" ? 1 : 2,
            role == "Family" ? before.MonthlyCareRequestLimit : before.MonthlyApplicationLimit);

        await fixture.Service.handlePayOsWebhook(fixture.Webhook(session));
        var after = role == "Family"
            ? await fixture.Service.getBenefitsForFamilyProfile(fixture.FamilyProfileId)
            : await fixture.Service.getBenefitsForCaregiverProfile(fixture.CaregiverProfileId);
        if (role == "Family")
        {
            Assert.Equal(4, after.MonthlyCareRequestLimit);
            Assert.Equal(3, after.MonthlyContactRequestLimit);
            Assert.Equal(14, after.ListingDurationDays);
        }
        else
        {
            Assert.Equal(7, after.MonthlyApplicationLimit);
        }
    }
    [Fact]
    public async Task DisablingPlanAfterCheckoutDoesNotDiscardConfirmedPayment()
    {
        var fixture = new Fixture();
        var plan = fixture.Plan();
        var session = await fixture.Purchase(plan);
        plan.IsActive = false;

        await fixture.Service.handlePayOsWebhook(fixture.Webhook(session));

        Assert.Single(fixture.Subscriptions);
        Assert.Equal(3, (await fixture.Service.getBenefitsForFamilyProfile(fixture.FamilyProfileId)).MonthlyContactRequestLimit);
    }
    [Fact] public async Task WrongAmountNeverActivates(){var f=new Fixture();var session=await f.Purchase(f.Plan());await f.Service.handlePayOsWebhook(f.Webhook(session,1));Assert.Empty(f.Subscriptions);Assert.Equal(3,Assert.Single(f.Transactions).Status);}
    [Fact] public async Task ExistingActiveSubscriptionBlocksPurchaseAndCancellationEndsImmediately(){var f=new Fixture();var p=f.Plan();var s=await f.Purchase(p);await f.Service.handlePayOsWebhook(f.Webhook(s));Assert.False((await f.Service.getContext(f.UserId)).CanPurchase);await Assert.ThrowsAsync<InvalidOperationException>(()=>f.Purchase(p));var cancelled=await f.Service.cancelCurrentSubscription(f.UserId);Assert.Equal(2,cancelled.Status);Assert.False(cancelled.IsActive);Assert.Equal(2,f.Transactions.Single().Status);Assert.True((await f.Service.getContext(f.UserId)).CanPurchase);}
    [Fact] public async Task MarkTransferredOnlyWaitsForAuthoritativeConfirmation(){var f=new Fixture();var s=await f.Purchase(f.Plan());var marked=await f.Service.markTransferred(f.UserId,s.TransactionId);Assert.Equal(5,marked.TransactionStatus);Assert.Empty(f.Subscriptions);}
    [Fact] public async Task PaymentStatusCannotReadAnotherUsersTransaction(){var f=new Fixture();var s=await f.Purchase(f.Plan());await Assert.ThrowsAsync<KeyNotFoundException>(()=>f.Service.getPaymentStatus(Guid.NewGuid(),s.TransactionId));}
    [Fact] public async Task ExpiredPendingOrderFailsWithoutActivation(){var f=new Fixture();var s=await f.Purchase(f.Plan());f.Transactions[0].CreatedAt=DateTime.UtcNow.AddHours(-1);var status=await f.Service.getPaymentStatus(f.UserId,s.TransactionId);Assert.Equal(3,status.TransactionStatus);Assert.False(status.SubscriptionActivated);}
    [Fact] public async Task UnsupportedRoleCannotLoadContext(){var f=new Fixture{Role="Manager"};await Assert.ThrowsAsync<UnauthorizedAccessException>(()=>f.Service.getContext(f.UserId));}
    [Fact] public async Task TransactionPageOnlyContainsOwnSubscriptionTransactions(){var f=new Fixture();await f.Purchase(f.Plan());f.Transactions.Add(new(){Id=Guid.NewGuid(),UserId=Guid.NewGuid(),Type=1});var page=await f.Service.getTransactionPage(f.UserId,1,10);Assert.Single(page.Items);Assert.Null(page.Items[0].Description);}
    [Fact] public async Task NetworkFailureKeepsPendingOrderForSafeReconciliation()
    {
        var f=new Fixture{NetworkFailure=true};var p=f.Plan();
        await Assert.ThrowsAsync<InvalidOperationException>(()=>f.Purchase(p));
        var pending=Assert.Single(f.Transactions);Assert.Equal(1,pending.Status);Assert.Empty(f.Subscriptions);
        f.NetworkFailure=false;var retry=await f.Purchase(p);Assert.Equal(pending.Id,retry.TransactionId);Assert.Single(f.Transactions);
    }
    [Fact] public async Task ConflictingPendingPlanCannotCreateAnotherPayableOrder()
    {
        var f=new Fixture();var p=f.Plan();await f.Purchase(p);var other=f.Plan("Family",234567,"OTHER_PLAN");
        await Assert.ThrowsAsync<InvalidOperationException>(()=>f.Purchase(other));Assert.Single(f.Transactions);
    }
    [Fact] public async Task UnconfiguredGatewayBlocksPurchaseBeforeTransactionCreation()
    {
        var f=new Fixture{Configured=false};var p=f.Plan();Assert.False((await f.Service.getContext(f.UserId)).PaymentAvailable);
        await Assert.ThrowsAsync<InvalidOperationException>(()=>f.Purchase(p));Assert.Empty(f.Transactions);
    }
    [Fact] public async Task UnknownStructuredBenefitIsFlaggedWithoutInventingItsMeaning()
    {
        var f=new Fixture();var p=f.Plan();p.Features="{\"code\":\"CUSTOM\",\"targetRole\":\"Family\",\"features\":[\"Thông tin hệ thống\"],\"benefits\":{\"monthlyCareRequestLimit\":4,\"contactLimit\":20}}";
        var result=(await f.Service.getPlans()).Single();Assert.True(result.HasUnmappedConfiguration);Assert.Equal(4,result.Benefits.MonthlyCareRequestLimit);
    }
    [Fact] public async Task GatewayCancelledOrderNeverActivatesSubscription()
    {
        var f=new Fixture();var s=await f.Purchase(f.Plan());f.ProviderStatus="CANCELLED";
        var result=await f.Service.getPaymentStatus(f.UserId,s.TransactionId);Assert.Equal(3,result.TransactionStatus);Assert.Empty(f.Subscriptions);
    }
    [Fact] public void SubscriptionControllerProtectsPrivateRoutesButAllowsVerifiedGatewayCallbacks()
    {
        var type=typeof(CareNest_API.Controllers.SubscriptionController);
        Assert.Null(type.GetCustomAttribute<Microsoft.AspNetCore.Authorization.AuthorizeAttribute>()!.Roles);
        Assert.NotNull(type.GetMethod("PayOsWebhook")!.GetCustomAttribute<Microsoft.AspNetCore.Authorization.AllowAnonymousAttribute>());
        Assert.Equal("api/subscriptions",type.GetCustomAttribute<Microsoft.AspNetCore.Mvc.RouteAttribute>()!.Template);
    }
    [Fact] public async Task CallbackCannotActivateAnAlreadyRefundedOrder()
    {
        var f=new Fixture();var s=await f.Purchase(f.Plan());f.Transactions[0].Status=4;
        await f.Service.handlePayOsWebhook(f.Webhook(s));Assert.Empty(f.Subscriptions);Assert.Equal(4,f.Transactions[0].Status);
    }
    [Fact] public async Task CallbackWithAnotherCurrencyCannotActivateSubscription()
    {
        var f=new Fixture();var s=await f.Purchase(f.Plan());var hook=f.Webhook(s);hook.Data.Currency="USD";
        await f.Service.handlePayOsWebhook(hook);Assert.Empty(f.Subscriptions);Assert.Equal(1,f.Transactions[0].Status);
    }    [Fact] public void ConfiguredDiscoveryFlagsApplyToRenamedCaregiverPlansWithoutCrossRoleLeakage()
    {
        var plan=new SubscriptionPlan{Name="Tên mới",Features=SubscriptionPlanMetadataHelper.Serialize(new(){TargetRole="Caregiver",Code="CUSTOM",Features=["Quyền lợi"],Benefits=new(){SearchPriority=true,FeaturedBadge=true}})};
        Assert.Equal((true,true),SubscriptionPlanMetadataHelper.GetCaregiverDiscoveryFlags(plan));
        plan.Name="Pro";plan.Features=SubscriptionPlanMetadataHelper.Serialize(new(){TargetRole="Family",Code="FAMILY_PRO",Benefits=new(){SearchPriority=true,FeaturedBadge=true}});
        Assert.Equal((false,false),SubscriptionPlanMetadataHelper.GetCaregiverDiscoveryFlags(plan));
        plan.Features=SubscriptionPlanMetadataHelper.Serialize(new(){TargetRole="Caregiver",Code="CAREGIVER_PRO",Benefits=new()});
        Assert.Equal((false,false),SubscriptionPlanMetadataHelper.GetCaregiverDiscoveryFlags(plan));
    }    [Fact]
    public async Task PayOsProviderMetadataSurvivesCreationAndCallback()
    {
        var fixture = new Fixture();
        var session = await fixture.Purchase(fixture.Plan());
        Assert.Equal(1, Assert.Single(fixture.Transactions).PaymentProvider);
        await fixture.Service.handlePayOsWebhook(fixture.Webhook(session));
        Assert.Equal(1, Assert.Single(fixture.Transactions).PaymentProvider);
        Assert.Single(fixture.Subscriptions);
    }
    [Fact]
    public async Task CassoCallbackKeepsItsProviderAndDoesNotDuplicateActivation()
    {
        var fixture = new Fixture();
        var session = await fixture.Purchase(fixture.Plan());
        var webhook = new CassoWebhookRequest
        {
            Data = [new CassoWebhookTransaction { Amount = session.Amount, Description = $"NM TEST {session.OrderCode}", Reference = "test-bank-reference" }]
        };
        await fixture.Service.handleCassoWebhook(webhook);
        await fixture.Service.handleCassoWebhook(webhook);
        Assert.Equal(2, Assert.Single(fixture.Transactions).PaymentProvider);
        Assert.Single(fixture.Subscriptions);
    }
    [Fact]
    public async Task AnotherAccountCannotMarkTheOwnersPaymentTransferred()
    {
        var fixture = new Fixture();
        var session = await fixture.Purchase(fixture.Plan());
        await Assert.ThrowsAsync<KeyNotFoundException>(() => fixture.Service.markTransferred(Guid.NewGuid(), session.TransactionId));
        Assert.Equal(1, Assert.Single(fixture.Transactions).Status);
        Assert.Empty(fixture.Subscriptions);
    }

    [Fact]
    public async Task AnotherAccountCannotCancelTheOwnersSubscription()
    {
        var fixture = new Fixture();
        var session = await fixture.Purchase(fixture.Plan());
        await fixture.Service.handlePayOsWebhook(fixture.Webhook(session));
        await Assert.ThrowsAsync<KeyNotFoundException>(() => fixture.Service.cancelCurrentSubscription(Guid.NewGuid()));
        Assert.Equal(1, Assert.Single(fixture.Subscriptions).Status);
    }

    [Fact]
    public async Task AnotherAccountCannotReadTheOwnersCurrentSubscriptionOrHistory()
    {
        var fixture = new Fixture();
        var session = await fixture.Purchase(fixture.Plan());
        await fixture.Service.handlePayOsWebhook(fixture.Webhook(session));
        var otherAccount = Guid.NewGuid();
        Assert.Null(await fixture.Service.getCurrentSubscription(otherAccount));
        Assert.Empty(await fixture.Service.getHistory(otherAccount));
        Assert.Single(await fixture.Service.getHistory(fixture.UserId));
    }
}





