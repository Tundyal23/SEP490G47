using CareNest_API.Models;
using CareNest_API.Helpers;
using System.IdentityModel.Tokens.Jwt;
using System.Threading.Tasks;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Microsoft.IdentityModel.Tokens;

namespace CareNest_API.Services.Interfaces
{
    public interface IJwtService
    {
        (string Token, DateTime ExpiresAt, string JwtId) GenerateAccessToken(User user, List<string> roles);
        string GenerateRefreshToken();
        (Guid? UserId, string? JwtId) GetTokenClaims(string token);
    }
}
