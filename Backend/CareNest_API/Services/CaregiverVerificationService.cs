using CareNest_API.DTOs.Verification;
using CareNest_API.Enums;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Services;

public sealed class CaregiverVerificationService : ICaregiverVerificationService
{
    private static readonly VerificationDocumentType[] RequiredIdentityDocuments =
    [
        VerificationDocumentType.IdentityFront,
        VerificationDocumentType.IdentityBack,
        VerificationDocumentType.SelfieWithIdentity
    ];

    private readonly IVerificationRepository _verificationRepository;
    private readonly IVerificationDocumentStorageService _documentStorageService;
    private readonly INotificationService _notificationService;

    public CaregiverVerificationService(
        IVerificationRepository verificationRepository,
        IVerificationDocumentStorageService documentStorageService,
        INotificationService notificationService)
    {
        _verificationRepository = verificationRepository;
        _documentStorageService = documentStorageService;
        _notificationService = notificationService;
    }

    public async Task<CaregiverVerificationPage> GetPageAsync(Guid userId, int? status, int page, int pageSize)
    {
        if (page < 1 || pageSize < 1 || pageSize > 100 ||
            (status.HasValue && !Enum.IsDefined(typeof(CaregiverVerificationRequestStatus), status.Value)))
            throw new InvalidOperationException("Bộ lọc hoặc phân trang không hợp lệ.");
        var profile = await GetCaregiverProfileAsync(userId);
        var result = await _verificationRepository.GetCaregiverPageAsync(profile.Id, status, page, pageSize);
        return new(result.Items.Select(MapForOwner).ToList(), result.TotalCount, page, pageSize);
    }

    public async Task<VerificationRequestResponse> GetDetailAsync(Guid userId, Guid requestId)
    {
        var profile = await GetCaregiverProfileAsync(userId);
        var request = await _verificationRepository.GetRequestForCaregiverAsync(requestId, profile.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu xác minh.");
        return MapForOwner(request);
    }

    public async Task<string> GetDocumentUrlAsync(Guid userId, Guid requestId, Guid documentId)
    {
        var profile = await GetCaregiverProfileAsync(userId);
        var request = await _verificationRepository.GetRequestForCaregiverAsync(requestId, profile.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu xác minh.");
        var document = request.VerificationDocuments.FirstOrDefault(d => d.Id == documentId && !d.IsDeleted)
            ?? throw new KeyNotFoundException("Không tìm thấy tài liệu xác minh.");
        return _documentStorageService.CreateReadUrl(document.DocumentUrl)
            ?? throw new InvalidOperationException("Tài liệu không có liên kết lưu trữ riêng tư hợp lệ.");
    }

    public async Task<List<VerificationRequestResponse>> GetMyRequestsAsync(Guid caregiverUserId)
    {
        var profile = await GetCaregiverProfileAsync(caregiverUserId);
        var requests = await _verificationRepository.GetHistoryForCaregiverAsync(profile.Id);
        return requests.Select(MapForOwner).ToList();
    }

    public async Task<VerificationRequestResponse> CreateIdentityDraftAsync(Guid caregiverUserId)
    {
        var profile = await GetCaregiverProfileAsync(caregiverUserId);
        if (await _verificationRepository.HasOpenRequestAsync(profile.Id, (int)VerificationRequestType.Identity))
            throw new InvalidOperationException("Bạn đã có một yêu cầu xác minh danh tính đang soạn hoặc chờ duyệt.");

        var now = DateTime.UtcNow;
        var verificationRequest = new VerificationRequest
        {
            Id = Guid.NewGuid(),
            CaregiverProfileId = profile.Id,
            RequestType = (int)VerificationRequestType.Identity,
            Status = (int)CaregiverVerificationRequestStatus.NotSubmitted,
            CreatedAt = now,
            CreatedBy = caregiverUserId,
            IsDeleted = false
        };
        _verificationRepository.AddRequest(verificationRequest);
        await _verificationRepository.SaveChangesAsync();
        return MapForOwner(verificationRequest);
    }

    public async Task<VerificationRequestResponse> CreateHealthCertificateDraftAsync(Guid caregiverUserId)
    {
        var profile = await GetCaregiverProfileAsync(caregiverUserId);
        if (await _verificationRepository.HasOpenRequestAsync(profile.Id, (int)VerificationRequestType.HealthCertificate))
            throw new InvalidOperationException("Bạn đã có một yêu cầu xác minh giấy khám sức khỏe đang soạn hoặc chờ duyệt.");

        var now = DateTime.UtcNow;
        var verificationRequest = new VerificationRequest
        {
            Id = Guid.NewGuid(),
            CaregiverProfileId = profile.Id,
            RequestType = (int)VerificationRequestType.HealthCertificate,
            Status = (int)CaregiverVerificationRequestStatus.NotSubmitted,
            CreatedAt = now,
            CreatedBy = caregiverUserId,
            IsDeleted = false
        };
        _verificationRepository.AddRequest(verificationRequest);
        await _verificationRepository.SaveChangesAsync();
        return MapForOwner(verificationRequest);
    }

    public async Task<VerificationRequestResponse> CreateCertificateDraftAsync(Guid caregiverUserId, CreateCertificateVerificationRequest request)
    {
        var profile = await GetCaregiverProfileAsync(caregiverUserId);
        var now = DateTime.UtcNow;
        CaregiverCertificate certificate;
        if (request.CaregiverCertificateId is Guid certificateId)
        {
            certificate = await _verificationRepository.GetCertificateForCaregiverAsync(certificateId, profile.Id)
                ?? throw new KeyNotFoundException("Không tìm thấy chứng chỉ của bạn.");
        }
        else
        {
            var name = request.Name?.Trim();
            var organization = request.IssuingOrganization?.Trim();
            if (string.IsNullOrWhiteSpace(name) || name.Length > 200)
                throw new InvalidOperationException("Tên chứng chỉ phải có từ 1 đến 200 ký tự.");
            if (organization?.Length > 200)
                throw new InvalidOperationException("Tên đơn vị cấp không được quá 200 ký tự.");
            if (request.IssueDate > DateOnly.FromDateTime(now) ||
                (request.IssueDate.HasValue && request.ExpiryDate < request.IssueDate) ||
                request.ExpiryDate < DateOnly.FromDateTime(now))
                throw new InvalidOperationException("Ngày cấp hoặc ngày hết hạn chứng chỉ không hợp lệ.");

            certificate = new CaregiverCertificate
            {
                Id = Guid.NewGuid(),
                CaregiverProfileId = profile.Id,
                Name = name,
                IssuingOrganization = string.IsNullOrWhiteSpace(organization) ? null : organization,
                IssueDate = request.IssueDate,
                ExpiryDate = request.ExpiryDate,
                VerificationStatus = (int)VerificationStatus.NotSubmitted,
                CreatedAt = now,
                CreatedBy = caregiverUserId,
                IsDeleted = false
            };
            _verificationRepository.AddCertificate(certificate);
        }

        if (await _verificationRepository.HasOpenRequestAsync(profile.Id, (int)VerificationRequestType.Certificate, certificate.Id))
            throw new InvalidOperationException("Chứng chỉ này đã có yêu cầu xác minh đang soạn hoặc chờ duyệt.");

        var verificationRequest = new VerificationRequest
        {
            Id = Guid.NewGuid(),
            CaregiverProfileId = profile.Id,
            CaregiverCertificateId = certificate.Id,
            RequestType = (int)VerificationRequestType.Certificate,
            Status = (int)CaregiverVerificationRequestStatus.NotSubmitted,
            CreatedAt = now,
            CreatedBy = caregiverUserId,
            IsDeleted = false,
            CaregiverCertificate = certificate
        };
        _verificationRepository.AddRequest(verificationRequest);
        await _verificationRepository.SaveChangesAsync();
        return MapForOwner(verificationRequest);
    }

    public async Task<VerificationDocumentResponse> UploadDocumentAsync(
        Guid caregiverUserId,
        Guid requestId,
        UploadVerificationDocumentRequest request,
        CancellationToken cancellationToken)
    {
        var profile = await GetCaregiverProfileAsync(caregiverUserId);
        var verificationRequest = await _verificationRepository.GetRequestForCaregiverAsync(requestId, profile.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu xác minh.");

        if (verificationRequest.Status != (int)CaregiverVerificationRequestStatus.NotSubmitted)
            throw new InvalidOperationException("Chỉ có thể tải tài liệu khi yêu cầu đang ở trạng thái soạn thảo.");
        if (request.File == null)
            throw new InvalidOperationException("Vui lòng chọn tài liệu cần tải lên.");

        EnsureDocumentTypeMatchesRequest(verificationRequest.RequestType, request.DocumentType);
        DateTime? expiryDate = request.ExpiryDate;
        if (request.DocumentType == VerificationDocumentType.Certificate)
        {
            var certificate = verificationRequest.CaregiverCertificate
                ?? throw new InvalidOperationException("Yêu cầu xác minh chưa liên kết với chứng chỉ.");
            expiryDate = certificate.ExpiryDate?.ToDateTime(TimeOnly.MinValue);
            if (expiryDate < DateTime.UtcNow.Date)
                throw new InvalidOperationException("Chứng chỉ đã hết hạn. Vui lòng tạo chứng chỉ mới.");
        }
        if (request.DocumentType == VerificationDocumentType.HealthCertificate)
        {
            if (!request.IssueDate.HasValue)
                throw new InvalidOperationException("Vui lòng nhập ngày cấp giấy khám sức khỏe.");
            var issuedOn = request.IssueDate.Value.Date;
            var today = DateTime.UtcNow.Date;
            if (issuedOn > today || issuedOn < today.AddMonths(-12))
                throw new InvalidOperationException("Ngày cấp giấy khám sức khỏe phải trong 12 tháng gần nhất và không được ở tương lai.");
            expiryDate = issuedOn.AddMonths(12);
        }
        var stored = await _documentStorageService.UploadAsync(
            profile.Id, verificationRequest.Id, (int)request.DocumentType, request.File, cancellationToken);

        var previousDocument = verificationRequest.VerificationDocuments.FirstOrDefault(document =>
            !document.IsDeleted && document.DocumentType == (int)request.DocumentType);
        var now = DateTime.UtcNow;
        var document = new VerificationDocument
        {
            Id = Guid.NewGuid(),
            VerificationRequestId = verificationRequest.Id,
            DocumentType = (int)request.DocumentType,
            DocumentUrl = stored.Reference,
            FileName = stored.FileName,
            FileSize = stored.FileSize,
            ExpiryDate = request.DocumentType is VerificationDocumentType.Certificate or VerificationDocumentType.HealthCertificate
                ? expiryDate : null,
            CreatedAt = now,
            CreatedBy = caregiverUserId,
            IsDeleted = false
        };

        if (previousDocument != null)
        {
            previousDocument.IsDeleted = true;
            previousDocument.UpdatedAt = now;
            previousDocument.UpdatedBy = caregiverUserId;
            _verificationRepository.UpdateDocument(previousDocument);
        }

        _verificationRepository.AddDocument(document);
        try
        {
            await _verificationRepository.SaveChangesAsync();
        }
        catch
        {
            await _documentStorageService.DeleteIfManagedAsync(stored.Reference, cancellationToken);
            throw;
        }

        if (previousDocument != null)
            await DeleteDocumentBestEffortAsync(previousDocument.DocumentUrl, cancellationToken);

        return MapDocument(document);
    }

    public async Task SubmitAsync(Guid caregiverUserId, Guid requestId)
    {
        var profile = await GetCaregiverProfileAsync(caregiverUserId);
        var verificationRequest = await _verificationRepository.GetRequestForCaregiverAsync(requestId, profile.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu xác minh.");
        if (verificationRequest.Status != (int)CaregiverVerificationRequestStatus.NotSubmitted)
            throw new InvalidOperationException("Yêu cầu xác minh này không thể gửi duyệt.");

        EnsureRequiredDocuments(verificationRequest);
        var now = DateTime.UtcNow;
        verificationRequest.Status = (int)CaregiverVerificationRequestStatus.Pending;
        verificationRequest.UpdatedAt = now;
        verificationRequest.UpdatedBy = caregiverUserId;

        if (verificationRequest.RequestType == (int)VerificationRequestType.Identity)
        {
            if (profile.VerificationStatus != (int)VerificationStatus.Approved)
            {
                profile.VerificationStatus = (int)VerificationStatus.Pending;
                profile.UpdatedAt = now;
                profile.UpdatedBy = caregiverUserId;
            }
        }
        else if (verificationRequest.CaregiverCertificate != null)
        {
            if (verificationRequest.CaregiverCertificate.VerificationStatus != (int)VerificationStatus.Approved)
            {
                verificationRequest.CaregiverCertificate.VerificationStatus = (int)VerificationStatus.Pending;
                verificationRequest.CaregiverCertificate.UpdatedAt = now;
                verificationRequest.CaregiverCertificate.UpdatedBy = caregiverUserId;
            }
        }

        await _verificationRepository.SaveChangesAsync();
        await _notificationService.createNotificationForModerators(
            "Yêu cầu xác minh mới",
            $"{GetDisplayName(profile.User)} đã gửi yêu cầu xác minh {GetRequestTypeLabel(verificationRequest.RequestType)}.",
            NotificationTypes.VerificationRequestSubmitted,
            verificationRequest.Id,
            "VerificationRequest",
            caregiverUserId);
    }

    public async Task DeleteDocumentAsync(Guid caregiverUserId, Guid requestId, Guid documentId)
    {
        var profile = await GetCaregiverProfileAsync(caregiverUserId);
        var verificationRequest = await _verificationRepository.GetRequestForCaregiverAsync(requestId, profile.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu xác minh.");
        if (verificationRequest.Status != (int)CaregiverVerificationRequestStatus.NotSubmitted)
            throw new InvalidOperationException("Chỉ có thể xóa tài liệu trong yêu cầu đang soạn thảo.");

        var document = verificationRequest.VerificationDocuments.FirstOrDefault(item => item.Id == documentId && !item.IsDeleted)
            ?? throw new KeyNotFoundException("Không tìm thấy tài liệu xác minh.");
        document.IsDeleted = true;
        document.UpdatedAt = DateTime.UtcNow;
        document.UpdatedBy = caregiverUserId;
        _verificationRepository.UpdateDocument(document);
        await _verificationRepository.SaveChangesAsync();
        await DeleteDocumentBestEffortAsync(document.DocumentUrl, CancellationToken.None);
    }

    private async Task<CaregiverProfile> GetCaregiverProfileAsync(Guid caregiverUserId) =>
        await _verificationRepository.GetCaregiverProfileByUserIdAsync(caregiverUserId)
        ?? throw new UnauthorizedAccessException("Vui lòng hoàn tất hồ sơ Caregiver trước khi gửi xác minh.");

    private static void EnsureDocumentTypeMatchesRequest(int requestType, VerificationDocumentType documentType)
    {
        var expected = requestType switch
        {
            (int)VerificationRequestType.Identity => documentType is VerificationDocumentType.IdentityFront
                or VerificationDocumentType.IdentityBack or VerificationDocumentType.SelfieWithIdentity
                or VerificationDocumentType.FacePortrait,
            (int)VerificationRequestType.Certificate => documentType == VerificationDocumentType.Certificate,
            (int)VerificationRequestType.HealthCertificate => documentType == VerificationDocumentType.HealthCertificate,
            _ => false
        };
        if (!expected)
            throw new InvalidOperationException("Loại tài liệu không phù hợp với yêu cầu xác minh.");
    }

    private static void EnsureRequiredDocuments(VerificationRequest verificationRequest)
    {
        var activeTypes = verificationRequest.VerificationDocuments
            .Where(document => !document.IsDeleted)
            .Select(document => document.DocumentType)
            .ToHashSet();
        var required = verificationRequest.RequestType switch
        {
            (int)VerificationRequestType.Identity => RequiredIdentityDocuments.Select(type => (int)type),
            (int)VerificationRequestType.Certificate => [(int)VerificationDocumentType.Certificate],
            (int)VerificationRequestType.HealthCertificate => [(int)VerificationDocumentType.HealthCertificate],
            _ => throw new InvalidOperationException("Loại yêu cầu xác minh không hợp lệ.")
        };
        if (required.Any(type => !activeTypes.Contains(type)))
            throw new InvalidOperationException("Bạn chưa tải đủ tài liệu bắt buộc để gửi duyệt.");
        if (verificationRequest.RequestType == (int)VerificationRequestType.HealthCertificate &&
            !verificationRequest.VerificationDocuments.Any(document => !document.IsDeleted &&
                document.DocumentType == (int)VerificationDocumentType.HealthCertificate &&
                document.ExpiryDate >= DateTime.UtcNow.Date))
            throw new InvalidOperationException("Giấy khám sức khỏe đã hết hiệu lực. Vui lòng tải giấy mới.");
    }

    private async Task DeleteDocumentBestEffortAsync(string documentReference, CancellationToken cancellationToken)
    {
        try { await _documentStorageService.DeleteIfManagedAsync(documentReference, cancellationToken); }
        catch { /* Database state remains the source of truth; failed cleanup can be retried operationally. */ }
    }

    internal VerificationRequestResponse MapForOwner(VerificationRequest request) => new()
    {
        Id = request.Id,
        RequestType = (VerificationRequestType)request.RequestType,
        Status = (CaregiverVerificationRequestStatus)request.Status,
        CaregiverCertificateId = request.CaregiverCertificateId,
        CertificateName = request.CaregiverCertificate?.Name,
        ReviewerName = request.ReviewedByNavigation == null ? null : GetDisplayName(request.ReviewedByNavigation),
        RejectionReason = request.RejectionReason,
        CreatedAt = request.CreatedAt,
        ReviewedAt = request.ReviewedAt,
        Documents = request.VerificationDocuments
            .Where(document => !document.IsDeleted)
            .OrderBy(document => document.DocumentType)
            .Select(MapDocument)
            .ToList()
    };

    internal VerificationDocumentResponse MapDocument(VerificationDocument document) => new()
    {
        Id = document.Id,
        DocumentType = (VerificationDocumentType)document.DocumentType,
        FileName = document.FileName,
        FileSize = document.FileSize,
        ExpiryDate = document.ExpiryDate,
        DocumentUrl = null, // Metadata reads never resolve Azure or generate bearer links.
        CreatedAt = document.CreatedAt
    };

    private static string GetDisplayName(User user) =>
        $"{user.FirstName} {user.LastName}".Trim();

    private static string GetRequestTypeLabel(int requestType) => requestType switch
    {
        (int)VerificationRequestType.Identity => "danh tính",
        (int)VerificationRequestType.Certificate => "chứng chỉ",
        (int)VerificationRequestType.HealthCertificate => "giấy khám sức khỏe",
        _ => "hồ sơ"
    };
}
