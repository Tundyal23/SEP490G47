using CareNest_API.DTOs.Admin;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;

namespace CareNest_API.Tests;

public sealed class ContractTemplateValidationTests
{
    private const string CompleteContent =
        "Hợp đồng giữa gia đình {{FamilyName}} và người chăm sóc {{CaregiverName}}, thời gian {{StartDate}} đến {{EndDate}}, mức lương {{Rate}}. Hai bên cam kết thực hiện lịch chăm sóc đã thỏa thuận.";

    [Fact]
    public void TemplateAcceptsGeneralTermsWithoutPlaceholdersButRejectsShortStub()
    {
        var error = ContractTemplateContentValidator.Validate("Hợp đồng chăm sóc dữ liệu mẫu số 12");

        Assert.NotNull(error);
        Assert.Contains("60 ký tự", error);
        Assert.Null(ContractTemplateContentValidator.Validate(
            "Hai bên thỏa thuận chăm sóc theo lịch và mức lương được xác nhận trong hợp đồng."));
        Assert.Null(ContractTemplateContentValidator.Validate(CompleteContent));
        Assert.True(ContractTemplateContentValidator.HasAllDataPlaceholders(CompleteContent.ToLowerInvariant()));
    }

    [Fact]
    public async Task AdminCannotCreateTemplateWithOnlySampleTitle()
    {
        var service = new AdminMasterDataService(null!, null!);

        var result = await service.CreateContractTemplateAsync(Guid.NewGuid(), new CreateContractTemplateMasterDataRequest
        {
            Name = "Mẫu thử", Version = "1", Content = "Hợp đồng chăm sóc dữ liệu mẫu số 12"
        });

        Assert.False(result.Success);
        Assert.Equal(400, result.StatusCode);
        Assert.Contains("60 ký tự", result.Message);
    }

    [Fact]
    public async Task AdminCannotActivateShortSampleTemplate()
    {
        var template = new ContractTemplate
        {
            Id = Guid.NewGuid(), IsActive = false, Content = "Hợp đồng chăm sóc dữ liệu mẫu số 12"
        };
        var repository = Proxy<IAdminMasterDataRepository>.Make((method, _) => method.Name switch
        {
            "GetContractTemplateByIdAsync" => Task.FromResult<ContractTemplate?>(template),
            _ => throw new Exception($"Unexpected repository call: {method.Name}")
        });
        var service = new AdminMasterDataService(repository, null!);

        var result = await service.UpdateContractTemplateStatusAsync(Guid.NewGuid(), template.Id,
            new UpdateMasterDataStatusRequest { IsActive = true, Reason = "Publish" });

        Assert.False(result.Success);
        Assert.Equal(400, result.StatusCode);
        Assert.False(template.IsActive);
        Assert.Contains("60 ký tự", result.Message);
    }

    [Fact]
    public async Task AdminCannotDeactivateTheCurrentTemplateWithoutReplacement()
    {
        var template = new ContractTemplate
        {
            Id = Guid.NewGuid(), IsActive = true, Content = CompleteContent
        };
        var repository = Proxy<IAdminMasterDataRepository>.Make((method, _) => method.Name switch
        {
            "GetContractTemplateByIdAsync" => Task.FromResult<ContractTemplate?>(template),
            _ => throw new Exception($"Unexpected repository call: {method.Name}")
        });
        var service = new AdminMasterDataService(repository, null!);

        var result = await service.UpdateContractTemplateStatusAsync(Guid.NewGuid(), template.Id,
            new UpdateMasterDataStatusRequest { IsActive = false, Reason = "Stop" });

        Assert.False(result.Success);
        Assert.Equal(409, result.StatusCode);
        Assert.True(template.IsActive);
    }
}
