using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using CareNest_API.DTOs.Subcription;
using CareNest_API.Services;
using Microsoft.Extensions.Options;
namespace CareNest_API.Tests;

public class PayOsSignatureTests
{
    [Fact]
    public void GatewaySignatureMustMatchPaymentData()
    {
        const string checksum="test-only-checksum";
        var factory=Stub<IHttpClientFactory>.Create((m,a)=>new HttpClient());
        var options=Microsoft.Extensions.Options.Options.Create(new PayOsOptions{ClientId="test",ApiKey="test",ChecksumKey=checksum});
        var service=new PayOsService(factory,options);
        var request=new PayOsWebhookRequest{Success=true,Data=new(){OrderCode=123456789,Amount=123456,Code="00",Currency="VND",PaymentLinkId="test-link"}};
        var fields=JsonSerializer.SerializeToElement(request.Data).EnumerateObject().ToDictionary(p=>p.Name,p=>p.Value.ValueKind==JsonValueKind.String?p.Value.GetString()??"":p.Value.ValueKind==JsonValueKind.Number?p.Value.GetDecimal().ToString("0",CultureInfo.InvariantCulture):"");
        var payload=string.Join("&",fields.OrderBy(p=>p.Key,StringComparer.Ordinal).Select(p=>$"{p.Key}={p.Value}"));
        request.Signature=Convert.ToHexString(HMACSHA256.HashData(Encoding.UTF8.GetBytes(checksum),Encoding.UTF8.GetBytes(payload))).ToLowerInvariant();
        Assert.True(service.isWebhookValid(request));request.Data.Amount++;Assert.False(service.isWebhookValid(request));
        request.Signature="invalid-signature";Assert.False(service.isWebhookValid(request));
    }
}
