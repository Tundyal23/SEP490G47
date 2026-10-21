using CareNest_API.Services;

namespace CareNest_API.Tests;

public sealed class ReportEvidenceCodecTests
{
    [Fact]
    public void ComposeAndParse_PreserveTextAndExtractManagedReferences()
    {
        var reference = $"blob://report-media/{Guid.NewGuid():N}/2026/10/{Guid.NewGuid():N}.png";
        var stored = ReportEvidenceCodec.Compose("Ảnh chụp màn hình", [reference]);

        var (text, references) = ReportEvidenceCodec.Parse(stored);

        Assert.Equal("Ảnh chụp màn hình", text);
        Assert.Equal([reference], references);
    }

    [Fact]
    public void Parse_LegacyTextReportHasNoMedia()
    {
        var (text, references) = ReportEvidenceCodec.Parse("Nội dung báo cáo cũ");
        Assert.Equal("Nội dung báo cáo cũ", text);
        Assert.Empty(references);
    }

    [Fact]
    public void Compose_RejectsOversizedEvidenceAndInjectedBlobReferences()
    {
        Assert.Throws<InvalidOperationException>(() => ReportEvidenceCodec.Compose(new string('a', 2001), []));
        Assert.Throws<InvalidOperationException>(() => ReportEvidenceCodec.Compose("blob://report-media/another-user/file.png", []));
    }
}
