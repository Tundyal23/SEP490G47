namespace CareNest_API.Services.Interfaces;
    public interface ICassoService
    {
    bool isWebhookAuthorized(string? secureToken);
    Task syncTransactions();
}

