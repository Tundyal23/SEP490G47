using CareNest_API.DTOs.Subcription;
using System.Text;
using System.Text.Json;

namespace CareNest_API.Helpers;

public class SubscriptionPlanMetadata
{
    public string Code { get; set; } = "";
    public string TargetRole { get; set; } = "";
    public List<string> Features { get; set; } = [];
    public SubscriptionBenefitResponse Benefits { get; set; } = new();
}
public class SubscriptionPlanMetadataHelper
{
    public static (bool Priority, bool Featured) GetCaregiverDiscoveryFlags(Models.SubscriptionPlan plan)
    {
        if (plan.Features?.TrimStart().StartsWith("{", StringComparison.Ordinal) == true)
        {
            var metadata = TryParse(plan.Features);
            if (NormalizeTargetRole(metadata?.TargetRole) != "Caregiver") return (false, false);
            return (metadata?.Benefits?.SearchPriority == true, metadata?.Benefits?.FeaturedBadge == true);
        }
        // Preserve legacy ordering only for plans that predate structured configuration.
        var pro = plan.Name.Equals("Pro", StringComparison.OrdinalIgnoreCase);
        return (pro, pro || plan.Name.Equals("Plus", StringComparison.OrdinalIgnoreCase));
    }

    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web)
    {
        PropertyNameCaseInsensitive = true
    };

    public static SubscriptionPlanMetadata? TryParse(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw))
            return null;

        try
        {
            var metadata = JsonSerializer.Deserialize<SubscriptionPlanMetadata>(raw, JsonOptions);
            if (metadata != null &&
                (!string.IsNullOrWhiteSpace(metadata.TargetRole) ||
                 !string.IsNullOrWhiteSpace(metadata.Code) ||
                 metadata.Features.Count > 0))
            {
                metadata.Features = NormalizeFeatures(metadata.Features);
                return metadata;
            }
        }
        catch
        {
        }

        try
        {
            var features = JsonSerializer.Deserialize<List<string>>(raw, JsonOptions);
            if (features != null)
            {
                return new SubscriptionPlanMetadata
                {
                    Features = NormalizeFeatures(features)
                };
            }
        }
        catch
        {
        }

        var plainFeatures = raw
            .Split(['\r', '\n', ';'], StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
            .ToList();

        return plainFeatures.Count == 0
            ? null
            : new SubscriptionPlanMetadata { Features = NormalizeFeatures(plainFeatures) };
    }

    public static string Serialize(SubscriptionPlanMetadata metadata)
    {
        metadata.Features = NormalizeFeatures(metadata.Features);
        metadata.Code = NormalizeCode(metadata.Code, metadata.TargetRole, null);
        metadata.TargetRole = NormalizeTargetRole(metadata.TargetRole);
        return JsonSerializer.Serialize(metadata, JsonOptions);
    }

    public static string NormalizeTargetRole(string? targetRole) =>
        string.Equals(targetRole, "Caregiver", StringComparison.OrdinalIgnoreCase) ? "Caregiver" :
        string.Equals(targetRole, "Family", StringComparison.OrdinalIgnoreCase) ? "Family" :
        "Unknown";

    public static string NormalizeCode(string? code, string? targetRole, string? fallbackName)
    {
        var seed = string.IsNullOrWhiteSpace(code) ? fallbackName ?? "" : code;
        var builder = new StringBuilder(seed.Length);
        var lastWasSeparator = false;

        foreach (var ch in seed.Trim().ToUpperInvariant())
        {
            if (char.IsLetterOrDigit(ch))
            {
                builder.Append(ch);
                lastWasSeparator = false;
                continue;
            }

            if (lastWasSeparator || builder.Length == 0)
                continue;

            builder.Append('_');
            lastWasSeparator = true;
        }

        var normalized = builder.ToString().Trim('_');
        if (string.IsNullOrWhiteSpace(normalized))
            normalized = "PLAN";

        var role = NormalizeTargetRole(targetRole);
        if (role == "Caregiver" && !normalized.StartsWith("CAREGIVER_", StringComparison.OrdinalIgnoreCase))
            normalized = $"CAREGIVER_{normalized}";

        return normalized;
    }

    public static List<string> NormalizeFeatures(IEnumerable<string>? features) =>
        (features ?? [])
            .Select(feature => feature?.Trim())
            .Where(feature => !string.IsNullOrWhiteSpace(feature))
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .Cast<string>()
            .ToList();
}

