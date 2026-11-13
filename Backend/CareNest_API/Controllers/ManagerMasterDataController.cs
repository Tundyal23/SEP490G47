using System.Security.Claims;
using CareNest_API.DTOs.Admin;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CareNest_API.Controllers;

[ApiController]
[Authorize(Roles = "Manager,Admin")]
[Route("api/manager/master-data")]
[Route("api/admin/master-data")]
public sealed class ManagerMasterDataController(IAdminMasterDataService service) : ControllerBase
{
    [HttpGet("skills")]
    public async Task<IActionResult> GetSkills([FromQuery] MasterDataListQuery query) =>
        Ok(new { success = true, data = await service.GetSkillsAsync(query) });

    [HttpGet("skills/{skillId:guid}")]
    public async Task<IActionResult> GetSkillById(Guid skillId)
    {
        var result = await service.GetSkillByIdAsync(skillId);
        return result == null
            ? NotFound(new { success = false, message = "Không tìm thấy kỹ năng." })
            : Ok(new { success = true, data = result });
    }

    [HttpPost("skills")]
    public async Task<IActionResult> CreateSkill([FromBody] CreateSkillMasterDataRequest request) =>
        await ToActionResult(service.CreateSkillAsync(GetCurrentUserId(), request));

    [HttpPut("skills/{skillId:guid}")]
    public async Task<IActionResult> UpdateSkill(Guid skillId, [FromBody] UpdateSkillMasterDataRequest request) =>
        await ToActionResult(service.UpdateSkillAsync(GetCurrentUserId(), skillId, request));

    [HttpPatch("skills/{skillId:guid}/status")]
    public async Task<IActionResult> UpdateSkillStatus(Guid skillId, [FromBody] UpdateMasterDataStatusRequest request) =>
        await ToActionResult(service.UpdateSkillStatusAsync(GetCurrentUserId(), skillId, request));

    [HttpGet("contract-templates")]
    public async Task<IActionResult> GetContractTemplates([FromQuery] MasterDataListQuery query) =>
        Ok(new { success = true, data = await service.GetContractTemplatesAsync(query) });

    [HttpGet("contract-templates/{templateId:guid}")]
    public async Task<IActionResult> GetContractTemplateById(Guid templateId)
    {
        var result = await service.GetContractTemplateByIdAsync(templateId);
        return result == null
            ? NotFound(new { success = false, message = "Không tìm thấy mẫu hợp đồng." })
            : Ok(new { success = true, data = result });
    }

    [HttpPost("contract-templates")]
    public async Task<IActionResult> CreateContractTemplate([FromBody] CreateContractTemplateMasterDataRequest request) =>
        await ToActionResult(service.CreateContractTemplateAsync(GetCurrentUserId(), request));

    [HttpPut("contract-templates/{templateId:guid}")]
    public async Task<IActionResult> UpdateContractTemplate(
        Guid templateId,
        [FromBody] UpdateContractTemplateMasterDataRequest request) =>
        await ToActionResult(service.UpdateContractTemplateAsync(GetCurrentUserId(), templateId, request));

    [HttpPatch("contract-templates/{templateId:guid}/status")]
    public async Task<IActionResult> UpdateContractTemplateStatus(
        Guid templateId,
        [FromBody] UpdateMasterDataStatusRequest request) =>
        await ToActionResult(service.UpdateContractTemplateStatusAsync(GetCurrentUserId(), templateId, request));

    private Guid GetCurrentUserId()
    {
        var value = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? User.FindFirstValue("sub");
        return Guid.TryParse(value, out var userId) ? userId : Guid.Empty;
    }

    private async Task<IActionResult> ToActionResult<T>(Task<(bool Success, int StatusCode, string Message, T? Data)> task)
        where T : class
    {
        var result = await task;
        return result.Success
            ? StatusCode(result.StatusCode, new { success = true, message = result.Message, data = result.Data })
            : StatusCode(result.StatusCode, new { success = false, message = result.Message });
    }
}
