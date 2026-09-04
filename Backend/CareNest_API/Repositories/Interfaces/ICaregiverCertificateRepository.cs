using CareNest_API.Models;

namespace CareNest_API.Repositories.Interfaces;
    public interface ICaregiverCertificateRepository
    {
    Task<List<CaregiverCertificate>> GetByCaregiverProfileIdAsync(Guid caregiverProfileId);
    void Add(CaregiverCertificate certificate);
    Task SaveChangesAsync();
}

