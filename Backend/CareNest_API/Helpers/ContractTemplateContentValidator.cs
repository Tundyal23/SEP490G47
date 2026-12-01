namespace CareNest_API.Helpers;

public static class ContractTemplateContentValidator
{
    private static readonly string[] DataPlaceholders =
    [
        "{{FamilyName}}",
        "{{CaregiverName}}",
        "{{StartDate}}",
        "{{EndDate}}",
        "{{Rate}}"
    ];

    public static string? Validate(string? content)
    {
        if (string.IsNullOrWhiteSpace(content))
            return "Nội dung mẫu hợp đồng là bắt buộc.";

        var fixedTerms = DataPlaceholders.Aggregate(content, (text, placeholder) =>
            text.Replace(placeholder, string.Empty, StringComparison.OrdinalIgnoreCase));
        return fixedTerms.Trim().Length < 60
            ? "Nội dung mẫu hợp đồng phải có ít nhất 60 ký tự điều khoản ngoài các biến tự điền."
            : null;
    }

    public static bool HasAllDataPlaceholders(string content) => DataPlaceholders.All(placeholder =>
        content.Contains(placeholder, StringComparison.OrdinalIgnoreCase));
}
