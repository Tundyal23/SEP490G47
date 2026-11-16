using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using CareNest_API.Options;
using CareNest_API.Services.Interfaces;
using Microsoft.Extensions.Options;

namespace CareNest_API.Services;

public sealed class AzureOpenAIEmbeddingService(
    HttpClient httpClient,
    IOptions<AzureOpenAIOptions> options,
    ILogger<AzureOpenAIEmbeddingService> logger) : IEmbeddingService
{
    private readonly AzureOpenAIOptions _options = options.Value;

    public bool IsConfigured => _options.IsConfigured;

    public async Task<float[]?> CreateEmbeddingAsync(string input, CancellationToken cancellationToken = default)
    {
        if (!IsConfigured || string.IsNullOrWhiteSpace(input))
            return null;

        try
        {
            var endpoint = NormalizeEndpoint(_options.Endpoint!);
            var deployment = Uri.EscapeDataString(_options.EmbeddingDeploymentName);
            var requestUri = $"{endpoint}/openai/deployments/{deployment}/embeddings?api-version={Uri.EscapeDataString(_options.ApiVersion)}";

            using var request = new HttpRequestMessage(HttpMethod.Post, requestUri)
            {
                Content = new StringContent(JsonSerializer.Serialize(new { input }), Encoding.UTF8, "application/json")
            };
            request.Headers.Add("api-key", _options.ApiKey);
            request.Headers.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));

            using var response = await httpClient.SendAsync(request, cancellationToken);
            if (!response.IsSuccessStatusCode)
            {
                logger.LogWarning("Azure OpenAI embedding request failed with status {StatusCode}.", response.StatusCode);
                return null;
            }

            await using var content = await response.Content.ReadAsStreamAsync(cancellationToken);
            using var document = await JsonDocument.ParseAsync(content, cancellationToken: cancellationToken);
            var embedding = document.RootElement
                .GetProperty("data")[0]
                .GetProperty("embedding")
                .EnumerateArray()
                .Select(value => value.GetSingle())
                .ToArray();

            return embedding.Length == 0 ? null : embedding;
        }
        catch (Exception exception) when (exception is HttpRequestException or JsonException or InvalidOperationException)
        {
            logger.LogWarning(exception, "Azure OpenAI embedding request could not be completed.");
            return null;
        }
        catch (TaskCanceledException exception) when (!cancellationToken.IsCancellationRequested)
        {
            logger.LogWarning(exception, "Azure OpenAI embedding request timed out.");
            return null;
        }
    }

    private static string NormalizeEndpoint(string endpoint)
    {
        var normalized = endpoint.Trim().TrimEnd('/');
        var openAiPathIndex = normalized.IndexOf("/openai/", StringComparison.OrdinalIgnoreCase);
        return openAiPathIndex > 0 ? normalized[..openAiPathIndex] : normalized;
    }
}
