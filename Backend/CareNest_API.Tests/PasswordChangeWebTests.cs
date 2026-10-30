using System.Net;
using CareNest_Web.Models.Auth;
using CareNest_Web.Services;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ViewFeatures;

namespace CareNest_API.Tests;

public sealed class PasswordChangeWebTests
{
    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task SuccessfulChangeClearsCurrentWebSessionAndRedirectsToLoginOnlyOnSuccess(bool success)
    {
        var context = new DefaultHttpContext { Session = new MemorySession() };
        using var client = new HttpClient(new ResponseHandler(success)) { BaseAddress = new Uri("https://unused.test/") };
        var api = new CareNestApiClient(client);
        var auth = new AuthSessionService(new HttpContextAccessor { HttpContext = context }, api);
        auth.Save(new WebSession { AccessToken = "test-access", RefreshToken = "test-refresh", ExpiresAt = DateTimeOffset.UtcNow.AddHours(1) });
        var controller = new CareNest_Web.Controllers.AuthController(api, auth, new FamilyApiService(api, auth))
        {
            ControllerContext = new ControllerContext { HttpContext = context },
            TempData = new TempDataDictionary(context, new MemoryTempData())
        };
        var result = await controller.ChangePassword(new ChangePasswordForm
            { CurrentPassword = "OldPassword1!", NewPassword = "NewPassword2!" }, CancellationToken.None);
        if (success)
        {
            Assert.Null(auth.Get());
            Assert.Equal("Login", Assert.IsType<RedirectToActionResult>(result).ActionName);
            Assert.Contains("đăng nhập lại", controller.TempData["Notice"]!.ToString());
        }
        else
        {
            Assert.NotNull(auth.Get());
            Assert.IsType<ViewResult>(result);
            Assert.False(controller.ModelState.IsValid);
        }
    }

    private sealed class ResponseHandler(bool success) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            Assert.Equal("/api/auth/change-password", request.RequestUri!.AbsolutePath);
            Assert.Equal("Bearer", request.Headers.Authorization!.Scheme);
            return Task.FromResult(new HttpResponseMessage(success ? HttpStatusCode.OK : HttpStatusCode.BadRequest)
                { Content = new StringContent(success ? "{\"success\":true}" : "{\"success\":false,\"message\":\"Rejected\"}") });
        }
    }

    private sealed class MemorySession : ISession
    {
        private readonly Dictionary<string, byte[]> _values = [];
        public bool IsAvailable => true;
        public string Id => "test-session";
        public IEnumerable<string> Keys => _values.Keys;
        public void Clear() => _values.Clear();
        public Task CommitAsync(CancellationToken cancellationToken = default) => Task.CompletedTask;
        public Task LoadAsync(CancellationToken cancellationToken = default) => Task.CompletedTask;
        public void Remove(string key) => _values.Remove(key);
        public void Set(string key, byte[] value) => _values[key] = value;
        public bool TryGetValue(string key, out byte[] value) => _values.TryGetValue(key, out value!);
    }

    private sealed class MemoryTempData : ITempDataProvider
    {
        public IDictionary<string, object> LoadTempData(HttpContext context) => new Dictionary<string, object>();
        public void SaveTempData(HttpContext context, IDictionary<string, object> values) { }
    }
}
