using CareNest_API.DTOs.Verification;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;

namespace CareNest_API.Tests;

public class CertificateVerificationFlowTests
{
    [Fact]
    public async Task NewCertificateAndVerificationDraftAreSavedTogether()
    {
        var userId = Guid.NewGuid();
        var profile = new CaregiverProfile { Id = Guid.NewGuid(), UserId = userId };
        CaregiverCertificate? addedCertificate = null;
        VerificationRequest? addedRequest = null;
        var saves = 0;
        var repository = Proxy<IVerificationRepository>.Make((method, args) => method.Name switch
        {
            "GetCaregiverProfileByUserIdAsync" => Task.FromResult<CaregiverProfile?>(profile),
            "HasOpenRequestAsync" => Task.FromResult(false),
            "AddCertificate" => CaptureCertificate((CaregiverCertificate)args![0]!),
            "AddRequest" => CaptureRequest((VerificationRequest)args![0]!),
            "SaveChangesAsync" => Save(),
            _ => throw new Exception(method.Name)
        });
        object? CaptureCertificate(CaregiverCertificate certificate) { addedCertificate = certificate; return null; }
        object? CaptureRequest(VerificationRequest request) { addedRequest = request; return null; }
        Task Save() { saves++; return Task.CompletedTask; }

        var service = new CaregiverVerificationService(repository, null!, null!);
        var response = await service.CreateCertificateDraftAsync(userId, new CreateCertificateVerificationRequest
        {
            Name = "Sơ cấp cứu",
            IssuingOrganization = "Hội Chữ thập đỏ",
            IssueDate = new DateOnly(2025, 1, 1),
            ExpiryDate = new DateOnly(2028, 1, 1)
        });

        Assert.NotNull(addedCertificate);
        Assert.NotNull(addedRequest);
        Assert.Equal(addedCertificate.Id, addedRequest.CaregiverCertificateId);
        Assert.Equal(VerificationStatus.NotSubmitted, (VerificationStatus)addedCertificate.VerificationStatus);
        Assert.Equal(CaregiverVerificationRequestStatus.NotSubmitted, (CaregiverVerificationRequestStatus)addedRequest.Status);
        Assert.Equal(addedRequest.Id, response.Id);
        Assert.Equal(1, saves);
    }

    [Fact]
    public async Task ModeratorCannotApproveCertificateWithoutUploadedDocument()
    {
        var request = new VerificationRequest
        {
            Id = Guid.NewGuid(),
            RequestType = (int)VerificationRequestType.Certificate,
            Status = (int)CaregiverVerificationRequestStatus.Pending,
            CaregiverCertificate = new CaregiverCertificate { Id = Guid.NewGuid() }
        };
        var repository = Proxy<IVerificationRepository>.Make((method, _) => method.Name switch
        {
            "GetRequestForModeratorAsync" => Task.FromResult<VerificationRequest?>(request),
            _ => throw new Exception(method.Name)
        });
        var service = new ModeratorVerificationService(repository, null!, null!, null!);

        await Assert.ThrowsAsync<InvalidOperationException>(() => service.ApproveAsync(Guid.NewGuid(), request.Id));
        Assert.Equal((int)CaregiverVerificationRequestStatus.Pending, request.Status);
    }

    [Fact]
    public async Task ResubmittingAnApprovedCertificateKeepsItsApprovalWhileUnderReview()
    {
        var userId = Guid.NewGuid();
        var profile = new CaregiverProfile
        {
            Id = Guid.NewGuid(), UserId = userId,
            User = new User { Id = userId, FirstName = "Test", LastName = "Caregiver" }
        };
        var certificate = new CaregiverCertificate
        {
            Id = Guid.NewGuid(), VerificationStatus = (int)VerificationStatus.Approved
        };
        var request = new VerificationRequest
        {
            Id = Guid.NewGuid(), CaregiverProfileId = profile.Id,
            RequestType = (int)VerificationRequestType.Certificate,
            Status = (int)CaregiverVerificationRequestStatus.NotSubmitted,
            CaregiverCertificate = certificate,
            VerificationDocuments = [new VerificationDocument
            {
                Id = Guid.NewGuid(), DocumentType = (int)VerificationDocumentType.Certificate
            }]
        };
        var repository = Proxy<IVerificationRepository>.Make((method, _) => method.Name switch
        {
            "GetCaregiverProfileByUserIdAsync" => Task.FromResult<CaregiverProfile?>(profile),
            "GetRequestForCaregiverAsync" => Task.FromResult<VerificationRequest?>(request),
            "SaveChangesAsync" => Task.CompletedTask,
            _ => throw new Exception(method.Name)
        });
        var notifications = Proxy<INotificationService>.Make((method, _) => method.Name switch
        {
            "createNotificationForModerators" => Task.CompletedTask,
            _ => throw new Exception(method.Name)
        });

        await new CaregiverVerificationService(repository, null!, notifications).SubmitAsync(userId, request.Id);

        Assert.Equal((int)CaregiverVerificationRequestStatus.Pending, request.Status);
        Assert.Equal((int)VerificationStatus.Approved, certificate.VerificationStatus);
    }
}
