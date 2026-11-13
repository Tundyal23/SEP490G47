using System.Text;
using CareNest_API.DTOs.Manager;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using ClosedXML.Excel;

namespace CareNest_API.Services;

public sealed class ManagerBusinessReportService : IManagerBusinessReportService
{
    private static readonly HashSet<string> SupportedRoles = new(StringComparer.OrdinalIgnoreCase)
    {
        SystemRoles.Family,
        SystemRoles.Caregiver,
        SystemRoles.Moderator,
        SystemRoles.Manager,
        SystemRoles.Admin,
        SystemRoles.FinanceStaff
    };

    private readonly IManagerBusinessReportRepository _repository;
    private readonly IAuditLogService _auditLogService;

    public ManagerBusinessReportService(
        IManagerBusinessReportRepository repository,
        IAuditLogService auditLogService)
    {
        _repository = repository;
        _auditLogService = auditLogService;
    }

    public async Task<ManagerBusinessReportFile> ExportAsync(
        Guid managerUserId,
        string reportType,
        ManagerBusinessReportQuery query)
    {
        var normalizedReportType = NormalizeReportType(reportType);
        NormalizeAndValidateQuery(normalizedReportType, query);

        var data = normalizedReportType switch
        {
            "users" => await _repository.GetUsersAsync(query),
            "care-requests" => await _repository.GetCareRequestsAsync(query),
            "contracts" => await _repository.GetContractsAsync(query),
            "moderation-reports" => await _repository.GetModerationReportsAsync(query),
            "subscriptions" => await _repository.GetSubscriptionsAsync(query),
            _ => throw new ArgumentException("Loại báo cáo không hợp lệ.")
        };

        var file = query.Format == "csv" ? CreateCsv(data) : CreateExcel(data);
        _auditLogService.Record(
            managerUserId,
            ManagerAuditActions.BusinessReportExported,
            "BusinessReport",
            Guid.NewGuid(),
            newValue: new
            {
                reportType = normalizedReportType,
                format = query.Format,
                fromDateUtc = query.FromDateUtc,
                toDateUtc = query.ToDateUtc,
                query.Status,
                query.Severity,
                query.ModerationStatus,
                query.Role,
                query.PlanId,
                rowCount = data.Rows.Count
            });
        await _repository.SaveChangesAsync();

        return file;
    }

    public async Task<ManagerBusinessSummaryResponse> GetSummaryAsync(ManagerBusinessSummaryQuery query)
    {
        var nowUtc = DateTime.UtcNow;
        query.ToDateUtc = query.ToDateUtc.HasValue ? ToUtc(query.ToDateUtc.Value) : nowUtc;
        query.FromDateUtc = query.FromDateUtc.HasValue ? ToUtc(query.FromDateUtc.Value) : query.ToDateUtc.Value.AddDays(-30);

        if (query.FromDateUtc > query.ToDateUtc)
            throw new ArgumentException("Từ ngày phải nhỏ hơn hoặc bằng đến ngày.");
        if (query.ToDateUtc.Value - query.FromDateUtc.Value > TimeSpan.FromDays(365))
            throw new ArgumentException("Khoảng thời gian báo cáo không được vượt quá 365 ngày.");

        return await _repository.GetSummaryAsync(query);
    }

    private static void NormalizeAndValidateQuery(string reportType, ManagerBusinessReportQuery query)
    {
        query.Format = string.IsNullOrWhiteSpace(query.Format) ? "xlsx" : query.Format.Trim().ToLowerInvariant();
        if (query.Format is not ("xlsx" or "csv"))
            throw new ArgumentException("Định dạng xuất không hợp lệ. Dùng xlsx hoặc csv.");

        var nowUtc = DateTime.UtcNow;
        query.ToDateUtc = query.ToDateUtc.HasValue ? ToUtc(query.ToDateUtc.Value) : nowUtc;
        query.FromDateUtc = query.FromDateUtc.HasValue ? ToUtc(query.FromDateUtc.Value) : query.ToDateUtc.Value.AddDays(-30);

        if (query.FromDateUtc > query.ToDateUtc)
            throw new ArgumentException("Từ ngày phải nhỏ hơn hoặc bằng đến ngày.");
        if (query.ToDateUtc.Value - query.FromDateUtc.Value > TimeSpan.FromDays(365))
            throw new ArgumentException("Khoảng thời gian xuất báo cáo không được vượt quá 365 ngày.");

        if (!string.IsNullOrWhiteSpace(query.Role))
        {
            query.Role = query.Role.Trim();
            if (!SupportedRoles.Contains(query.Role))
                throw new ArgumentException("Role lọc không hợp lệ.");

            query.Role = SupportedRoles.First(role =>
                role.Equals(query.Role, StringComparison.OrdinalIgnoreCase));
        }

        switch (reportType)
        {
            case "users":
                ValidateStatus(query.Status, 1, 4, "trạng thái tài khoản");
                RejectFilter(query.Severity, "severity");
                RejectFilter(query.ModerationStatus, "moderationStatus");
                RejectFilter(query.PlanId, "planId");
                break;
            case "care-requests":
                ValidateStatus(query.Status, (int)CareRequestStatus.Public, (int)CareRequestStatus.Expired, "trạng thái yêu cầu chăm sóc");
                ValidateStatus(query.ModerationStatus, (int)CareRequestModerationStatus.Pending, (int)CareRequestModerationStatus.Approved, "trạng thái kiểm duyệt");
                RejectFilter(query.Severity, "severity");
                RejectFilter(query.Role, "role");
                RejectFilter(query.PlanId, "planId");
                break;
            case "contracts":
                RejectFilter(query.Severity, "severity");
                RejectFilter(query.ModerationStatus, "moderationStatus");
                RejectFilter(query.Role, "role");
                RejectFilter(query.PlanId, "planId");
                break;
            case "moderation-reports":
                ValidateStatus(query.Status, ReportWorkflowStatus.Pending, ReportWorkflowStatus.ClosedByManager, "trạng thái report");
                ValidateStatus(query.Severity, 0, 2, "mức độ nghiêm trọng");
                RejectFilter(query.ModerationStatus, "moderationStatus");
                RejectFilter(query.Role, "role");
                RejectFilter(query.PlanId, "planId");
                break;
            case "subscriptions":
                ValidateStatus(query.Status, (int)UserSubscriptionStatus.Inactive, (int)UserSubscriptionStatus.Cancelled, "trạng thái subscription");
                RejectFilter(query.Severity, "severity");
                RejectFilter(query.ModerationStatus, "moderationStatus");
                RejectFilter(query.Role, "role");
                break;
        }
    }

    private static ManagerBusinessReportFile CreateExcel(ManagerBusinessReportData data)
    {
        using var workbook = new XLWorkbook();
        var worksheet = workbook.Worksheets.Add(ToSheetName(data.ReportType));
        for (var column = 0; column < data.Headers.Count; column++)
            worksheet.Cell(1, column + 1).Value = data.Headers[column];

        for (var row = 0; row < data.Rows.Count; row++)
        {
            for (var column = 0; column < data.Rows[row].Count; column++)
                worksheet.Cell(row + 2, column + 1).Value = data.Rows[row][column];
        }

        var header = worksheet.Row(1);
        header.Style.Font.Bold = true;
        header.Style.Fill.BackgroundColor = XLColor.LightGray;
        worksheet.SheetView.FreezeRows(1);
        worksheet.Columns().AdjustToContents();

        using var stream = new MemoryStream();
        workbook.SaveAs(stream);
        return new ManagerBusinessReportFile(
            stream.ToArray(),
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            $"CareNest_{data.ReportType}_{DateTime.UtcNow:yyyyMMdd}.xlsx");
    }

    private static ManagerBusinessReportFile CreateCsv(ManagerBusinessReportData data)
    {
        var builder = new StringBuilder();
        AppendCsvRow(builder, data.Headers);
        foreach (var row in data.Rows)
            AppendCsvRow(builder, row);

        return new ManagerBusinessReportFile(
            new UTF8Encoding(encoderShouldEmitUTF8Identifier: true).GetBytes(builder.ToString()),
            "text/csv; charset=utf-8",
            $"CareNest_{data.ReportType}_{DateTime.UtcNow:yyyyMMdd}.csv");
    }

    private static void AppendCsvRow(StringBuilder builder, IEnumerable<string> values)
    {
        builder.AppendLine(string.Join(",", values.Select(value => $"\"{value.Replace("\"", "\"\"")}\"")));
    }

    private static string NormalizeReportType(string reportType) => reportType.Trim().ToLowerInvariant() switch
    {
        "users" => "users",
        "care-requests" => "care-requests",
        "contracts" => "contracts",
        "moderation-reports" => "moderation-reports",
        "subscriptions" => "subscriptions",
        _ => throw new ArgumentException("Loại báo cáo không hợp lệ. Dùng users, care-requests, contracts, moderation-reports hoặc subscriptions.")
    };

    private static string ToSheetName(string reportType) => reportType switch
    {
        "care-requests" => "Care Requests",
        "moderation-reports" => "Moderation Reports",
        _ => char.ToUpperInvariant(reportType[0]) + reportType[1..]
    };

    private static DateTime ToUtc(DateTime value) => value.Kind == DateTimeKind.Unspecified
        ? DateTime.SpecifyKind(value, DateTimeKind.Utc)
        : value.ToUniversalTime();

    private static void ValidateStatus(int? value, int min, int max, string fieldName)
    {
        if (value.HasValue && (value.Value < min || value.Value > max))
            throw new ArgumentException($"{fieldName} không hợp lệ.");
    }

    private static void RejectFilter<T>(T? value, string filterName) where T : struct
    {
        if (value.HasValue)
            throw new ArgumentException($"Bộ lọc {filterName} không áp dụng cho loại báo cáo này.");
    }

    private static void RejectFilter(string? value, string filterName)
    {
        if (!string.IsNullOrWhiteSpace(value))
            throw new ArgumentException($"Bộ lọc {filterName} không áp dụng cho loại báo cáo này.");
    }
}
