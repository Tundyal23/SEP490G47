using CareNest_API.DTOs.Verification;
using CareNest_API.Enums;
using CareNest_API.Models;
using CareNest_API.Options;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;

namespace CareNest_API.Tests;

public class VerificationFacePortraitTests
{
    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task IdentityAcceptsOptionalPortraitAndReplacesOnlyThatDocument(bool replaceExisting)
    {
        var profile = new CaregiverProfile { Id = Guid.NewGuid(), UserId = Guid.NewGuid() };
        var identityDocument = new VerificationDocument { Id = Guid.NewGuid(), DocumentType = 1 };
        var previousFace = new VerificationDocument { Id = Guid.NewGuid(), DocumentType = 6, DocumentUrl = "blob://verification-documents/old-face" };
        var request = new VerificationRequest { Id = Guid.NewGuid(), CaregiverProfileId = profile.Id, RequestType = 1, Status = 0,
            VerificationDocuments = replaceExisting ? [identityDocument, previousFace] : [identityDocument] };
        VerificationDocument? saved = null;
        var repository = Proxy<IVerificationRepository>.Make((method, args) => method.Name switch
        {
            "GetCaregiverProfileByUserIdAsync" => Task.FromResult<CaregiverProfile?>(profile),
            "GetRequestForCaregiverAsync" => Task.FromResult<VerificationRequest?>(request),
            "AddDocument" => Save((VerificationDocument)args![0]!),
            "UpdateDocument" => null,
            "SaveChangesAsync" => Task.CompletedTask,
            _ => throw new Exception(method.Name)
        });
        object? Save(VerificationDocument document) { saved = document; return null; }
        var storage = Proxy<IVerificationDocumentStorageService>.Make((method, args) => {
            if (method.Name == "DeleteIfManagedAsync") return Task.CompletedTask;
            Assert.Equal("UploadAsync", method.Name);
            Assert.Equal(profile.Id, args![0]);
            Assert.Equal(request.Id, args[1]);
            Assert.Equal(6, args[2]);
            return Task.FromResult(new StoredVerificationDocument("blob://verification-documents/new-face", "face.png", 8));
        });
        var service = new CaregiverVerificationService(repository, storage, null!);
        using var stream = new MemoryStream([137, 80, 78, 71, 13, 10, 26, 10]);
        var result = await service.UploadDocumentAsync(profile.UserId, request.Id, new UploadVerificationDocumentRequest {
            DocumentType = VerificationDocumentType.FacePortrait,
            File = new FormFile(stream, 0, stream.Length, "file", "face.png")
        }, CancellationToken.None);
        Assert.Equal(VerificationDocumentType.FacePortrait, result.DocumentType);
        Assert.Null(result.DocumentUrl);
        Assert.NotNull(saved);
        Assert.Equal("blob://verification-documents/new-face", saved.DocumentUrl);
        Assert.Equal(profile.UserId, saved.CreatedBy);
        Assert.False(identityDocument.IsDeleted);
        Assert.Equal(replaceExisting, previousFace.IsDeleted);
    }

    [Theory]
    [InlineData(2)]
    [InlineData(3)]
    public async Task PortraitCannotBeAddedToOtherRequestTypes(int requestType)
    {
        var profile = new CaregiverProfile { Id = Guid.NewGuid() };
        var request = new VerificationRequest { RequestType = requestType, Status = 0 };
        var repository = Proxy<IVerificationRepository>.Make((method, _) => method.Name switch {
            "GetCaregiverProfileByUserIdAsync" => Task.FromResult<CaregiverProfile?>(profile),
            "GetRequestForCaregiverAsync" => Task.FromResult<VerificationRequest?>(request),
            _ => throw new Exception("No mutation expected")
        });
        var service = new CaregiverVerificationService(repository, null!, null!);
        await Assert.ThrowsAsync<InvalidOperationException>(() => service.UploadDocumentAsync(Guid.NewGuid(), Guid.NewGuid(),
            new UploadVerificationDocumentRequest { DocumentType = VerificationDocumentType.FacePortrait, File = new FormFile(Stream.Null, 0, 1, "file", "face.jpg") }, CancellationToken.None));
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task SubmitStillRequiresOnlyTheThreeExistingIdentityDocuments(bool withPortrait)
    {
        var profile = new CaregiverProfile { Id = Guid.NewGuid(), User = new User { FirstName = "Test", LastName = "Caregiver" } };
        var request = new VerificationRequest { RequestType = 1, Status = 0,
            VerificationDocuments = new[] { 1, 2, 3 }.Select(type => new VerificationDocument { DocumentType = type }).ToList() };
        if (withPortrait) request.VerificationDocuments.Add(new VerificationDocument { DocumentType = 6 });
        var repository = Proxy<IVerificationRepository>.Make((method, _) => method.Name switch {
            "GetCaregiverProfileByUserIdAsync" => Task.FromResult<CaregiverProfile?>(profile),
            "GetRequestForCaregiverAsync" => Task.FromResult<VerificationRequest?>(request),
            "SaveChangesAsync" => Task.CompletedTask,
            _ => throw new Exception(method.Name)
        });
        var notifications = Proxy<INotificationService>.Make((_, _) => Task.CompletedTask);
        var service = new CaregiverVerificationService(repository, null!, notifications);
        await service.SubmitAsync(Guid.NewGuid(), Guid.NewGuid());
        Assert.Equal((int)CaregiverVerificationRequestStatus.Pending, request.Status);
    }

    [Theory]
    [InlineData("face.pdf", 10)]
    [InlineData("face.jpg", 5242881)]
    [InlineData("face.png", 0)]
    [InlineData("face.jpg", 4)]
    public async Task PortraitRejectsPdfOversizedAndEmptyFilesBeforeAccessingAzure(string filename, long length)
    {
        using var provider = new ServiceCollection().BuildServiceProvider();
        var storage = new VerificationDocumentStorageService(provider, Microsoft.Extensions.Options.Options.Create(new AzureBlobOptions()));
        using var stream = new MemoryStream("%PDFfake"u8.ToArray());
        var file = new FormFile(stream, 0, length, "file", filename);
        var error = await Assert.ThrowsAsync<InvalidOperationException>(() => storage.UploadAsync(Guid.NewGuid(), Guid.NewGuid(), 6, file));
        Assert.DoesNotContain("BlobServiceClient", error.Message);
    }

    [Fact]
    public async Task PortraitDoesNotReplaceTheRequiredSelfieWithIdentity()
    {
        var request = new VerificationRequest { RequestType = 1, Status = 0,
            VerificationDocuments = new[] { 1, 2, 6 }.Select(type => new VerificationDocument { DocumentType = type }).ToList() };
        var repository = Proxy<IVerificationRepository>.Make((method, _) => method.Name switch {
            "GetCaregiverProfileByUserIdAsync" => Task.FromResult<CaregiverProfile?>(new CaregiverProfile()),
            "GetRequestForCaregiverAsync" => Task.FromResult<VerificationRequest?>(request),
            _ => throw new Exception("No mutation expected")
        });
        var service = new CaregiverVerificationService(repository, null!, null!);
        await Assert.ThrowsAsync<InvalidOperationException>(() => service.SubmitAsync(Guid.NewGuid(), Guid.NewGuid()));
        Assert.Equal(0, request.Status);
    }
}
