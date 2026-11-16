using System.Text;
using CareNest_API.DTOs.Finance;
using CareNest_API.Helpers;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using ClosedXML.Excel;

namespace CareNest_API.Services;

public sealed class FinanceReportService(
    IFinanceReportRepository repository,
    IAuditLogService auditLogService) : IFinanceReportService
{
    public async Task<FinanceReportSummary> GetSummaryAsync(FinanceReportQuery query)
    {
        NormalizeAndValidate(query, requireFormat: false);
        return await repository.GetSummaryAsync(query);
    }

    public async Task<FinanceDashboardData> GetDashboardAsync(FinanceReportQuery query)
    {
        NormalizeAndValidate(query, requireFormat: false);
        return await repository.GetDashboardAsync(query);
    }

    public async Task<FinanceTransactionPage> GetTransactionsAsync(FinanceTransactionQuery query)
    {
        NormalizeAndValidate(query, requireFormat: false);
        query.Page = Math.Max(query.Page, 1);
        query.PageSize = Math.Clamp(query.PageSize, 5, 50);
        return await repository.GetTransactionsAsync(query);
    }

    public async Task<FinanceReportFile> ExportTransactionsAsync(Guid actorUserId, FinanceReportQuery query)
    {
        NormalizeAndValidate(query, requireFormat: true);
        var data = await repository.GetTransactionReportAsync(query);
        var file = query.Format == "csv" ? CreateCsv(data) : CreateExcel(data);

        auditLogService.Record(actorUserId, "Finance.Report.Exported", "FinanceReport", Guid.NewGuid(), newValue: new
        {
            query.FromDateUtc,
            query.ToDateUtc,
            query.PlanId,
            query.PaymentProvider,
            query.Status,
            query.Search,
            query.Format,
            rowCount = data.Rows.Count
        });
        await repository.SaveChangesAsync();
        return file;
    }

    private static void NormalizeAndValidate(FinanceReportQuery query, bool requireFormat)
    {
        var nowUtc = DateTime.UtcNow;
        query.ToDateUtc = query.ToDateUtc.HasValue ? ToUtc(query.ToDateUtc.Value) : nowUtc;
        query.FromDateUtc = query.FromDateUtc.HasValue ? ToUtc(query.FromDateUtc.Value) : query.ToDateUtc.Value.AddDays(-30);
        if (query.FromDateUtc > query.ToDateUtc)
            throw new ArgumentException("Từ ngày phải nhỏ hơn hoặc bằng đến ngày.");
        if (query.ToDateUtc.Value - query.FromDateUtc.Value > TimeSpan.FromDays(365))
            throw new ArgumentException("Khoảng thời gian báo cáo không được vượt quá 365 ngày.");
        if (query.PaymentProvider.HasValue && query.PaymentProvider.Value is < 0 or > 2)
            throw new ArgumentException("Nguồn thanh toán không hợp lệ.");
        if (query.Status.HasValue && query.Status.Value is not (1 or 2 or 3 or 5))
            throw new ArgumentException("Trạng thái giao dịch không hợp lệ.");
        if (query.Search?.Length > 100)
            throw new ArgumentException("Từ khóa tìm kiếm không được vượt quá 100 ký tự.");

        if (!requireFormat)
            return;

        query.Format = string.IsNullOrWhiteSpace(query.Format) ? "xlsx" : query.Format.Trim().ToLowerInvariant();
        if (query.Format is not ("xlsx" or "csv"))
            throw new ArgumentException("Định dạng xuất không hợp lệ. Dùng xlsx hoặc csv.");
    }

    private static FinanceReportFile CreateExcel(FinanceReportData data)
    {
        using var workbook = new XLWorkbook();
        var worksheet = workbook.Worksheets.Add("Transactions");
        for (var column = 0; column < data.Headers.Count; column++)
            worksheet.Cell(1, column + 1).Value = data.Headers[column];
        for (var row = 0; row < data.Rows.Count; row++)
            for (var column = 0; column < data.Rows[row].Count; column++)
                worksheet.Cell(row + 2, column + 1).Value = data.Rows[row][column];
        worksheet.Row(1).Style.Font.Bold = true;
        worksheet.Row(1).Style.Fill.BackgroundColor = XLColor.LightGray;
        worksheet.SheetView.FreezeRows(1);
        worksheet.Columns().AdjustToContents();
        using var stream = new MemoryStream();
        workbook.SaveAs(stream);
        return new FinanceReportFile(stream.ToArray(), "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", $"CareNest_Finance_{DateTime.UtcNow:yyyyMMdd}.xlsx");
    }

    private static FinanceReportFile CreateCsv(FinanceReportData data)
    {
        var builder = new StringBuilder();
        AppendCsvRow(builder, data.Headers);
        foreach (var row in data.Rows)
            AppendCsvRow(builder, row);
        return new FinanceReportFile(new UTF8Encoding(true).GetBytes(builder.ToString()), "text/csv; charset=utf-8", $"CareNest_Finance_{DateTime.UtcNow:yyyyMMdd}.csv");
    }

    private static void AppendCsvRow(StringBuilder builder, IEnumerable<string> values) =>
        builder.AppendLine(string.Join(",", values.Select(value => $"\"{value.Replace("\"", "\"\"")}\"")));

    private static DateTime ToUtc(DateTime value) => value.Kind == DateTimeKind.Unspecified ? DateTime.SpecifyKind(value, DateTimeKind.Utc) : value.ToUniversalTime();
}
