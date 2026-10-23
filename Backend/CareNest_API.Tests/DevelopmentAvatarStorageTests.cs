using CareNest_API.Options;
using CareNest_API.Services;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Options;
namespace CareNest_API.Tests;

public class DevelopmentAvatarStorageTests
{
    private static AzureBlobStorageService Unconfigured() => new(null, Microsoft.Extensions.Options.Options.Create(new AzureBlobOptions()));
    [Fact] public void ProfilesCanResolveExternalAndMissingAvatarsWithoutStorage()
    {
        Assert.Null(Unconfigured().CreateAvatarReadUrl(null));
        Assert.Equal("https://example.com/avatar.png", Unconfigured().CreateAvatarReadUrl("https://example.com/avatar.png"));
        Assert.Null(Unconfigured().CreateAvatarReadUrl("blob://avatars/saved.png"));
    }
    [Fact] public async Task UploadAndManagedDeletionFailExplicitlyWhenStorageIsMissing()
    {
        using var stream = new MemoryStream(new byte[]{137,80,78,71,13,10,26,10});
        var file = new FormFile(stream,0,stream.Length,"file","avatar.png") { Headers=new HeaderDictionary(),ContentType="image/png" };
        var upload=await Assert.ThrowsAsync<InvalidOperationException>(()=>Unconfigured().UploadAvatarAsync(Guid.NewGuid(),file));
        Assert.Contains("AzureBlob:ConnectionString",upload.Message);
        await Assert.ThrowsAsync<InvalidOperationException>(()=>Unconfigured().DeleteAvatarIfManagedAsync("blob://avatars/saved.png"));
    }
}

