using System.Text.Json;

namespace CareNest_Web.Models.Staff;

public sealed record StaffField(string Name, string Label, string Kind = "text", bool Required = false);

public sealed class StaffPage
{
    public string Role { get; init; } = "";
    public string Module { get; init; } = "";
    public string Title { get; init; } = "";
    public string? Error { get; init; }
    public string? Search { get; init; }
    public string? Filter { get; init; }
    public int Page { get; init; } = 1;
    public int PageSize { get; init; } = 20;
    public int Total { get; init; }
    public IReadOnlyList<JsonElement> Items { get; init; } = [];
    public JsonElement? Item { get; init; }
    public IReadOnlyList<StaffField> Fields { get; init; } = [];
    public IReadOnlyList<StaffField> Columns { get; init; } = [];
    public IReadOnlyList<string> TargetRoles { get; init; } = [];
    public IReadOnlyDictionary<string, string> FormValues { get; init; } = new Dictionary<string, string>();
    public bool CanCreate { get; init; }
    public bool CanEdit { get; init; }
    public bool CanChangeStatus { get; init; }

    public static JsonElement? Property(JsonElement? item, string name)
    {
        if (item is not { ValueKind: JsonValueKind.Object } value) return null;
        return value.TryGetProperty(char.ToLowerInvariant(name[0]) + name[1..], out var property)
            || value.TryGetProperty(name, out property) ? property : null;
    }

    public static string Display(JsonElement? item, string name)
    {
        var value = Property(item, name);
        if (value is null || value.Value.ValueKind is JsonValueKind.Null or JsonValueKind.Undefined) return "—";
        if (value.Value.ValueKind == JsonValueKind.True) return "Có";
        if (value.Value.ValueKind == JsonValueKind.False) return "Không";
        if (name == "Status" && value.Value.ValueKind == JsonValueKind.Number && value.Value.TryGetInt32(out var status))
            return status switch { 1 => "Đang hoạt động", 2 => "Tạm ngừng", 3 => "Chờ xác thực", 4 => "Bị cấm", _ => status.ToString() };
        if (value.Value.ValueKind == JsonValueKind.Array)
            return string.Join(", ", value.Value.EnumerateArray().Select(x => x.ToString()));
        return value.Value.ToString();
    }
}
