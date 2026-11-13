namespace CareNest_API.Services.Interfaces;

public interface IExportService
{
    Task<byte[]> ExportSystemDataToExcelAsync();
}
