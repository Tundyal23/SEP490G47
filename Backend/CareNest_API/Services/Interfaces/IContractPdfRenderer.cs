using CareNest_API.Models;

namespace CareNest_API.Services.Interfaces;

public interface IContractPdfRenderer
{
    (byte[] Content, string FileName) Generate(Contract contract);
}
