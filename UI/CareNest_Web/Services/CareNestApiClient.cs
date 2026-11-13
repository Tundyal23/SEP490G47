using System.Diagnostics;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using CareNest_Web.Models;
using CareNest_Web.Models.Auth;

namespace CareNest_Web.Services;

public sealed class CareNestApiClient(HttpClient client)
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    public string BaseUrl => client.BaseAddress?.ToString().TrimEnd('/') ?? string.Empty;

    public async Task<(int StatusCode, string Json)> GetAddressJsonAsync(string path, CancellationToken cancellationToken)
    {
        try
        {
            using var response = await client.GetAsync(path, cancellationToken);
            return ((int)response.StatusCode, await response.Content.ReadAsStringAsync(cancellationToken));
        }
        catch (HttpRequestException)
        {
            return (503, "{\"success\":false,\"message\":\"Không kết nối được Backend API.\"}");
        }
        catch (TaskCanceledException) when (!cancellationToken.IsCancellationRequested)
        {
            return (504, "{\"success\":false,\"message\":\"Backend API phản hồi quá thời gian cho phép.\"}");
        }
    }

    public Task<ApiResult<object>> CheckDatabaseAsync(CancellationToken cancellationToken) =>
        SendAsync<object>(HttpMethod.Get, "health/db", null, null, cancellationToken);

    public Task<ApiResult<WebSession>> LoginAsync(LoginForm form, CancellationToken cancellationToken) =>
        SendAsync<WebSession>(HttpMethod.Post, "api/auth/login",
            new { form.Email, form.Password }, null, cancellationToken);

    public Task<ApiResult<T>> SendPublicAsync<T>(HttpMethod method, string path, object? body,
        CancellationToken cancellationToken) => SendAsync<T>(method, path, body, null, cancellationToken);

    public Task<ApiResult<WebSession>> RefreshAsync(WebSession session, CancellationToken cancellationToken) =>
        SendAsync<WebSession>(HttpMethod.Post, "api/auth/refresh",
            new { session.AccessToken, session.RefreshToken }, null, cancellationToken);

    public Task<ApiResult<object>> LogoutAsync(WebSession session, CancellationToken cancellationToken) =>
        SendAsync<object>(HttpMethod.Post, "api/auth/logout",
            new { session.RefreshToken }, null, cancellationToken);

    public async Task<(int StatusCode, byte[]? Content, string? FileName)> DownloadAgreementAsync(
        WebSession session, Guid contractId, CancellationToken cancellationToken)
    {
        try
        {
            using var request = new HttpRequestMessage(HttpMethod.Get, $"api/contracts/{contractId}/download");
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", session.AccessToken);
            using var response = await client.SendAsync(request, cancellationToken);
            if (!response.IsSuccessStatusCode) return ((int)response.StatusCode, null, null);
            var name = response.Content.Headers.ContentDisposition?.FileNameStar ??
                response.Content.Headers.ContentDisposition?.FileName?.Trim('"');
            return ((int)response.StatusCode, await response.Content.ReadAsByteArrayAsync(cancellationToken), name);
        }
        catch (HttpRequestException) { return (503, null, null); }
        catch (TaskCanceledException) when (!cancellationToken.IsCancellationRequested) { return (504, null, null); }
    }

    public Task<ApiResult<object>> GetProfileAsync(WebSession session, CancellationToken cancellationToken) =>
        SendAsync<object>(HttpMethod.Get, "api/profile", null, session.AccessToken, cancellationToken);

    public Task<ApiResult<T>> SendAuthenticatedAsync<T>(HttpMethod method, string path,
        object? body, WebSession session, CancellationToken cancellationToken) =>
        SendAsync<T>(method, path, body, session.AccessToken, cancellationToken);

    public async Task<(int StatusCode, byte[]? Content, string? FileName, string? ContentType)> DownloadAsync(
        WebSession session, string path, CancellationToken cancellationToken)
    {
        try
        {
            using var request = new HttpRequestMessage(HttpMethod.Get, path);
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", session.AccessToken);
            using var response = await client.SendAsync(request, cancellationToken);
            if (!response.IsSuccessStatusCode) return ((int)response.StatusCode, null, null, null);
            var fileName = response.Content.Headers.ContentDisposition?.FileNameStar ??
                response.Content.Headers.ContentDisposition?.FileName?.Trim('"');
            return ((int)response.StatusCode, await response.Content.ReadAsByteArrayAsync(cancellationToken),
                fileName, response.Content.Headers.ContentType?.ToString());
        }
        catch (HttpRequestException) { return (503, null, null, null); }
        catch (TaskCanceledException) when (!cancellationToken.IsCancellationRequested) { return (504, null, null, null); }
    }

    public Task<ApiResult<string>> UploadAvatarAsync(WebSession session, IFormFile file,
        CancellationToken cancellationToken) =>
        SendAsync<string>(HttpMethod.Post, "api/profile/upload-avatar", null,
            session.AccessToken, cancellationToken, file);

    public Task<ApiResult<object>> UploadVerificationDocumentAsync(WebSession session, Guid requestId,
        IFormFile file, int documentType, DateTime? expiryDate, DateTime? issueDate, CancellationToken cancellationToken)
    {
        var fields = new Dictionary<string, string> { ["documentType"] = documentType.ToString() };
        if (expiryDate.HasValue) fields["expiryDate"] = expiryDate.Value.ToString("yyyy-MM-dd");
        if (issueDate.HasValue) fields["issueDate"] = issueDate.Value.ToString("yyyy-MM-dd");
        return SendAsync<object>(HttpMethod.Post, $"api/caregiver-verifications/{requestId}/documents",
            null, session.AccessToken, cancellationToken, file, fields);
    }

    public Task<ApiResult<object>> UploadCareTaskEvidenceAsync(WebSession session, Guid occurrenceId,
        IFormFile file, CancellationToken cancellationToken) =>
        SendAsync<object>(HttpMethod.Post, $"api/care-tasks/occurrences/{occurrenceId}/evidences",
            null, session.AccessToken, cancellationToken, file);

    public Task<ApiResult<object>> ReportWithMediaAsync(WebSession session, string path, string reason,
        string? evidence, IReadOnlyList<IFormFile> files, CancellationToken cancellationToken) =>
        SendAsync<object>(HttpMethod.Post, path, null, session.AccessToken, cancellationToken,
            fields: new Dictionary<string, string> { ["reason"] = reason, ["evidence"] = evidence ?? string.Empty },
            files: files);

    private async Task<ApiResult<T>> SendAsync<T>(HttpMethod method, string path, object? body,
        string? accessToken, CancellationToken cancellationToken, IFormFile? file = null,
        IReadOnlyDictionary<string, string>? fields = null, IReadOnlyList<IFormFile>? files = null)
    {
        var watch = Stopwatch.StartNew();
        int? statusCode = null;
        try
        {
            using var request = new HttpRequestMessage(method, path);
            if (file is not null || files is not null)
            {
                var multipart = new MultipartFormDataContent();
                if (file is not null)
                {
                    var fileContent = new StreamContent(file.OpenReadStream());
                    if (!string.IsNullOrWhiteSpace(file.ContentType))
                        fileContent.Headers.ContentType = new System.Net.Http.Headers.MediaTypeHeaderValue(file.ContentType);
                    multipart.Add(fileContent, "file", file.FileName);
                }
                if (files is not null)
                    foreach (var item in files)
                    {
                        var content = new StreamContent(item.OpenReadStream());
                        if (!string.IsNullOrWhiteSpace(item.ContentType))
                            content.Headers.ContentType = new System.Net.Http.Headers.MediaTypeHeaderValue(item.ContentType);
                        multipart.Add(content, "files", item.FileName);
                    }
                if (fields is not null)
                    foreach (var field in fields) multipart.Add(new StringContent(field.Value), field.Key);
                request.Content = multipart;
            }
            else if (body is not null) request.Content = JsonContent.Create(body, options: JsonOptions);
            if (!string.IsNullOrWhiteSpace(accessToken))
                request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);

            using var response = await client.SendAsync(request, cancellationToken);
            statusCode = (int)response.StatusCode;
            var json = await response.Content.ReadAsStringAsync(cancellationToken);
            if (string.IsNullOrWhiteSpace(json))
                return new ApiResult<T> { StatusCode = (int)response.StatusCode,
                    Success = response.IsSuccessStatusCode, DurationMs = watch.ElapsedMilliseconds };

            using var document = JsonDocument.Parse(json);
            var root = document.RootElement;
            var hasSuccess = root.TryGetProperty("success", out var successElement);
            var success = response.IsSuccessStatusCode && (!hasSuccess || successElement.GetBoolean());
            T? data = default;
            if (success && root.TryGetProperty("data", out var dataElement))
                data = dataElement.Deserialize<T>(JsonOptions);

            var message = root.TryGetProperty("message", out var messageElement)
                ? messageElement.GetString() ?? string.Empty
                : root.TryGetProperty("title", out var titleElement)
                    ? titleElement.GetString() ?? string.Empty
                    : response.IsSuccessStatusCode ? string.Empty : $"API trả về HTTP {(int)response.StatusCode}.";
            if (!success && root.TryGetProperty("errors", out var errorsElement) &&
                errorsElement.ValueKind == JsonValueKind.Object)
            {
                var firstError = errorsElement.EnumerateObject().SelectMany(property =>
                    property.Value.ValueKind == JsonValueKind.Array
                        ? property.Value.EnumerateArray().Select(item => item.GetString() ?? string.Empty)
                        : []).FirstOrDefault(value => !string.IsNullOrWhiteSpace(value));
                if (firstError is not null) message = firstError;
            }
            return new ApiResult<T>
            {
                StatusCode = (int)response.StatusCode,
                Success = success,
                NeedsVerification = root.TryGetProperty("needsVerification", out var verification) && verification.GetBoolean(),
                Message = message,
                Data = data,
                DurationMs = watch.ElapsedMilliseconds
            };
        }
        catch (HttpRequestException)
        {
            return new ApiResult<T> { Message = "Không kết nối được Backend API.", DurationMs = watch.ElapsedMilliseconds };
        }
        catch (TaskCanceledException) when (!cancellationToken.IsCancellationRequested)
        {
            return new ApiResult<T> { Message = "Backend API phản hồi quá thời gian cho phép.", DurationMs = watch.ElapsedMilliseconds };
        }
        catch (JsonException)
        {
            return new ApiResult<T> { StatusCode = statusCode,
                Message = "Backend API trả dữ liệu không đúng định dạng JSON.", DurationMs = watch.ElapsedMilliseconds };
        }
    }
}
