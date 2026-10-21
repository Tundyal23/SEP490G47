using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public static class ReportEvidenceCodec
{
    private const string Prefix = "blob://report-media/";

    public static string? Compose(string? text, IEnumerable<string> references)
    {
        var cleaned = text?.Trim();
        if (!string.IsNullOrEmpty(cleaned) && cleaned.Contains(Prefix, StringComparison.Ordinal))
            throw new InvalidOperationException("Nội dung bằng chứng không được tự chứa tham chiếu tệp.");
        var items = references.ToArray();
        var result = string.Join('\n', new[] { cleaned }.Where(value => !string.IsNullOrWhiteSpace(value))
            .Concat(items));
        if (result.Length > 2000)
            throw new InvalidOperationException("Nội dung và các tệp minh chứng vượt quá giới hạn 2000 ký tự.");
        return result.Length == 0 ? null : result;
    }

    public static (string? Text, List<string> References) Parse(string? evidence)
    {
        if (string.IsNullOrWhiteSpace(evidence)) return (null, []);
        var lines = evidence.Split('\n');
        var references = lines.Select(line => line.Trim()).Where(line => line.StartsWith(Prefix, StringComparison.Ordinal))
            .Distinct(StringComparer.Ordinal).ToList();
        var text = string.Join('\n', lines.Where(line => !line.Trim().StartsWith(Prefix, StringComparison.Ordinal))).Trim();
        return (text.Length == 0 ? null : text, references);
    }
}
