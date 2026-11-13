using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;
using ClosedXML.Excel;

namespace CareNest_API.Services;

public sealed class ExportService : IExportService
{
    private readonly IExportRepository _repository;

    public ExportService(IExportRepository repository) => _repository = repository;

    public async Task<byte[]> ExportSystemDataToExcelAsync()
    {
        using var workbook = new XLWorkbook();
        var summary = await _repository.GetSummaryAsync(DateTime.UtcNow);
        AddSummarySheet(workbook, summary);
        AddUsersSheet(workbook, await _repository.GetUsersAsync());
        AddCareRequestsSheet(workbook, await _repository.GetCareRequestsAsync());
        AddApplicationsSheet(workbook, await _repository.GetCareApplicationsAsync());
        AddBookingsSheet(workbook, await _repository.GetBookingsAsync());
        AddTransactionsSheet(workbook, await _repository.GetTransactionsAsync());
        AddSubscriptionsSheet(workbook, await _repository.GetSubscriptionsAsync());
        AddReportsSheet(workbook, await _repository.GetReportsAsync());

        using var stream = new MemoryStream();
        workbook.SaveAs(stream);
        return stream.ToArray();
    }

    private static void AddSummarySheet(XLWorkbook workbook, (decimal TotalRevenue, decimal CurrentMonthRevenue,
        int TotalSubscriptions, int CurrentMonthSubscriptions, int TotalCareRequests, int TotalApplications, int TotalBookings) summary)
    {
        var sheet = workbook.Worksheets.Add("Summary");
        sheet.Cell(1, 1).Value = "Metric";
        sheet.Cell(1, 2).Value = "Value";
        var rows = new (string Label, object Value)[]
        {
            ("Total revenue", summary.TotalRevenue), ("Current month revenue", summary.CurrentMonthRevenue),
            ("Total subscriptions", summary.TotalSubscriptions), ("Current month subscriptions", summary.CurrentMonthSubscriptions),
            ("Total care requests", summary.TotalCareRequests), ("Total applications", summary.TotalApplications),
            ("Total bookings", summary.TotalBookings)
        };
        for (var index = 0; index < rows.Length; index++) { sheet.Cell(index + 2, 1).Value = rows[index].Label; sheet.Cell(index + 2, 2).Value = rows[index].Value.ToString(); }
        FormatSheet(sheet);
    }

    private static void AddUsersSheet(XLWorkbook workbook, IEnumerable<Models.User> users)
    {
        var sheet = workbook.Worksheets.Add("Users");
        SetHeaders(sheet, "ID", "Full name", "Email", "Phone", "Status", "Roles", "Created at");
        var row = 2;
        foreach (var user in users)
        {
            SetRow(sheet, row++, user.Id, FullName(user.FirstName, user.LastName), user.Email, user.PhoneNumber,
                user.Status, string.Join(", ", user.UserRoles.Where(role => !role.IsDeleted).Select(role => role.Role.Name)), user.CreatedAt);
        }
        FormatSheet(sheet);
    }

    private static void AddCareRequestsSheet(XLWorkbook workbook, IEnumerable<Models.CareRequest> requests)
    {
        var sheet = workbook.Worksheets.Add("CareRequests");
        SetHeaders(sheet, "ID", "Title", "Family", "City", "District", "Status", "Moderation", "Applications", "Created at");
        var row = 2;
        foreach (var request in requests)
            SetRow(sheet, row++, request.Id, request.Title, FullName(request.FamilyProfile.User.FirstName, request.FamilyProfile.User.LastName),
                request.City, request.District, request.Status, request.ModerationStatus, request.CareApplications.Count(application => !application.IsDeleted), request.CreatedAt);
        FormatSheet(sheet);
    }

    private static void AddApplicationsSheet(XLWorkbook workbook, IEnumerable<Models.CareApplication> applications)
    {
        var sheet = workbook.Worksheets.Add("CareApplications");
        SetHeaders(sheet, "ID", "Care request", "Caregiver", "Status", "Applied at", "Reviewed at", "Rejection reason");
        var row = 2;
        foreach (var application in applications)
            SetRow(sheet, row++, application.Id, application.CareRequest.Title,
                FullName(application.CaregiverProfile.User.FirstName, application.CaregiverProfile.User.LastName), application.Status,
                application.CreatedAt, application.ReviewedAt, application.RejectionReason);
        FormatSheet(sheet);
    }

    private static void AddBookingsSheet(XLWorkbook workbook, IEnumerable<Models.BookingRecord> bookings)
    {
        var sheet = workbook.Worksheets.Add("Bookings");
        SetHeaders(sheet, "ID", "Care request", "Family", "Caregiver", "Start date", "End date", "Status", "Created at");
        var row = 2;
        foreach (var booking in bookings)
            SetRow(sheet, row++, booking.Id, booking.CareApplication.CareRequest.Title,
                FullName(booking.FamilyProfile.User.FirstName, booking.FamilyProfile.User.LastName),
                FullName(booking.CaregiverProfile.User.FirstName, booking.CaregiverProfile.User.LastName),
                booking.StartDate, booking.EndDate, booking.Status, booking.CreatedAt);
        FormatSheet(sheet);
    }

    private static void AddTransactionsSheet(XLWorkbook workbook, IEnumerable<Models.Transaction> transactions)
    {
        var sheet = workbook.Worksheets.Add("Transactions");
        SetHeaders(sheet, "ID", "User email", "Amount", "Type", "Status", "Description", "Created at");
        var row = 2;
        foreach (var transaction in transactions)
            SetRow(sheet, row++, transaction.Id, transaction.User.Email, transaction.Amount, transaction.Type, transaction.Status, transaction.Description, transaction.CreatedAt);
        FormatSheet(sheet);
    }

    private static void AddSubscriptionsSheet(XLWorkbook workbook, IEnumerable<Models.UserSubscription> subscriptions)
    {
        var sheet = workbook.Worksheets.Add("Subscriptions");
        SetHeaders(sheet, "ID", "User email", "Plan", "Start date", "End date", "Status");
        var row = 2;
        foreach (var subscription in subscriptions)
            SetRow(sheet, row++, subscription.Id, subscription.User.Email, subscription.SubscriptionPlan.Name, subscription.StartDate, subscription.EndDate, subscription.Status);
        FormatSheet(sheet);
    }

    private static void AddReportsSheet(XLWorkbook workbook, IEnumerable<Models.Report> reports)
    {
        var sheet = workbook.Worksheets.Add("Reports");
        SetHeaders(sheet, "ID", "Reporter", "Entity type", "Reason", "Status", "Handled by", "Created at");
        var row = 2;
        foreach (var report in reports)
            SetRow(sheet, row++, report.Id, report.ReporterUser.Email, report.ReportedEntityType, report.Reason,
                report.Status, report.HandledByNavigation?.Email, report.CreatedAt);
        FormatSheet(sheet);
    }

    private static void SetHeaders(IXLWorksheet sheet, params string[] headers)
    {
        for (var index = 0; index < headers.Length; index++) sheet.Cell(1, index + 1).Value = headers[index];
    }

    private static void SetRow(IXLWorksheet sheet, int row, params object?[] values)
    {
        for (var index = 0; index < values.Length; index++) sheet.Cell(row, index + 1).Value = values[index]?.ToString() ?? string.Empty;
    }

    private static void FormatSheet(IXLWorksheet sheet)
    {
        var header = sheet.Row(1);
        header.Style.Font.Bold = true;
        header.Style.Fill.BackgroundColor = XLColor.LightGray;
        sheet.SheetView.FreezeRows(1);
        sheet.Columns().AdjustToContents();
    }

    private static string FullName(string firstName, string lastName) => $"{firstName} {lastName}".Trim();
}
