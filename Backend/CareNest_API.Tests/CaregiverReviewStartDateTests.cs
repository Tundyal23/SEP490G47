using CareNest_API.DTOs.Review;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;

namespace CareNest_API.Tests;

public sealed class CaregiverReviewStartDateTests
{
    [Fact]
    public async Task FamilyCanReviewOnTheFirstContractDay()
    {
        var familyId = Guid.NewGuid();
        var booking = Booking(familyId, CareNestCareDate.Today());
        Review? saved = null;
        var repository = Repository(booking, review => saved = review);

        var result = await new ReviewService(repository, null!).CreateAsync(familyId,
            new CreateCaregiverReviewRequest { BookingRecordId = booking.Id, Rating = 5, Comment = "Chăm sóc tốt" });

        Assert.NotNull(saved);
        Assert.Equal(booking.Id, result.BookingRecordId);
        Assert.Equal(5, result.Rating);
    }

    [Fact]
    public async Task FamilyCannotReviewBeforeTheContractStartDate()
    {
        var familyId = Guid.NewGuid();
        var booking = Booking(familyId, CareNestCareDate.Today().AddDays(1));
        var repository = Repository(booking, _ => throw new Exception("Review must not be saved"));

        var error = await Assert.ThrowsAsync<InvalidOperationException>(() =>
            new ReviewService(repository, null!).CreateAsync(familyId,
                new CreateCaregiverReviewRequest { BookingRecordId = booking.Id, Rating = 5 }));

        Assert.Contains("ngày bắt đầu", error.Message);
    }

    [Fact]
    public async Task FamilyCannotReviewAnUnsignedContract()
    {
        var familyId = Guid.NewGuid();
        var booking = Booking(familyId, CareNestCareDate.Today().AddDays(-1));
        booking.Contracts.Single().SignedByCaregiver = false;
        var repository = Repository(booking, _ => throw new Exception("Review must not be saved"));

        var error = await Assert.ThrowsAsync<InvalidOperationException>(() =>
            new ReviewService(repository, null!).CreateAsync(familyId,
                new CreateCaregiverReviewRequest { BookingRecordId = booking.Id, Rating = 5 }));

        Assert.Contains("hai bên ký", error.Message);
    }

    [Fact]
    public async Task FamilyCannotReviewTheSameBookingTwice()
    {
        var familyId = Guid.NewGuid();
        var booking = Booking(familyId, CareNestCareDate.Today());
        booking.Reviews.Add(new Review { ReviewerUserId = familyId });
        var repository = Repository(booking, _ => throw new Exception("Review must not be saved"));

        var error = await Assert.ThrowsAsync<InvalidOperationException>(() =>
            new ReviewService(repository, null!).CreateAsync(familyId,
                new CreateCaregiverReviewRequest { BookingRecordId = booking.Id, Rating = 5 }));

        Assert.Contains("đã đánh giá", error.Message);
    }

    private static BookingRecord Booking(Guid familyId, DateOnly startDate)
    {
        var family = new User { Id = familyId, FirstName = "Family", LastName = "Test" };
        var caregiver = new User { Id = Guid.NewGuid(), FirstName = "Caregiver", LastName = "Test" };
        var booking = new BookingRecord
        {
            Id = Guid.NewGuid(),
            StartDate = startDate,
            EndDate = startDate.AddDays(30),
            FamilyConfirmedAt = DateTime.UtcNow,
            CaregiverConfirmedAt = DateTime.UtcNow,
            FamilyProfile = new FamilyProfile { UserId = familyId, User = family },
            CaregiverProfile = new CaregiverProfile { UserId = caregiver.Id, User = caregiver }
        };
        booking.Contracts.Add(new Contract { SignedByFamily = true, SignedByCaregiver = true });
        return booking;
    }

    private static IReviewRepository Repository(BookingRecord booking, Action<Review> onAdd)
    {
        object? RecordReview(Review review)
        {
            onAdd(review);
            return null;
        }

        return Proxy<IReviewRepository>.Make((method, args) => method.Name switch
        {
            "GetFamilyProfileAsync" => Task.FromResult<FamilyProfile?>(booking.FamilyProfile),
            "GetBookingForFamilyAsync" => Task.FromResult<BookingRecord?>(booking),
            "Add" => RecordReview((Review)args![0]!),
            "SaveChangesAsync" => Task.CompletedTask,
            "GetVisibleReviewSummaryAsync" => Task.FromResult<(decimal?, int)>((5m, 1)),
            _ => throw new Exception($"Unexpected repository call: {method.Name}")
        });
    }
}
