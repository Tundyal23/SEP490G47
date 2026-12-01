using System.Text.Json;
using CareNest_API.DTOs.Recommendation;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class RecommendationService(
    IRecommendationRepository repository,
    ICareApplicationRepository applicationRepository,
    ISubscriptionService subscriptionService,
    IEmbeddingService embeddingService,
    IAvatarUrlResolver avatarUrlResolver) : IRecommendationService
{
    private const int CandidateLimit = 50;

    public async Task<CaregiverRecommendationListResponse> GetCaregiverRecommendationsAsync(
        Guid familyUserId,
        Guid careRequestId,
        int topK,
        CancellationToken cancellationToken = default)
    {
        var careRequest = await repository.GetOwnedCareRequestAsync(careRequestId, familyUserId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu chăm sóc hoặc bạn không có quyền truy cập.");

        var benefits = await subscriptionService.getBenefitsForFamilyProfile(careRequest.FamilyProfileId);
        EnsureRecommendationAccess(benefits.CanUseRecommendation);

        var candidates = (await repository.GetEligibleCaregiversAsync(familyUserId))
            .Where(profile => IsCompatible(careRequest, profile))
            .Take(CandidateLimit)
            .ToList();

        var sourceEmbedding = await GetCareRequestEmbeddingAsync(careRequest, cancellationToken);
        var usesAi = false;
        var canUseSemantic = sourceEmbedding != null;
        var recommendations = new List<RecommendedCaregiverResponse>();

        foreach (var candidate in candidates)
        {
            float[]? candidateEmbedding = null;
            if (canUseSemantic)
            {
                candidateEmbedding = await GetCaregiverEmbeddingAsync(candidate, cancellationToken);
                canUseSemantic = candidateEmbedding != null;
            }
            var semanticScore = GetSemanticScore(sourceEmbedding, candidateEmbedding);
            usesAi |= semanticScore.HasValue;
            var score = BuildScore(careRequest, candidate, semanticScore);

            recommendations.Add(new RecommendedCaregiverResponse
            {
                CaregiverProfileId = candidate.Id,
                UserId = candidate.UserId,
                FullName = $"{candidate.User.FirstName} {candidate.User.LastName}".Trim(),
                AvatarUrl = avatarUrlResolver.Resolve(candidate.User.AvatarUrl),
                Bio = candidate.Bio,
                City = candidate.User.City,
                District = candidate.User.District,
                YearsOfExperience = candidate.YearsOfExperience,
                ExpectedRateMin = candidate.ExpectedRateMin,
                ExpectedRateMax = candidate.ExpectedRateMax,
                AverageRating = candidate.AverageRating,
                VerificationStatus = candidate.VerificationStatus,
                Skills = candidate.CaregiverSkills.Select(skill => skill.Skill.Name).OrderBy(name => name).ToList(),
                Score = score,
                Reasons = BuildReasons(careRequest, candidate, score)
            });
        }

        await repository.SaveChangesAsync();
        return new CaregiverRecommendationListResponse
        {
            Items = recommendations.OrderByDescending(item => item.Score.Overall).Take(NormalizeTopK(topK)).ToList(),
            UsesAiSemanticRanking = usesAi,
            GeneratedAt = DateTime.UtcNow
        };
    }

    public async Task<CareRequestRecommendationListResponse> GetCareRequestRecommendationsAsync(
        Guid caregiverUserId,
        int topK,
        CancellationToken cancellationToken = default)
    {
        var caregiver = await repository.GetCaregiverProfileAsync(caregiverUserId)
            ?? throw new UnauthorizedAccessException("Tài khoản không có hồ sơ Caregiver hợp lệ.");
        var benefits = await subscriptionService.getBenefitsForCaregiverProfile(caregiver.Id);
        EnsureRecommendationAccess(benefits.CanUseRecommendation);
        var eligibility = await CaregiverApplicationEligibility.CheckAsync(caregiver, applicationRepository);

        var candidates = (await repository.GetEligibleCareRequestsAsync(caregiverUserId))
            .Where(request => IsCompatible(request, caregiver))
            .Take(CandidateLimit)
            .ToList();

        var sourceEmbedding = await GetCaregiverEmbeddingAsync(caregiver, cancellationToken);
        var usesAi = false;
        var canUseSemantic = sourceEmbedding != null;
        var recommendations = new List<RecommendedCareRequestResponse>();

        foreach (var candidate in candidates)
        {
            float[]? candidateEmbedding = null;
            if (canUseSemantic)
            {
                candidateEmbedding = await GetCareRequestEmbeddingAsync(candidate, cancellationToken);
                canUseSemantic = candidateEmbedding != null;
            }
            var semanticScore = GetSemanticScore(sourceEmbedding, candidateEmbedding);
            usesAi |= semanticScore.HasValue;
            var score = BuildScore(candidate, caregiver, semanticScore);

            recommendations.Add(new RecommendedCareRequestResponse
            {
                CareRequestId = candidate.Id,
                Title = candidate.Title,
                Description = candidate.Description,
                CareType = candidate.CareType,
                City = candidate.City,
                District = candidate.District,
                RateMin = candidate.RateMin,
                RateMax = candidate.RateMax,
                RateNegotiable = candidate.RateNegotiable,
                PublishedAt = candidate.PublishedAt,
                ExpiresAt = candidate.ExpiresAt,
                RequiredSkills = candidate.CareRequirements
                    .Where(requirement => requirement.IsRequired)
                    .Select(requirement => requirement.Skill.Name)
                    .OrderBy(name => name)
                    .ToList(),
                Score = score,
                Reasons = BuildReasons(candidate, caregiver, score)
            });
        }

        await repository.SaveChangesAsync();
        return new CareRequestRecommendationListResponse
        {
            Items = recommendations.OrderByDescending(item => item.Score.Overall).Take(NormalizeTopK(topK)).ToList(),
            CanApply = eligibility.CanApply,
            ApplyBlockReason = eligibility.BlockReason,
            UsesAiSemanticRanking = usesAi,
            GeneratedAt = DateTime.UtcNow
        };
    }

    private async Task<float[]?> GetCaregiverEmbeddingAsync(CaregiverProfile profile, CancellationToken cancellationToken)
    {
        var cached = ParseEmbedding(profile.Embedding);
        if (cached != null)
            return cached;

        var embedding = await embeddingService.CreateEmbeddingAsync(BuildCaregiverEmbeddingText(profile), cancellationToken);
        if (embedding != null)
        {
            profile.Embedding = JsonSerializer.Serialize(embedding);
            profile.EmbeddingUpdatedAt = DateTime.UtcNow;
        }
        return embedding;
    }

    private async Task<float[]?> GetCareRequestEmbeddingAsync(CareRequest request, CancellationToken cancellationToken)
    {
        var cached = ParseEmbedding(request.Embedding);
        if (cached != null)
            return cached;

        var embedding = await embeddingService.CreateEmbeddingAsync(BuildCareRequestEmbeddingText(request), cancellationToken);
        if (embedding != null)
        {
            request.Embedding = JsonSerializer.Serialize(embedding);
            request.EmbeddingUpdatedAt = DateTime.UtcNow;
        }
        return embedding;
    }

    private static bool IsCompatible(CareRequest request, CaregiverProfile caregiver)
    {
        if (!MatchesAgeRequirement(request, caregiver.User.DateOfBirth) || !HasRequiredSkills(request, caregiver))
            return false;
        if (!HasRequiredAvailability(request, caregiver) || !HasCompatibleRate(request, caregiver))
            return false;
        return IsWithinTravelDistance(request, caregiver);
    }

    private static bool MatchesAgeRequirement(CareRequest request, DateOnly? dateOfBirth)
    {
        if (!request.MinCaregiverAge.HasValue && !request.MaxCaregiverAge.HasValue)
            return true;
        if (!dateOfBirth.HasValue)
            return false;

        var age = CalculateAge(dateOfBirth.Value);
        return (!request.MinCaregiverAge.HasValue || age >= request.MinCaregiverAge.Value)
            && (!request.MaxCaregiverAge.HasValue || age <= request.MaxCaregiverAge.Value);
    }

    private static bool HasRequiredSkills(CareRequest request, CaregiverProfile caregiver)
    {
        var requiredSkillIds = request.CareRequirements.Where(requirement => requirement.IsRequired)
            .Select(requirement => requirement.SkillId)
            .ToHashSet();
        var caregiverSkillIds = caregiver.CaregiverSkills.Select(skill => skill.SkillId).ToHashSet();
        return requiredSkillIds.IsSubsetOf(caregiverSkillIds);
    }

    private static bool HasRequiredAvailability(CareRequest request, CaregiverProfile caregiver)
    {
        var requiredSlots = request.CareScheduleRequirements.Where(slot => slot.IsRequired)
            .Select(slot => (slot.DayOfWeek, slot.TimeSlot))
            .ToHashSet();
        var availableSlots = caregiver.CaregiverAvailabilities.Where(slot => slot.IsAvailable)
            .Select(slot => (slot.DayOfWeek, slot.TimeSlot))
            .ToHashSet();
        return requiredSlots.IsSubsetOf(availableSlots);
    }

    private static bool HasCompatibleRate(CareRequest request, CaregiverProfile caregiver)
    {
        if (request.RateNegotiable)
            return true;
        if (!request.RateMin.HasValue || !request.RateMax.HasValue ||
            !caregiver.ExpectedRateMin.HasValue || !caregiver.ExpectedRateMax.HasValue)
            return false;

        return request.RateMin <= caregiver.ExpectedRateMax && caregiver.ExpectedRateMin <= request.RateMax;
    }

    private static bool IsWithinTravelDistance(CareRequest request, CaregiverProfile caregiver)
    {
        if (!request.Latitude.HasValue || !request.Longitude.HasValue ||
            !caregiver.User.Latitude.HasValue || !caregiver.User.Longitude.HasValue ||
            !caregiver.MaxTravelDistance.HasValue)
            return true;

        return CalculateDistanceKm(request.Latitude.Value, request.Longitude.Value,
            caregiver.User.Latitude.Value, caregiver.User.Longitude.Value) <= caregiver.MaxTravelDistance.Value;
    }

    private static RecommendationScoreResponse BuildScore(CareRequest request, CaregiverProfile caregiver, decimal? semantic)
    {
        var skill = CalculateSkillScore(request, caregiver);
        var availability = CalculateAvailabilityScore(request, caregiver);
        var rate = CalculateRateScore(request, caregiver);
        var distance = CalculateDistanceScore(request, caregiver);
        var rating = Math.Clamp((caregiver.AverageRating ?? 0m) * 20m, 0m, 100m);
        var overall = semantic.HasValue
            ? semantic.Value * .36m + skill * .24m + availability * .14m + rate * .09m + distance * .09m + rating * .08m
            : skill * .37m + availability * .23m + rate * .16m + distance * .16m + rating * .08m;

        return new RecommendationScoreResponse
        {
            Overall = RoundScore(overall), Semantic = semantic is null ? null : RoundScore(semantic.Value),
            Skill = RoundScore(skill), Availability = RoundScore(availability), Rate = RoundScore(rate),
            Distance = RoundScore(distance), Rating = RoundScore(rating)
        };
    }

    private static decimal CalculateSkillScore(CareRequest request, CaregiverProfile caregiver)
    {
        var required = request.CareRequirements.Select(requirement => requirement.SkillId).ToHashSet();
        if (required.Count == 0) return 100m;
        var matched = caregiver.CaregiverSkills.Count(skill => required.Contains(skill.SkillId));
        return 100m * matched / required.Count;
    }

    private static decimal CalculateAvailabilityScore(CareRequest request, CaregiverProfile caregiver)
    {
        var requested = request.CareScheduleRequirements.Select(slot => (slot.DayOfWeek, slot.TimeSlot)).ToHashSet();
        if (requested.Count == 0) return 100m;
        var available = caregiver.CaregiverAvailabilities.Where(slot => slot.IsAvailable)
            .Select(slot => (slot.DayOfWeek, slot.TimeSlot)).ToHashSet();
        return 100m * requested.Count(available.Contains) / requested.Count;
    }

    private static decimal CalculateRateScore(CareRequest request, CaregiverProfile caregiver)
    {
        if (request.RateNegotiable) return 100m;
        if (!request.RateMin.HasValue || !request.RateMax.HasValue ||
            !caregiver.ExpectedRateMin.HasValue || !caregiver.ExpectedRateMax.HasValue)
            return 0m;

        var overlapMin = Math.Max(request.RateMin.Value, caregiver.ExpectedRateMin.Value);
        var overlapMax = Math.Min(request.RateMax.Value, caregiver.ExpectedRateMax.Value);
        if (overlapMax < overlapMin) return 0m;
        var requestRange = Math.Max(1m, request.RateMax.Value - request.RateMin.Value);
        return Math.Min(100m, 60m + 40m * (overlapMax - overlapMin) / requestRange);
    }

    private static decimal CalculateDistanceScore(CareRequest request, CaregiverProfile caregiver)
    {
        if (!request.Latitude.HasValue || !request.Longitude.HasValue ||
            !caregiver.User.Latitude.HasValue || !caregiver.User.Longitude.HasValue ||
            !caregiver.MaxTravelDistance.HasValue)
            return 50m;

        var distance = CalculateDistanceKm(request.Latitude.Value, request.Longitude.Value,
            caregiver.User.Latitude.Value, caregiver.User.Longitude.Value);
        if (caregiver.MaxTravelDistance.Value <= 0) return distance == 0 ? 100m : 0m;
        return Math.Max(0m, 100m * (1m - distance / caregiver.MaxTravelDistance.Value));
    }

    private static List<string> BuildReasons(CareRequest request, CaregiverProfile caregiver, RecommendationScoreResponse score)
    {
        var reasons = new List<string>();
        if (score.Semantic is >= 70m) reasons.Add("Nội dung hồ sơ và nhu cầu chăm sóc phù hợp.");
        if (score.Skill >= 100m) reasons.Add("Đáp ứng đầy đủ các kỹ năng được yêu cầu.");
        else if (score.Skill > 0m) reasons.Add("Có kỹ năng phù hợp với yêu cầu chăm sóc.");
        if (score.Availability >= 100m) reasons.Add("Lịch rảnh phù hợp với lịch cần chăm sóc.");
        if (score.Distance >= 70m) reasons.Add("Khoảng cách di chuyển phù hợp.");
        if ((caregiver.AverageRating ?? 0m) >= 4m) reasons.Add("Có đánh giá tích cực từ các Family.");
        return reasons.Take(4).ToList();
    }

    private static decimal? GetSemanticScore(float[]? source, float[]? candidate)
    {
        if (source == null || candidate == null || source.Length != candidate.Length || source.Length == 0)
            return null;

        double dotProduct = 0, sourceMagnitude = 0, candidateMagnitude = 0;
        for (var index = 0; index < source.Length; index++)
        {
            dotProduct += source[index] * candidate[index];
            sourceMagnitude += source[index] * source[index];
            candidateMagnitude += candidate[index] * candidate[index];
        }

        if (sourceMagnitude == 0 || candidateMagnitude == 0)
            return null;
        return Math.Clamp((decimal)(dotProduct / Math.Sqrt(sourceMagnitude * candidateMagnitude) * 100d), 0m, 100m);
    }

    private static float[]? ParseEmbedding(string? value)
    {
        if (string.IsNullOrWhiteSpace(value)) return null;
        try
        {
            var embedding = JsonSerializer.Deserialize<float[]>(value);
            return embedding is { Length: > 0 } ? embedding : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }

    private static string BuildCaregiverEmbeddingText(CaregiverProfile profile) =>
        $"Caregiver profile. Bio: {profile.Bio ?? ""}. Experience: {profile.YearsOfExperience ?? 0} years. " +
        $"Skills: {string.Join(", ", profile.CaregiverSkills.Select(skill => skill.Skill.Name))}. " +
        $"Availability: {string.Join(", ", profile.CaregiverAvailabilities.Where(slot => slot.IsAvailable).Select(slot => $"day {slot.DayOfWeek} slot {slot.TimeSlot}"))}. " +
        $"Area: {profile.User.City ?? ""}, {profile.User.District ?? ""}.";

    private static string BuildCareRequestEmbeddingText(CareRequest request) =>
        $"Care request. Title: {request.Title}. Description: {request.Description}. Care type: {request.CareType}. " +
        $"Required skills: {string.Join(", ", request.CareRequirements.Select(requirement => requirement.Skill.Name))}. " +
        $"Schedule: {string.Join(", ", request.CareScheduleRequirements.Select(slot => $"day {slot.DayOfWeek} slot {slot.TimeSlot}"))}. " +
        $"Area: {request.City ?? ""}, {request.District ?? ""}.";

    private static int CalculateAge(DateOnly dateOfBirth)
    {
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var age = today.Year - dateOfBirth.Year;
        return dateOfBirth > today.AddYears(-age) ? age - 1 : age;
    }

    private static decimal CalculateDistanceKm(decimal latitude1, decimal longitude1, decimal latitude2, decimal longitude2)
    {
        const double earthRadiusKm = 6371d;
        var deltaLatitude = DegreesToRadians((double)(latitude2 - latitude1));
        var deltaLongitude = DegreesToRadians((double)(longitude2 - longitude1));
        var a = Math.Sin(deltaLatitude / 2) * Math.Sin(deltaLatitude / 2) +
                Math.Cos(DegreesToRadians((double)latitude1)) * Math.Cos(DegreesToRadians((double)latitude2)) *
                Math.Sin(deltaLongitude / 2) * Math.Sin(deltaLongitude / 2);
        return (decimal)(earthRadiusKm * 2 * Math.Atan2(Math.Sqrt(a), Math.Sqrt(1 - a)));
    }

    private static double DegreesToRadians(double value) => value * Math.PI / 180d;
    private static decimal RoundScore(decimal value) => Math.Round(value, 2, MidpointRounding.AwayFromZero);
    private static int NormalizeTopK(int value) => Math.Clamp(value, 1, 20);

    private static void EnsureRecommendationAccess(bool canUseRecommendation)
    {
        if (!canUseRecommendation)
            throw new InvalidOperationException("Gói subscription hiện tại không hỗ trợ gợi ý AI.");
    }
}
