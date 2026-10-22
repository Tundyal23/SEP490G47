using CareNest_API.Services;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Hosting;

namespace CareNest_API.Tests;

public class DevelopmentLocalAvatarTests
{
    private sealed class TestEnvironment : IWebHostEnvironment
    {
        public string EnvironmentName { get; set; } = Environments.Development;
        public string ApplicationName { get; set; } = "CareNest.Tests";
        public string ContentRootPath { get; set; } = Path.Combine(Path.GetTempPath(), "CareNestAvatarTests", Guid.NewGuid().ToString("N"));
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
        public string WebRootPath { get; set; } = null!;
        public IFileProvider WebRootFileProvider { get; set; } = new NullFileProvider();
    }

    [Fact]
    public async Task DevelopmentUploadKeepsBytesAndResolvesBackendUrl()
    {
        var environment = new TestEnvironment();
        var context = new DefaultHttpContext();
        context.Request.Scheme = "http";
        context.Request.Host = new HostString("localhost", 5006);
        var storage = new DevelopmentAvatarStorageService(environment, new HttpContextAccessor { HttpContext = context });
        byte[] bytes = [137, 80, 78, 71, 13, 10, 26, 10];
        using var stream = new MemoryStream(bytes);
        var file = new FormFile(stream, 0, bytes.Length, "file", "avatar.png") { Headers = new HeaderDictionary(), ContentType = "image/png" };
        var reference = await storage.UploadAvatarAsync(Guid.NewGuid(), file);
        var path = Path.Combine(environment.ContentRootPath, "wwwroot", reference.TrimStart('/').Replace('/', Path.DirectorySeparatorChar));
        Assert.Equal(bytes, await File.ReadAllBytesAsync(path));
        Assert.Equal("http://localhost:5006" + reference, storage.CreateAvatarReadUrl(reference));
        await storage.DeleteAvatarIfManagedAsync(reference);
        Assert.False(File.Exists(path));
    }

    [Fact]
    public void ProductionCannotInstantiateLocalStorage()
    {
        Assert.Throws<InvalidOperationException>(() => new DevelopmentAvatarStorageService(
            new TestEnvironment { EnvironmentName = Environments.Production }, new HttpContextAccessor()));
    }

    [Fact]
    public async Task InvalidImageDoesNotCreateUploadsAndBlobReferenceIsNotExposed()
    {
        var environment = new TestEnvironment();
        var storage = new DevelopmentAvatarStorageService(environment, new HttpContextAccessor());
        using var stream = new MemoryStream("not-an-image"u8.ToArray());
        var file = new FormFile(stream, 0, stream.Length, "file", "avatar.png") { Headers = new HeaderDictionary(), ContentType = "image/png" };
        await Assert.ThrowsAsync<InvalidOperationException>(() => storage.UploadAvatarAsync(Guid.NewGuid(), file));
        Assert.False(Directory.Exists(environment.ContentRootPath));
        Assert.Null(storage.CreateAvatarReadUrl("blob://avatars/private-file.png"));
        Assert.Equal("https://example.com/avatar.png", storage.CreateAvatarReadUrl("https://example.com/avatar.png"));
    }

    [Fact]
    public async Task DeletionDoesNotFollowTraversalOrArbitraryPaths()
    {
        var environment = new TestEnvironment();
        Directory.CreateDirectory(environment.ContentRootPath);
        var sentinel = Path.Combine(environment.ContentRootPath, "keep.txt");
        await File.WriteAllTextAsync(sentinel, "keep");
        var storage = new DevelopmentAvatarStorageService(environment, new HttpContextAccessor());
        await storage.DeleteAvatarIfManagedAsync("/uploads/avatars/../../../keep.txt");
        await storage.DeleteAvatarIfManagedAsync(sentinel);
        Assert.Equal("keep", await File.ReadAllTextAsync(sentinel));
    }
}
