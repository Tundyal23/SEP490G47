namespace CareNest_API.Services.Interfaces;

public interface IEmbeddingService
{
    bool IsConfigured { get; }
    Task<float[]?> CreateEmbeddingAsync(string input, CancellationToken cancellationToken = default);
}
