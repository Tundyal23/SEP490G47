using CareNest_Web.Models;

namespace CareNest_Web.Services;

public sealed class FamilyApiService(CareNestApiClient api, AuthSessionService auth)
{
    public async Task<ApiResult<object>> UploadVerificationDocumentAsync(Guid requestId, IFormFile file,
        int documentType, DateTime? expiryDate, CancellationToken cancellationToken)
    {
        var session = await auth.GetValidAsync(cancellationToken);
        if (session is null) return new ApiResult<object> { StatusCode = 401, Message = "Phiên đăng nhập đã hết hạn." };
        var result = await api.UploadVerificationDocumentAsync(session, requestId, file,
            documentType, expiryDate, cancellationToken);
        if (result.StatusCode != 401) return result;
        session = await auth.RefreshAsync(session, cancellationToken);
        if (session is null) return result;
        return await api.UploadVerificationDocumentAsync(session, requestId, file,
            documentType, expiryDate, cancellationToken);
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
