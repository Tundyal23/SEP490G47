using CareNest_API.Data;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Services;

public static class JwtSessionValidation
{
    public static async Task ValidateAsync(TokenValidatedContext context)
    {
        var userIdValue = context.Principal?.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value
            ?? context.Principal?.FindFirst("sub")?.Value;
        if (!Guid.TryParse(userIdValue, out var userId))
        {
            context.Fail("Token không chứa người dùng hợp lệ.");
            return;
        }

        var db = context.HttpContext.RequestServices.GetRequiredService<CareNestDbContext>();
        var isActive = await db.Users.AsNoTracking().AnyAsync(user =>
            user.Id == userId &&
            !user.IsDeleted &&
            user.Status == 1 &&
            (!user.LockedUntilUtc.HasValue || user.LockedUntilUtc <= DateTime.UtcNow));
        if (!isActive)
        {
            context.Fail("Tài khoản không còn hoạt động.");
            return;
        }

        var jwtId = context.Principal?.FindFirst(System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Jti)?.Value
            ?? context.Principal?.FindFirst(System.Security.Claims.ClaimTypes.SerialNumber)?.Value;
        if (string.IsNullOrWhiteSpace(jwtId))
        {
            context.Fail("Token không chứa phiên đăng nhập hợp lệ.");
            return;
        }

        var isSessionActive = await db.RefreshTokens.AsNoTracking().AnyAsync(token =>
            token.UserId == userId &&
            token.JwtId == jwtId &&
            !token.IsDeleted &&
            !token.IsRevoked &&
            !token.IsUsed &&
            token.ExpiresAt >= DateTime.UtcNow);
        if (!isSessionActive)
            context.Fail("Phiên đăng nhập không còn hiệu lực.");
    }
}

