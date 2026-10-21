using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Configuration;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Text;

namespace CareNest_API.Tests;

public sealed class JwtServiceTests
{
    [Fact]
    public void GetTokenClaims_ReadsSubjectAndJwtIdFromANewlyGeneratedToken()
    {
        var configuration = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
        {
            ["Jwt:Key"] = "CareNest_Test_Key_That_Is_Long_Enough_For_HmacSha256_2026",
            ["Jwt:Issuer"] = "CareNestTests",
            ["Jwt:Audience"] = "CareNestTestUsers",
            ["Jwt:AccessTokenMinutes"] = "30"
        }).Build();
        var service = new JwtService(configuration, new TestConfigurationProvider());
        var userId = Guid.NewGuid();

        var (token, _, jwtId) = service.GenerateAccessToken(new User
        {
            Id = userId,
            Email = "tester@carenest.local",
            AuthProvider = (int)AuthProvider.Email
        }, ["Caregiver"]);

        var validationException = Record.Exception(() => new JwtSecurityTokenHandler().ValidateToken(token,
            new TokenValidationParameters
            {
                ValidateIssuerSigningKey = true,
                IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(configuration["Jwt:Key"]!)),
                ValidateIssuer = true,
                ValidIssuer = configuration["Jwt:Issuer"],
                ValidateAudience = true,
                ValidAudience = configuration["Jwt:Audience"],
                ValidateLifetime = true
            }, out _));
        Assert.Null(validationException);

        var (parsedUserId, parsedJwtId) = service.GetTokenClaims(token);

        Assert.Equal(userId, parsedUserId);
        Assert.Equal(jwtId, parsedJwtId);
    }

    private sealed class TestConfigurationProvider : ISystemConfigurationProvider
    {
        public int GetInt(string key, int fallback) => fallback;
        public bool GetBool(string key, bool fallback) => fallback;
        public string GetString(string key, string fallback) => fallback;
        public void Set(string key, string value) => throw new NotSupportedException();
        public Task RefreshAsync(CancellationToken cancellationToken = default) => Task.CompletedTask;
    }
}
