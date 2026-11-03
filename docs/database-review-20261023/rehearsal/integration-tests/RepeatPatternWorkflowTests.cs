using System.Security.Claims;
using System.Text.Json;
using CareNest_API.Controllers;
using CareNest_API.DTOs.CareTask;
using CareNest_API.Enums;
using CareNest_API.Repositories;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

public partial class SqlServerRehearsalTests
{
    private static CareTaskService CareService(CareNest_API.Data.CareNestDbContext db) => new(
        new CareTaskRepository(db),
        RehearsalProxy<ICareTaskEvidenceStorageService>.Create((m,_)=>throw new InvalidOperationException("Storage forbidden: "+m.Name)),
        RehearsalProxy<INotificationService>.Create((m,_)=>throw new InvalidOperationException("Notification forbidden: "+m.Name)),
        RehearsalProxy<ICommunicationService>.Create((m,_)=>throw new InvalidOperationException("Communication forbidden: "+m.Name)));

    private static CareTaskController CareController(CareTaskService service,Guid userId) => new(service) {
        ControllerContext=new ControllerContext { HttpContext=new DefaultHttpContext {
            User=new ClaimsPrincipal(new ClaimsIdentity([new Claim(ClaimTypes.NameIdentifier,userId.ToString()),new Claim(ClaimTypes.Role,"Family")],"Rehearsal"))
        }}
    };

    private static CareTaskTemplateResponse CreatedData(IActionResult result) {
        var created=Assert.IsType<CreatedAtActionResult>(result);
        return Assert.IsType<CareTaskTemplateResponse>(created.Value!.GetType().GetProperty("data")!.GetValue(created.Value));
    }

    [Theory]
    [InlineData(1,1)] [InlineData(2,7)] [InlineData(3,2)]
    public async Task CreateReadAndScheduleEachValidPatternThroughControllerAndRealRepository(int pattern,int expectedCount)
    {
        await using var db=await Open();await using var tx=await db.Database.BeginTransactionAsync();
        var g=await GraphRow(db);var from=g.Template.StartDate;var to=pattern==1?from:from.AddDays(6);
        g.Contract.BookingRecord.EndDate=from.AddDays(6);await db.SaveChangesAsync();
        var mask=(byte)((1<<(int)from.DayOfWeek)|(1<<(int)from.AddDays(2).DayOfWeek));
        var service=CareService(db);var controller=CareController(service,g.UserId);
        var response=CreatedData(await controller.CreateTemplate(new CreateCareTaskTemplateRequest {
            ContractId=g.Contract.Id,ElderProfileId=g.Template.ElderProfileId,Title="RepeatPattern rehearsal",
            RepeatPattern=(CareTaskRepeatPattern)pattern,StartDate=from,EndDate=to,
            ScheduledStartTime=new TimeOnly(8,0).Add(TimeSpan.FromTicks(1234567)),ScheduledEndTime=new(9,0),
            DaysOfWeekMask=pattern==3?mask:null,TimeZoneId="SE Asia Standard Time"
        }));
        Assert.Equal(expectedCount,response.OccurrenceCount);Assert.Equal(pattern,(int)response.RepeatPattern);
        var saved=await db.CareTaskTemplates.AsNoTracking().SingleAsync(t=>t.Id==response.Id);
        Assert.Equal((byte)pattern,saved.RepeatPattern);
        Assert.Equal(pattern==3?(byte?)mask:null,saved.DaysOfWeekMask);
        var read=await service.GetTemplateAsync(g.UserId,response.Id);
        Assert.Equal(pattern,(int)read.RepeatPattern);Assert.Equal(expectedCount,read.OccurrenceCount);
        var items=await db.CareTaskOccurrences.AsNoTracking().Where(o=>o.CareTaskTemplateId==response.Id).OrderBy(o=>o.ScheduledStartAtUtc).ToListAsync();
        Assert.Equal(expectedCount,items.Count);
        var zone=TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time");
        var dates=Enumerable.Range(0,to.DayNumber-from.DayNumber+1).Select(i=>from.AddDays(i))
            .Where(d=>pattern!=3 || (mask&(1<<(int)d.DayOfWeek))!=0).ToArray();
        Assert.Equal(dates.Length,items.Count);
        for(int i=0;i<dates.Length;i++) {
            var expected=TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(dates[i].ToDateTime(saved.ScheduledStartTime),DateTimeKind.Unspecified),zone);
            Assert.Equal(expected,items[i].ScheduledStartAtUtc);
        }
        await tx.RollbackAsync();
    }

    [Theory]
    [InlineData(0)] [InlineData(4)] [InlineData(255)]
    public async Task UndefinedRepeatPatternsRejectedByBackendAndSql(int pattern)
    {
        await using var db=await Open();await using var tx=await db.Database.BeginTransactionAsync();var g=await GraphRow(db);
        var count=await db.CareTaskTemplates.CountAsync();
        var result=await CareController(CareService(db),g.UserId).CreateTemplate(new CreateCareTaskTemplateRequest {
            ContractId=g.Contract.Id,ElderProfileId=g.Template.ElderProfileId,Title="Invalid repeat",
            RepeatPattern=(CareTaskRepeatPattern)pattern,StartDate=g.Template.StartDate,EndDate=g.Template.StartDate,
            ScheduledStartTime=new(8,0),ScheduledEndTime=new(9,0),TimeZoneId="SE Asia Standard Time"
        });
        Assert.IsType<BadRequestObjectResult>(result);Assert.Equal(count,await db.CareTaskTemplates.CountAsync());
        var error=await Assert.ThrowsAsync<SqlException>(()=>db.Database.ExecuteSqlRawAsync(
            "UPDATE dbo.CareTaskTemplates SET RepeatPattern=@pattern WHERE Id=@id;",new SqlParameter("@pattern",pattern),new SqlParameter("@id",g.Template.Id)));
        Assert.Equal(547,error.Number);
        await db.Entry(g.Template).ReloadAsync();Assert.Equal((byte)1,g.Template.RepeatPattern);
        await tx.RollbackAsync();
    }

    [Theory]
    [InlineData(-1)] [InlineData(256)]
    public async Task ValuesOutsideByteRangeRejectedByJsonAndSql(int pattern)
    {
        Assert.Throws<JsonException>(()=>JsonSerializer.Deserialize<CreateCareTaskTemplateRequest>("{\"RepeatPattern\":"+pattern+"}"));
        await using var db=await Open();await using var tx=await db.Database.BeginTransactionAsync();var g=await GraphRow(db);
        var error=await Assert.ThrowsAsync<SqlException>(()=>db.Database.ExecuteSqlRawAsync(
            "UPDATE dbo.CareTaskTemplates SET RepeatPattern=@pattern WHERE Id=@id;",new SqlParameter("@pattern",pattern),new SqlParameter("@id",g.Template.Id)));
        Assert.Equal(8115,error.Number);await tx.RollbackAsync();
    }

    [Fact]
    public async Task WeeklyRequiresSelectedDaysAndOnceRequiresSingleDate()
    {
        await using var db=await Open();await using var tx=await db.Database.BeginTransactionAsync();var g=await GraphRow(db);
        g.Contract.BookingRecord.EndDate=g.Template.StartDate.AddDays(6);await db.SaveChangesAsync();
        var service=CareService(db);
        foreach(byte? mask in new byte?[]{null,0}) {
            await Assert.ThrowsAsync<InvalidOperationException>(()=>service.CreateTemplateAsync(g.UserId,new() {
                ContractId=g.Contract.Id,ElderProfileId=g.Template.ElderProfileId,Title="No days",
                RepeatPattern=CareTaskRepeatPattern.Weekly,StartDate=g.Template.StartDate,EndDate=g.Template.StartDate.AddDays(6),
                ScheduledStartTime=new(8,0),ScheduledEndTime=new(9,0),DaysOfWeekMask=mask
            }));
        }
        await Assert.ThrowsAsync<InvalidOperationException>(()=>service.CreateTemplateAsync(g.UserId,new() {
            ContractId=g.Contract.Id,ElderProfileId=g.Template.ElderProfileId,Title="Invalid once",
            RepeatPattern=CareTaskRepeatPattern.Once,StartDate=g.Template.StartDate,EndDate=g.Template.StartDate.AddDays(1),
            ScheduledStartTime=new(8,0),ScheduledEndTime=new(9,0)
        }));
        await tx.RollbackAsync();
    }

    [Fact]
    public async Task UpdateDailyToWeeklyPreservesCompletedWorkAndRegeneratesPendingSchedule()
    {
        await using var db=await Open();await using var tx=await db.Database.BeginTransactionAsync();var g=await GraphRow(db);
        var from=g.Template.StartDate;g.Contract.BookingRecord.EndDate=from.AddDays(6);await db.SaveChangesAsync();
        var service=CareService(db);
        var daily=await service.CreateTemplateAsync(g.UserId,new() {
            ContractId=g.Contract.Id,ElderProfileId=g.Template.ElderProfileId,Title="Daily then weekly",RepeatPattern=CareTaskRepeatPattern.Daily,
            StartDate=from,EndDate=from.AddDays(6),ScheduledStartTime=new(8,0),ScheduledEndTime=new(9,0)
        });
        var completed=await db.CareTaskOccurrences.Where(o=>o.CareTaskTemplateId==daily.Id).OrderBy(o=>o.ScheduledStartAtUtc).FirstAsync();
        completed.Status=(byte)CareTaskOccurrenceStatus.Completed;completed.CompletedAt=DateTime.UtcNow;completed.CompletedByUserId=g.UserId;
        await db.SaveChangesAsync();
        var weekly=await service.UpdateTemplateAsync(g.UserId,daily.Id,new() {
            Title="Weekly after update",RepeatPattern=CareTaskRepeatPattern.Weekly,StartDate=from,EndDate=from.AddDays(6),
            ScheduledStartTime=new(8,0),ScheduledEndTime=new(9,0),DaysOfWeekMask=(byte)(1<<(int)from.AddDays(2).DayOfWeek),IsActive=true
        });
        Assert.Equal(CareTaskRepeatPattern.Weekly,weekly.RepeatPattern);
        await db.Entry(completed).ReloadAsync();Assert.False(completed.IsDeleted);Assert.Equal((byte)CareTaskOccurrenceStatus.Completed,completed.Status);
        Assert.Equal(1,await db.CareTaskOccurrences.CountAsync(o=>o.CareTaskTemplateId==daily.Id && !o.IsDeleted && o.Status==(byte)CareTaskOccurrenceStatus.Pending));
        Assert.Equal(6,await db.CareTaskOccurrences.CountAsync(o=>o.CareTaskTemplateId==daily.Id && o.IsDeleted));
        await tx.RollbackAsync();
    }
}
