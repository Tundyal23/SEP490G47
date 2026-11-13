using CareNest_Web.Models;

namespace CareNest_Web.Services;

public sealed class FamilyApiService(CareNestApiClient api, AuthSessionService auth)
{
    public async Task<(byte[]? Content, string? FileName, string? ContentType, string Message)> DownloadAsync(
        string path, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return (null, null, null, "Phiên đăng nhập đã hết hạn.");
        var result = await api.DownloadAsync(session, path, cancellationToken);
        if (result.StatusCode == 401)
        {
            var refreshed = await auth.RefreshAsync(session, cancellationToken);
            if (refreshed is not null) result = await api.DownloadAsync(refreshed, path, cancellationToken);
        }
        return (result.Content, result.FileName, result.ContentType,
            result.Content is null ? $"Không tải được báo cáo (HTTP {result.StatusCode})." : "");
    }
    public async Task<ApiResult<object>> ReportWithMediaAsync(string path, string reason, string? evidence,
        IReadOnlyList<IFormFile> files, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return new ApiResult<object> { StatusCode = 401, Message = "Phiên đăng nhập đã hết hạn." };
        var result = await api.ReportWithMediaAsync(session, path, reason, evidence, files, cancellationToken);
        if (result.StatusCode != 401) return result;
        session = await auth.RefreshAsync(session, cancellationToken);
        return session is null ? result : await api.ReportWithMediaAsync(session, path, reason, evidence, files, cancellationToken);
    }
    public async Task<ApiResult<object>> UploadCareTaskEvidenceAsync(Guid occurrenceId, IFormFile file,
        CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return new ApiResult<object> { StatusCode = 401, Message = "Phiên đăng nhập đã hết hạn." };
        var result = await api.UploadCareTaskEvidenceAsync(session, occurrenceId, file, cancellationToken);
        if (result.StatusCode != 401) return result;
        session = await auth.RefreshAsync(session, cancellationToken);
        return session is null ? result : await api.UploadCareTaskEvidenceAsync(session, occurrenceId, file, cancellationToken);
    }
    public async Task<(int StatusCode, byte[]? Content, string? FileName)> DownloadAgreementAsync(
        Guid contractId, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return (401, null, null);
        var result = await api.DownloadAgreementAsync(session, contractId, cancellationToken);
        if (result.StatusCode != 401) return result;
        session = await auth.RefreshAsync(session, cancellationToken);
        return session is null ? result : await api.DownloadAgreementAsync(session, contractId, cancellationToken);
    }
    public async Task<ApiResult<object>> UploadVerificationDocumentAsync(Guid requestId, IFormFile file,
        int documentType, DateTime? expiryDate, DateTime? issueDate, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return new ApiResult<object> { StatusCode = 401, Message = "Phiên đăng nhập đã hết hạn." };
        var result = await api.UploadVerificationDocumentAsync(session, requestId, file,
            documentType, expiryDate, issueDate, cancellationToken);
        if (result.StatusCode != 401) return result;
        session = await auth.RefreshAsync(session, cancellationToken);
        if (session is null) return result;
        return await api.UploadVerificationDocumentAsync(session, requestId, file,
            documentType, expiryDate, issueDate, cancellationToken);
    }

    public async Task<ApiResult<string>> UploadAvatarAsync(IFormFile file, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return new ApiResult<string> { StatusCode = 401, Message = "Phiên đăng nhập đã hết hạn." };
        var result = await api.UploadAvatarAsync(session, file, cancellationToken);
        if (result.StatusCode != 401) return result;
        session = await auth.RefreshAsync(session, cancellationToken);
        if (session is null) return result;
        var retried = await api.UploadAvatarAsync(session, file, cancellationToken);
        if (retried.StatusCode == 401) auth.Clear();
        return retried;
    }

    public async Task<ApiResult<T>> SendAsync<T>(HttpMethod method, string path, object? body,
        CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null)
            return new ApiResult<T> { StatusCode = StatusCodes.Status401Unauthorized,
                Message = "Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại." };

        var result = await api.SendAuthenticatedAsync<T>(method, path, body, session, cancellationToken);
        if (result.StatusCode != StatusCodes.Status401Unauthorized) return result;

        session = await auth.RefreshAsync(session, cancellationToken);
        if (session is null) return result;
        var retried = await api.SendAuthenticatedAsync<T>(method, path, body, session, cancellationToken);
        if (retried.StatusCode == StatusCodes.Status401Unauthorized) auth.Clear();
        return retried;
    }
}
