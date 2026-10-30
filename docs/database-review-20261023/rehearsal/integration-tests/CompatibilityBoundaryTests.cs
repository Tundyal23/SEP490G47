using System.Reflection;
using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Services;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

public partial class SqlServerRehearsalTests
{
    [Fact]
    public async Task BackendWeeklyRepeatPatternMustBeAcceptedBySqlConstraint()
    {
        await using var db=await Open();
        await using var tx=await db.Database.BeginTransactionAsync();
        var g=await GraphRow(db);
        g.Template.RepeatPattern=(byte)CareNest_API.Enums.CareTaskRepeatPattern.Weekly;
        g.Template.DaysOfWeekMask=1;
        // This is a required business invariant, not an expected-rejection test.
        // Any SQL rejection blocks deployment; do not alter the CHECK to make it pass here.
        await db.SaveChangesAsync();
        await db.Entry(g.Template).ReloadAsync();
        Assert.Equal((byte)3,g.Template.RepeatPattern);
        await tx.RollbackAsync();
    }

    private sealed record Graph(Guid UserId,CareTaskTemplate Template,CareTaskOccurrence Occurrence,CareTaskEvidence Evidence,CareTaskStatusHistory History,CustomerSupportRequest Ticket,Contract Contract);
    private static async Task<Graph> GraphRow(CareNestDbContext db)
    {
        var now=DateTime.UtcNow;var date=DateOnly.FromDateTime(now.AddDays(2));
        var user=new User { Id=Guid.NewGuid(),Email=$"boundary-{Guid.NewGuid():N}@example.invalid",FirstName="Boundary fixture",LastName="No login",Status=2,CreatedAt=now };
        var family=new FamilyProfile { Id=Guid.NewGuid(),User=user,CreatedAt=now };
        var caregiver=new CaregiverProfile { Id=Guid.NewGuid(),UserId=user.Id,CreatedAt=now };
        var elder=new ElderProfile { Id=Guid.NewGuid(),FamilyProfile=family,CreatedAt=now };
        var request=new CareRequest { Id=Guid.NewGuid(),FamilyProfile=family,ElderProfile=elder,Title="Fixture",Description="Fixture only",CreatedAt=now };
        var application=new CareApplication { Id=Guid.NewGuid(),CareRequest=request,CaregiverProfile=caregiver,CreatedAt=now };
        var booking=new BookingRecord { Id=Guid.NewGuid(),CareApplication=application,FamilyProfile=family,CaregiverProfile=caregiver,StartDate=date,EndDate=date,CreatedAt=now,Status=1 };
        var contract=new Contract { Id=Guid.NewGuid(),BookingRecord=booking,ContractContent="Fixture",CreatedAt=now,Status=1,SignedByFamily=true,SignedByCaregiver=true };
        var template=new CareTaskTemplate { Id=Guid.NewGuid(),Contract=contract,ElderProfile=elder,Title="Fixture",StartDate=date,EndDate=date,RepeatPattern=1,ScheduledStartTime=new(8,0),ScheduledEndTime=new(9,0),CreatedAt=now,IsActive=true };
        var occurrence=new CareTaskOccurrence { Id=Guid.NewGuid(),CareTaskTemplate=template,ScheduledStartAtUtc=now.AddDays(2),ScheduledEndAtUtc=now.AddDays(2).AddHours(1),CreatedAt=now };
        var evidence=new CareTaskEvidence { Id=Guid.NewGuid(),CareTaskOccurrence=occurrence,MediaType=1,StorageKey="rehearsal/"+Guid.NewGuid().ToString("N"),FileName="fixture.jpg",MimeType="image/jpeg",FileSizeBytes=1,UploadedAt=now,UploadedByUser=user };
        var history=new CareTaskStatusHistory { Id=Guid.NewGuid(),CareTaskOccurrence=occurrence,ActionType="Created",NewStatus=0,CreatedAt=now };
        var ticket=new CustomerSupportRequest { Id=Guid.NewGuid(),RequesterUser=user,Category="Fixture",Subject="Fixture",Description="Fixture only",CreatedAt=now };
        db.AddRange(template,occurrence,evidence,history,ticket);await db.SaveChangesAsync();
        return new(user.Id,template,occurrence,evidence,history,ticket,contract);
    }

    [Theory]
    [InlineData("CareTaskEvidences","FileName",255,510,false)]
    [InlineData("CareTaskOccurrences","CompletionNote",1000,2000,true)]
    [InlineData("CareTaskStatusHistories","Note",1000,2000,true)]
    [InlineData("CareTaskTemplates","Description",1000,2000,true)]
    [InlineData("CareTaskTemplates","Title",200,400,false)]
    [InlineData("CustomerSupportRequests","Category",50,100,false)]
    [InlineData("CustomerSupportRequests","RelatedEntityType",50,100,true)]
    [InlineData("CustomerSupportRequests","Subject",200,400,false)]
    public async Task WidenedColumnsAcceptUnicodeBoundariesAndRejectOverflow(string table,string column,int oldLimit,int newLimit,bool nullable)
    {
        await using var db=await Open();await using var tx=await db.Database.BeginTransactionAsync();
        var g=await GraphRow(db);
        var id=table switch {"CareTaskEvidences"=>g.Evidence.Id,"CareTaskOccurrences"=>g.Occurrence.Id,"CareTaskStatusHistories"=>g.History.Id,"CareTaskTemplates"=>g.Template.Id,_=>g.Ticket.Id};
        foreach(var length in new[]{oldLimit,oldLimit+1,newLimit}) {
            var value=new string('Đ',length);
            await db.Database.ExecuteSqlRawAsync($"UPDATE dbo.[{table}] SET [{column}]=@value WHERE Id=@id;",new SqlParameter("@value",value),new SqlParameter("@id",id));
            var actual=await db.Database.SqlQueryRaw<string>($"SELECT [{column}] AS [Value] FROM dbo.[{table}] WHERE Id=@id",new SqlParameter("@id",id)).SingleAsync();
            Assert.Equal(value,actual);
        }
        if(nullable) await db.Database.ExecuteSqlRawAsync($"UPDATE dbo.[{table}] SET [{column}]=NULL WHERE Id=@id;",new SqlParameter("@id",id));
        else {
            var nullError=await Assert.ThrowsAsync<SqlException>(()=>db.Database.ExecuteSqlRawAsync($"UPDATE dbo.[{table}] SET [{column}]=NULL WHERE Id=@id;",new SqlParameter("@id",id)));
            Assert.Equal(515,nullError.Number);
        }
        var ex=await Assert.ThrowsAsync<SqlException>(()=>db.Database.ExecuteSqlRawAsync($"UPDATE dbo.[{table}] SET [{column}]=@value WHERE Id=@id;",new SqlParameter("@value",new string('Đ',newLimit+1)),new SqlParameter("@id",id)));
        Assert.True(ex.Number is 2628 or 8152);
        await tx.RollbackAsync();
    }

    [Fact]
    public async Task TimePrecisionRoundTripsAndTimeRangeCheckRemainsTrusted()
    {
        await using var db=await Open();await using var tx=await db.Database.BeginTransactionAsync();
        var g=await GraphRow(db);
        var start=new TimeOnly(8,0).Add(TimeSpan.FromTicks(1234567));
        var end=start.Add(TimeSpan.FromTicks(1));
        g.Template.ScheduledStartTime=start;g.Template.ScheduledEndTime=end;await db.SaveChangesAsync();
        await db.Entry(g.Template).ReloadAsync();
        Assert.Equal(start,g.Template.ScheduledStartTime);Assert.Equal(end,g.Template.ScheduledEndTime);
        await Assert.ThrowsAsync<SqlException>(()=>db.Database.ExecuteSqlRawAsync("UPDATE dbo.CareTaskTemplates SET ScheduledEndTime=ScheduledStartTime WHERE Id=@id;",new SqlParameter("@id",g.Template.Id)));
        await tx.RollbackAsync();
    }

    [Fact]
    public async Task ContractSqlMaxPreservesLongTextWhileBackendStillRejectsMoreThan4000()
    {
        await using var db=await Open();await using var tx=await db.Database.BeginTransactionAsync();var g=await GraphRow(db);
        var text=new string('Đ',5000);
        await db.Database.ExecuteSqlRawAsync("UPDATE dbo.Contracts SET ContractContent=@value WHERE Id=@id;",new SqlParameter("@value",text),new SqlParameter("@id",g.Contract.Id));
        await db.Entry(g.Contract).ReloadAsync();Assert.Equal(text,g.Contract.ContractContent);
        var render=typeof(BookingService).GetMethod("RenderContractContent",BindingFlags.NonPublic|BindingFlags.Static)!;
        var booking=g.Contract.BookingRecord;var request=booking.CareApplication.CareRequest;
        var accepted=(string)render.Invoke(null,[new string('x',4000)+"{{WorkSchedule}}",booking,request,Array.Empty<ContractScheduleSlot>()])!;
        Assert.Equal(4000,accepted.Length);
        var ex=Assert.Throws<TargetInvocationException>(()=>render.Invoke(null,[new string('x',4001)+"{{WorkSchedule}}",booking,request,Array.Empty<ContractScheduleSlot>()]));
        Assert.IsType<InvalidOperationException>(ex.InnerException);
        await tx.RollbackAsync();
    }
}
