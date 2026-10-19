using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

[Route("Address")]
public sealed class AddressController(CareNestApiClient api) : Controller
{
    [HttpGet("LocationTree")]
    public async Task<IActionResult> LocationTree(CancellationToken cancellationToken)
    {
        var (status, json) = await api.GetAddressJsonAsync("api/address/location-tree", cancellationToken);
        return new ContentResult { StatusCode = status, ContentType = "application/json", Content = json };
    }

    [HttpGet("Suggest")]
    public async Task<IActionResult> Suggest([FromQuery] string? q, [FromQuery] int limit = 8,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(q) || q.Trim().Length < 2) return Content("[]", "application/json");
        var path = $"api/address/suggest?q={Uri.EscapeDataString(q.Trim())}&limit={Math.Clamp(limit, 1, 10)}";
        var (status, json) = await api.GetAddressJsonAsync(path, cancellationToken);
        return new ContentResult { StatusCode = status, ContentType = "application/json", Content = json };
    }
}
