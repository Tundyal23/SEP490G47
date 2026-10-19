using CareNest_Web.Services;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_Web.Controllers;

public abstract class FamilyPageController(AuthSessionService auth) : RolePageController(auth)
{
    protected Task<IActionResult?> CheckFamilyAccessAsync(CancellationToken cancellationToken) =>
        CheckRoleAsync("Family", cancellationToken);
}
