using System.Reflection;
using CareNest_API.Models;
using CareNest_API.Options;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;

namespace CareNest_API.Tests;

public class VerificationOwnershipTests
{
    [Fact]
    public async Task MetadataWorksWithoutAzureAndNeverGeneratesDocumentLinks()
    {
        var userId = Guid.NewGuid();
        var profile = new CaregiverProfile { Id = Guid.NewGuid(), UserId = userId };
        var request = new VerificationRequest { Id = Guid.NewGuid(), CaregiverProfileId = profile.Id,
            VerificationDocuments = [new VerificationDocument { Id = Guid.NewGuid(), DocumentUrl = "blob://verification-documents/private", FileName = "private.pdf" }] };
        var repo = Proxy<IVerificationRepository>.Make((method, args) => method.Name switch
        {
            "GetCaregiverProfileByUserIdAsync" => Task.FromResult<CaregiverProfile?>(profile),
            "GetRequestForCaregiverAsync" => Task.FromResult<VerificationRequest?>(request),
            _ => throw new Exception(method.Name)
        });
        using var provider = new ServiceCollection().BuildServiceProvider();
        var storage = new VerificationDocumentStorageService(provider, Microsoft.Extensions.Options.Options.Create(new AzureBlobOptions()));
        var service = new CaregiverVerificationService(repo, storage, null!);
        var result = await service.GetDetailAsync(userId, request.Id);
        Assert.Null(Assert.Single(result.Documents).DocumentUrl);
        Assert.Equal("private.pdf", result.Documents[0].FileName);
        Assert.Null(storage.CreateReadUrl("https://legacy-public.example/document.pdf"));
    }

    [Fact]
    public async Task AnotherCaregiverCannotReadDetailOrDocument()
    {
        var current = Guid.NewGuid();
        var profile = new CaregiverProfile { Id = Guid.NewGuid(), UserId = current };
        var otherRequestId = Guid.NewGuid();
        var repo = Proxy<IVerificationRepository>.Make((method, args) =>
        {
            if (method.Name == "GetCaregiverProfileByUserIdAsync") {
                Assert.Equal(current, args![0]); return Task.FromResult<CaregiverProfile?>(profile);
            }
            Assert.Equal("GetRequestForCaregiverAsync", method.Name);
            Assert.Equal(otherRequestId, args![0]);
            Assert.Equal(profile.Id, args[1]);
            return Task.FromResult<VerificationRequest?>(null);
        });
        var storage = Proxy<IVerificationDocumentStorageService>.Make((_, _) => throw new Exception("Storage must not be accessed"));
        var service = new CaregiverVerificationService(repo, storage, null!);
        await Assert.ThrowsAsync<KeyNotFoundException>(() => service.GetDetailAsync(current, otherRequestId));
        await Assert.ThrowsAsync<KeyNotFoundException>(() => service.GetDocumentUrlAsync(current, otherRequestId, Guid.NewGuid()));
    }

    [Theory]
    [InlineData(-1, 1, 10)]
    [InlineData(4, 1, 10)]
    [InlineData(null, 0, 10)]
    [InlineData(null, 1, 101)]
    public async Task InvalidFilterOrPaginationIsRejected(int? status, int page, int size)
    {
        var service = new CaregiverVerificationService(null!, null!, null!);
        await Assert.ThrowsAsync<InvalidOperationException>(() => service.GetPageAsync(Guid.NewGuid(), status, page, size));
    }
}

public class Proxy<T> : DispatchProxy where T : class
{
    public Func<MethodInfo, object?[]?, object?> InvokeMethod = null!;
    public static T Make(Func<MethodInfo, object?[]?, object?> invoke) {
        var proxy = Create<T, Proxy<T>>(); ((Proxy<T>)(object)proxy).InvokeMethod = invoke; return proxy;
    }
    protected override object? Invoke(MethodInfo? method, object?[]? args) => InvokeMethod(method!, args);
}
