using System.Globalization;
using System.Text.Json;
using CareNest_Web.Models.Staff;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public sealed class StaffController(AuthSessionService auth, FamilyApiService api) : RolePageController(auth)
{
    private static readonly Dictionary<string, (string Title, string Path, StaffField[] Columns, StaffField[] Fields)> Modules =
        new(StringComparer.OrdinalIgnoreCase)
        {
            ["accounts"] = ("Tài khoản", "accounts",
                [new("Email", "Email"), new("FirstName", "Tên"), new("LastName", "Họ"), new("Roles", "Vai trò"), new("Status", "Trạng thái"), new("IsDeleted", "Đã vô hiệu hóa")],
                [new("Email", "Email", "email", true), new("Password", "Mật khẩu", "password", true), new("FirstName", "Tên", "text", true), new("LastName", "Họ", "text", true), new("PhoneNumber", "Số điện thoại"), new("Role", "Vai trò", "role", true)]),
            ["skills"] = ("Kỹ năng", "master-data/skills",
                [new("Name", "Tên"), new("Category", "Nhóm"), new("SortOrder", "Thứ tự"), new("IsActive", "Đang dùng")],
                [new("Name", "Tên kỹ năng", "text", true), new("Category", "Nhóm kỹ năng", "text", true), new("Description", "Mô tả", "textarea"), new("SortOrder", "Thứ tự", "number")]),
            ["templates"] = ("Mẫu hợp đồng", "master-data/contract-templates",
                [new("Name", "Tên"), new("Version", "Phiên bản"), new("IsActive", "Đang dùng"), new("ContractCount", "Hợp đồng")],
                [new("Name", "Tên mẫu", "text", true), new("Version", "Phiên bản", "text", true), new("Content", "Nội dung", "textarea", true)]),
            ["announcements"] = ("Thông báo hệ thống", "system-announcements",
                [new("Title", "Tiêu đề"), new("TargetType", "Đối tượng"), new("TargetRole", "Vai trò"), new("RecipientCount", "Người nhận"), new("IsArchived", "Đã lưu trữ")],
                [new("Title", "Tiêu đề", "text", true), new("Content", "Nội dung", "textarea", true), new("TargetType", "Đối tượng", "target", true), new("TargetRole", "Vai trò nhận", "role")]),
            ["audit-logs"] = ("Nhật ký hoạt động", "audit-logs",
                [new("CreatedAt", "Thời điểm"), new("ActorName", "Người thực hiện"), new("ActionLabel", "Hành động"), new("EntityType", "Đối tượng"), new("Summary", "Chi tiết")], []),
            ["plans"] = ("Gói dịch vụ", "subscription-plans",
                [new("Name", "Tên"), new("TargetRole", "Vai trò"), new("Price", "Giá"), new("DurationDays", "Số ngày"), new("SortOrder", "Thứ tự"), new("IsActive", "Đang dùng")],
                [new("Name", "Tên gói", "text", true), new("Description", "Mô tả", "textarea"), new("TargetRole", "Vai trò", "role", true), new("Price", "Giá", "decimal", true), new("DurationDays", "Số ngày", "number", true), new("Features", "Tính năng (mỗi dòng một mục)", "textarea"), new("MonthlyCareRequestLimit", "Giới hạn yêu cầu / tháng", "number"), new("MonthlyApplicationLimit", "Giới hạn ứng tuyển / tháng", "number"), new("ListingDurationDays", "Số ngày hiển thị", "number"), new("FeaturedBadge", "Huy hiệu nổi bật", "checkbox"), new("SearchPriority", "Ưu tiên tìm kiếm", "checkbox"), new("CanUseRecommendation", "Đề xuất thông minh", "checkbox"), new("IsActive", "Kích hoạt", "checkbox")])
        };

    private async Task<IActionResult?> Guard(string role, CancellationToken ct)
    {
        if (role is not ("Admin" or "Manager" or "FinanceStaff")) return NotFound();
        ViewData["StaffRole"] = role;
        return await CheckRoleAsync(role, ct);
    }

    private static bool Allowed(string role, string module) => Modules.ContainsKey(module) &&
        (role == "FinanceStaff" ? module.Equals("plans", StringComparison.OrdinalIgnoreCase) :
            !module.Equals("plans", StringComparison.OrdinalIgnoreCase) || role == "Manager");

    private static string ApiPath(string role, string module) =>
        $"api/{(role == "FinanceStaff" ? "finance" : role.ToLowerInvariant())}/{Modules[module].Path}";

    [HttpGet]
    public async Task<IActionResult> Index(string role = "Manager", CancellationToken cancellationToken = default)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        ViewData["Title"] = role == "Admin" ? "Tổng quan Admin" : role == "FinanceStaff" ? "Tổng quan FinanceStaff" : "Tổng quan Manager";
        if (role == "Admin") return View((JsonElement?)null);
        if (role == "FinanceStaff")
        {
            var finance = await api.SendAsync<JsonElement>(HttpMethod.Get, "api/finance/reports/summary", null, cancellationToken);
            ViewData["ApiError"] = finance.Success ? null : finance.Message;
            return View("FinanceIndex", finance.Success ? finance.Data : null);
        }
        var result = await api.SendAsync<JsonElement>(HttpMethod.Get, "manager/dashboard", null, cancellationToken);
        ViewData["ApiError"] = result.Success ? null : result.Message;
        return View(result.Success ? result.Data : null);
    }

    [HttpGet]
    public async Task<IActionResult> List(string role, string module, string? search, string? filter, int page = 1,
        CancellationToken cancellationToken = default)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (!Allowed(role, module)) return NotFound();
        ViewData["StaffModule"] = module;
        page = Math.Max(1, page);
        var path = ApiPath(role, module) + $"?page={page}&pageSize=20&search={Uri.EscapeDataString(search ?? "")}";
        if (!string.IsNullOrWhiteSpace(filter))
        {
            var key = module == "accounts" ? "role" : module == "audit-logs" ? "roleGroup" :
                module == "plans" ? "targetRole" : module == "announcements" ? "isArchived" : "isActive";
            path += $"&{key}={Uri.EscapeDataString(filter)}";
        }
        var result = await api.SendAsync<JsonElement>(HttpMethod.Get, path, null, cancellationToken);
        JsonElement? data = result.Success ? result.Data : null;
        var items = StaffPage.Property(data, "Items") is { ValueKind: JsonValueKind.Array } array
            ? array.EnumerateArray().ToArray() : [];
        var totalName = module is "skills" or "templates" or "plans" ? "Total" : "TotalCount";
        var total = int.TryParse(StaffPage.Display(data, totalName), out var parsed) ? parsed : 0;
        return View(new StaffPage { Role = role, Module = module, Title = Modules[module].Title,
            Error = result.Success ? null : result.Message, Items = items, Total = total, Page = page,
            Search = search, Filter = filter, Columns = Modules[module].Columns,
            CanCreate = module != "audit-logs" });
    }

    [HttpGet]
    public async Task<IActionResult> Detail(string role, string module, Guid id, CancellationToken cancellationToken)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (!Allowed(role, module)) return NotFound();
        ViewData["StaffModule"] = module;
        var result = await api.SendAsync<JsonElement>(HttpMethod.Get, $"{ApiPath(role, module)}/{id}", null, cancellationToken);
        if (result.StatusCode == 404) return NotFound();
        return View(new StaffPage { Role = role, Module = module, Title = Modules[module].Title,
            Error = result.Success ? null : result.Message, Item = result.Success ? result.Data : null,
            Fields = Modules[module].Fields, Columns = Modules[module].Columns,
            CanEdit = module != "audit-logs", CanChangeStatus = module is not ("accounts" or "audit-logs") });
    }

    [HttpGet]
    public async Task<IActionResult> Edit(string role, string module, Guid? id, CancellationToken cancellationToken)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (!Allowed(role, module) || module == "audit-logs") return NotFound();
        ViewData["StaffModule"] = module;
        JsonElement? item = null;
        string? error = null;
        if (id.HasValue)
        {
            var result = await api.SendAsync<JsonElement>(HttpMethod.Get, $"{ApiPath(role, module)}/{id}", null, cancellationToken);
            if (result.StatusCode == 404) return NotFound();
            item = result.Success ? result.Data : null;
            error = result.Success ? null : result.Message;
        }
        IReadOnlyList<string> targetRoles = [];
        if (module == "announcements" && !id.HasValue)
        {
            var roleResult = await api.SendAsync<List<string>>(HttpMethod.Get,
                ApiPath(role, module) + "/target-roles", null, cancellationToken);
            targetRoles = roleResult.Data ?? [];
            if (!roleResult.Success) error = roleResult.Message;
        }
        return View(new StaffPage { Role = role, Module = module, Title = Modules[module].Title,
            Item = item, Error = error, Fields = Modules[module].Fields, TargetRoles = targetRoles });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Save(string role, string module, Guid? id, CancellationToken cancellationToken)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (!Allowed(role, module) || module == "audit-logs") return NotFound();
        var form = Request.Form;
        var body = BuildBody(module, form, id.HasValue);
        var result = await api.SendAsync<JsonElement>(id.HasValue ? HttpMethod.Put : HttpMethod.Post,
            ApiPath(role, module) + (id.HasValue ? $"/{id}" : ""), body, cancellationToken);
        if (!result.Success && module == "accounts" && !id.HasValue)
        {
            ViewData["StaffModule"] = module;
            return View("Edit", new StaffPage { Role = role, Module = module, Title = Modules[module].Title,
                Error = result.Message, Fields = Modules[module].Fields,
                FormValues = form.Where(x => !x.Key.Equals("Password", StringComparison.OrdinalIgnoreCase))
                    .ToDictionary(x => x.Key, x => x.Value.ToString(), StringComparer.OrdinalIgnoreCase) });
        }
        TempData["Notice"] = result.Success ? "Đã lưu thành công." : result.Message;
        if (!result.Success) return RedirectToAction(nameof(Edit), new { role, module, id });
        var newId = StaffPage.Display(result.Data, "Id");
        return Guid.TryParse(id?.ToString() ?? newId, out var savedId)
            ? RedirectToAction(nameof(Detail), new { role, module, id = savedId })
            : RedirectToAction(nameof(List), new { role, module });
    }

    private static object BuildBody(string module, IFormCollection form, bool editing)
    {
        string Get(string name) => form[name].ToString().Trim();
        int Int(string name) => int.TryParse(Get(name), out var value) ? value : 0;
        bool Bool(string name) => form.ContainsKey(name) && Get(name) is "on" or "true";
        return module switch
        {
            "accounts" when editing => new { Email = Get("Email"), FirstName = Get("FirstName"), LastName = Get("LastName"), PhoneNumber = Get("PhoneNumber") },
            "accounts" => new { Email = Get("Email"), Password = Get("Password"), FirstName = Get("FirstName"), LastName = Get("LastName"), PhoneNumber = Get("PhoneNumber"), Role = Get("AccountRole") },
            "skills" => new { Name = Get("Name"), Category = Get("Category"), Description = Get("Description"), SortOrder = Int("SortOrder") },
            "templates" => new { Name = Get("Name"), Version = Get("Version"), Content = Get("Content") },
            "announcements" when editing => new { Title = Get("Title"), Content = Get("Content") },
            "announcements" => new { Title = Get("Title"), Content = Get("Content"), TargetType = Get("TargetType"), TargetRole = Get("TargetType") == "Role" ? Get("TargetRole") : null },
            "plans" => new { Name = Get("Name"), Description = Get("Description"), TargetRole = Get("TargetRole"),
                Price = decimal.TryParse(Get("Price"), NumberStyles.Number, CultureInfo.InvariantCulture, out var price) ? price : 0,
                DurationDays = Int("DurationDays"), Features = Get("Features").Split('\n', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries),
                Benefits = new { MonthlyCareRequestLimit = Int("MonthlyCareRequestLimit"), MonthlyApplicationLimit = Int("MonthlyApplicationLimit"),
                    ListingDurationDays = Int("ListingDurationDays"), FeaturedBadge = Bool("FeaturedBadge"), SearchPriority = Bool("SearchPriority") },
                CanUseRecommendation = Bool("CanUseRecommendation"), IsActive = Bool("IsActive") },
            _ => new { }
        };
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Status(string role, string module, Guid id, bool enabled, string reason,
        CancellationToken cancellationToken)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (!Allowed(role, module) || module is "accounts" or "audit-logs") return NotFound();
        object body = module switch
        {
            "announcements" => new { IsArchived = !enabled, Reason = reason },
            "plans" => new { IsActive = enabled },
            _ => new { IsActive = enabled, Reason = reason }
        };
        var result = await api.SendAsync<object>(HttpMethod.Patch, $"{ApiPath(role, module)}/{id}/status", body, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã cập nhật trạng thái." : result.Message;
        return RedirectToAction(nameof(Detail), new { role, module, id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ChangeRole(string role, Guid id, string newRole, string reason, CancellationToken cancellationToken)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (role == "FinanceStaff") return NotFound();
        var result = await api.SendAsync<object>(HttpMethod.Patch, $"{ApiPath(role, "accounts")}/{id}/role",
            new { Role = newRole, Reason = reason }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã đổi vai trò." : result.Message;
        return RedirectToAction(nameof(Detail), new { role, module = "accounts", id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AccountStatus(string role, Guid id, int status, string reason, CancellationToken cancellationToken)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (role is not ("Admin" or "Manager")) return NotFound();
        if (status is not (1 or 2) || string.IsNullOrWhiteSpace(reason))
        {
            TempData["AccountStatusError"] = "Chọn trạng thái và nhập lý do thay đổi.";
            return RedirectToAction(nameof(Detail), new { role, module = "accounts", id });
        }
        var result = await api.SendAsync<object>(HttpMethod.Patch, $"{ApiPath(role, "accounts")}/{id}/status",
            new { Status = status, Reason = reason }, cancellationToken);
        if (result.Success)
            TempData["AccountStatusSuccess"] = "Đã cập nhật trạng thái tài khoản.";
        else
            TempData["AccountStatusError"] = result.StatusCode == 404
                ? "Backend đang chạy bản cũ, chưa có API đổi trạng thái. Hãy dừng, build và khởi động lại CareNest_API."
                : result.Message;
        return RedirectToAction(nameof(Detail), new { role, module = "accounts", id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AccountState(string role, Guid id, bool restore, CancellationToken cancellationToken)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (role == "FinanceStaff") return NotFound();
        var result = await api.SendAsync<object>(restore ? HttpMethod.Patch : HttpMethod.Delete,
            $"{ApiPath(role, "accounts")}/{id}" + (restore ? "/restore" : ""), null, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã cập nhật tài khoản." : result.Message;
        return RedirectToAction(nameof(Detail), new { role, module = "accounts", id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> PlanOrder(string role, Guid id, int sortOrder, CancellationToken cancellationToken)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (role is not ("Manager" or "FinanceStaff") || sortOrder < 0) return BadRequest();
        var result = await api.SendAsync<object>(HttpMethod.Patch, ApiPath(role, "plans") + "/display-order",
            new { Items = new[] { new { Id = id, SortOrder = sortOrder } } }, cancellationToken);
        TempData["Notice"] = result.Success ? "Đã cập nhật thứ tự hiển thị." : result.Message;
        return RedirectToAction(nameof(Detail), new { role, module = "plans", id });
    }

    [HttpGet]
    public async Task<IActionResult> Reports(string role, string? from, string? to, CancellationToken cancellationToken)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (role is not ("Manager" or "FinanceStaff")) return NotFound();
        ViewData["StaffModule"] = "reports";
        var query = DateQuery(from, to);
        JsonElement? businessData = null;
        if (role == "Manager")
        {
            var business = await api.SendAsync<JsonElement>(HttpMethod.Get, "api/manager/business-reports/summary" + query, null, cancellationToken);
            businessData = business.Success ? business.Data : null;
            ViewData["BusinessError"] = business.Success ? null : business.Message;
        }
        var finance = await api.SendAsync<JsonElement>(HttpMethod.Get, "api/finance/reports/summary" + query, null, cancellationToken);
        ViewData["FinanceError"] = finance.Success ? null : finance.Message;
        ViewData["From"] = from;
        ViewData["To"] = to;
        return View((businessData, finance.Success ? finance.Data : (JsonElement?)null));
    }

    [HttpGet]
    public async Task<IActionResult> Export(string role, string reportType, string? from, string? to,
        string format = "csv", CancellationToken cancellationToken = default)
    {
        if (await Guard(role, cancellationToken) is { } blocked) return blocked;
        if (role is not ("Manager" or "FinanceStaff")) return NotFound();
        var allowed = new[] { "users", "care-requests", "contracts", "moderation-reports", "subscriptions", "transactions" };
        if (!allowed.Contains(reportType) || format is not ("csv" or "xlsx")) return BadRequest();
        if (role == "FinanceStaff" && reportType != "transactions") return NotFound();
        var path = reportType == "transactions" ? "api/finance/reports/transactions/export" :
            $"api/manager/business-reports/{reportType}/export";
        var result = await api.DownloadAsync(path + DateQuery(from, to) + (string.IsNullOrEmpty(from) && string.IsNullOrEmpty(to) ? "?" : "&") + $"format={format}", cancellationToken);
        if (result.Content is null) { TempData["Notice"] = result.Message; return RedirectToAction(nameof(Reports), new { role, from, to }); }
        return File(result.Content, result.ContentType ?? "application/octet-stream", result.FileName ?? $"{reportType}.{format}");
    }

    private static string DateQuery(string? from, string? to)
    {
        var values = new List<string>();
        if (DateTime.TryParse(from, out var start)) values.Add($"fromDateUtc={Uri.EscapeDataString(start.ToString("O"))}");
        if (DateTime.TryParse(to, out var end)) values.Add($"toDateUtc={Uri.EscapeDataString(end.ToString("O"))}");
        return values.Count == 0 ? "" : "?" + string.Join("&", values);
    }
}
