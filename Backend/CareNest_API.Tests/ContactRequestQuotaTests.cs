using CareNest_API.DTOs.ContactRequest;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Tests;

public class ContactRequestQuotaTests
{
    [Theory]
    [InlineData(1, false)]
    [InlineData(0, true)]
    public async Task MonthlyFamilyLimitAppliesToSentRequests(int limit, bool secondSendSucceeds)
    {
        var familyUserId = Guid.NewGuid();
        var family = new FamilyProfile
        {
            Id = Guid.NewGuid(), UserId = familyUserId,
            User = new User { Id = familyUserId, FirstName = "Family" }
        };
        var caregivers = Enumerable.Range(0, 2).Select(_ => new CaregiverProfile
        {
            Id = Guid.NewGuid(), UserId = Guid.NewGuid(),
            User = new User { FirstName = "Caregiver" }
        }).ToArray();
        var sent = new List<ContactRequest>();
        ContactRequest? pending = null;

        var repository = Stub<IContactRequestRepository>.Create((method, args) => method.Name switch
        {
            "GetFamilyProfileAsync" => Task.FromResult<FamilyProfile?>(family),
            "GetCaregiverProfileAsync" => Task.FromResult<CaregiverProfile?>(caregivers.SingleOrDefault(c => c.Id == (Guid)args![0]!)),
            "GetActiveByPairAsync" => Task.FromResult(pending),
            "CountSentSinceAsync" => Task.FromResult(sent.Count(r => r.CreatedAt >= (DateTime)args![1]!)),
            "Add" => Add((ContactRequest)args![0]!),
            "SaveChangesAsync" => Task.CompletedTask,
            _ => throw new NotSupportedException(method.Name)
        });
        object? Add(ContactRequest request) { pending = request; sent.Add(request); return null; }

        var subscriptions = Stub<ISubscriptionService>.Create((method, _) => method.Name switch
        {
            "getBenefitsForFamilyProfile" => Task.FromResult(new SubscriptionBenefitResponse { MonthlyContactRequestLimit = limit }),
            _ => throw new NotSupportedException(method.Name)
        });
        var notifications = Stub<INotificationService>.Create((method, _) => method.Name switch
        {
            "createNotification" => Task.CompletedTask,
            _ => throw new NotSupportedException(method.Name)
        });
        var communication = Stub<ICommunicationService>.Create((method, _) => throw new NotSupportedException(method.Name));
        var avatar = Stub<IAvatarUrlResolver>.Create((method, _) => method.Name == "Resolve" ? null : throw new NotSupportedException(method.Name));
        var service = new ContactRequestService(repository, notifications, communication, avatar, subscriptions);

        await service.CreateAsync(familyUserId, new CreateContactRequestRequest { CaregiverProfileId = caregivers[0].Id });
        // A cancelled request still used one send, even though it is hidden from the active list.
        sent[0].IsDeleted = true;
        pending = null;
        if (secondSendSucceeds)
        {
            await service.CreateAsync(familyUserId, new CreateContactRequestRequest { CaregiverProfileId = caregivers[1].Id });
            Assert.Equal(2, sent.Count);
        }
        else
        {
            var error = await Assert.ThrowsAsync<InvalidOperationException>(() =>
                service.CreateAsync(familyUserId, new CreateContactRequestRequest { CaregiverProfileId = caregivers[1].Id }));
            Assert.Contains("giới hạn", error.Message);
            Assert.Single(sent);
        }
    }
}
