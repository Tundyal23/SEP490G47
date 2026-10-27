using System.Reflection;
using CareNest_API.Services;
using Microsoft.AspNetCore.Http;

namespace CareNest_API.Tests;

public class AvatarValidationTests
{
    private static string Validate(byte[] bytes, string filename, string mime, long? length = null)
    {
        using var stream = new MemoryStream(bytes);
        var file = new FormFile(stream, 0, length ?? bytes.Length, "file", filename) { Headers = new HeaderDictionary(), ContentType = mime };
        return (string)typeof(AzureBlobStorageService).GetMethod("ValidateAvatar", BindingFlags.NonPublic | BindingFlags.Static)!.Invoke(null, [file])!;
    }

    [Fact]
    public void WebPUsesItsOwnMimeAndMagicHeader()
    {
        var bytes = "RIFF0000WEBPVP8X00000000"u8.ToArray();
        Assert.Equal(".webp", Validate(bytes, "avatar.webp", "image/webp"));
        Assert.Throws<TargetInvocationException>(() => Validate(bytes, "avatar.webp", "image/png"));
        Assert.Throws<TargetInvocationException>(() => Validate("not-webp"u8.ToArray(), "avatar.webp", "image/webp"));
    }

    [Fact]
    public void ExistingPngAndJpegRemainSupported()
    {
        Assert.Equal(".png", Validate([137, 80, 78, 71, 13, 10, 26, 10], "avatar.png", "image/png"));
        Assert.Equal(".jpg", Validate([255, 216, 255, 0], "avatar.jpeg", "image/jpeg"));
    }

    [Fact]
    public void EmptyOversizedAndDisguisedFilesAreRejected()
    {
        Assert.Throws<TargetInvocationException>(() => Validate([], "avatar.png", "image/png"));
        Assert.Throws<TargetInvocationException>(() => Validate([255, 216, 255], "avatar.jpg", "image/jpeg", 5 * 1024 * 1024 + 1));
        Assert.Throws<TargetInvocationException>(() => Validate([255, 216, 255], "avatar.png", "image/png"));
    }
}
