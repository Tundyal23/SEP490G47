from pathlib import Path
import json
P=Path(__file__).parent
guard=(P/'guard.sql').read_text(encoding='utf-8')
q=lambda s:"N'"+s.replace("'","''")+"'"
changes=[('CareTaskEvidences','FileName',255,510,False),('CareTaskOccurrences','CompletionNote',1000,2000,True),('CareTaskStatusHistories','Note',1000,2000,True),('CareTaskTemplates','Description',1000,2000,True),('CareTaskTemplates','Title',200,400,False),('CustomerSupportRequests','Category',50,100,False),('CustomerSupportRequests','RelatedEntityType',50,100,True),('CustomerSupportRequests','Subject',200,400,False)]
sql=guard+'''
SET ANSI_NULLS ON; SET ANSI_PADDING ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON; SET QUOTED_IDENTIFIER ON; SET NUMERIC_ROUNDABORT OFF;
SET LOCK_TIMEOUT 15000;
IF @@TRANCOUNT<>0 THROW 51500,'Standalone migration required.',1;
BEGIN TRY
 BEGIN TRANSACTION;
 DECLARE @LockResult int;
 EXEC @LockResult=sys.sp_getapplock @Resource=N'CareNest:reviewed-compatibility-migration',@LockMode=N'Exclusive',@LockOwner=N'Transaction',@LockTimeout=15000;
 IF @LockResult<0 THROW 51501,'Migration lock unavailable.',1;
'''
for t,c,old,new,nullable in changes:
    sql+=f"""
 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.{t}',N'U') AND name={q(c)} AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN({old*2},{new*2}) AND is_nullable={int(nullable)} AND is_computed=0)
  THROW 51502,'Unexpected definition for {t}.{c}; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.{t}',{q(c)})={old*2}
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[{t}] ALTER COLUMN [{c}] nvarchar({new}) {'NULL' if nullable else 'NOT NULL'};';
"""
sql+='''
 -- Preserve the exact known CHECK expression while widening time precision.
 -- This CHECK is a dependency of both time columns; rebuild only within this transaction.
 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name=N'ScheduledStartTime' AND TYPE_NAME(user_type_id)=N'time' AND scale IN(0,7) AND is_nullable=0)
  OR NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name=N'ScheduledEndTime' AND TYPE_NAME(user_type_id)=N'time' AND scale IN(0,7) AND is_nullable=1)
  THROW 51503,'Unexpected time definition.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name=N'CK_CareTaskTemplates_TimeRange' AND is_disabled=0 AND is_not_trusted=0)
  THROW 51504,'Trusted time range constraint required.',1;
 DECLARE @TimeCheck nvarchar(max)=(SELECT definition FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name=N'CK_CareTaskTemplates_TimeRange');
 IF LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@TimeCheck,N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''))<>N'scheduledendtimeisnullorscheduledendtime>scheduledstarttime'
  THROW 51505,'Time constraint differs from reviewed expression.',1;
 IF EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name IN(N'ScheduledStartTime',N'ScheduledEndTime') AND scale=0)
 BEGIN
  ALTER TABLE dbo.CareTaskTemplates DROP CONSTRAINT CK_CareTaskTemplates_TimeRange;
  ALTER TABLE dbo.CareTaskTemplates ALTER COLUMN ScheduledStartTime time(7) NOT NULL;
  ALTER TABLE dbo.CareTaskTemplates ALTER COLUMN ScheduledEndTime time(7) NULL;
  EXEC(N'ALTER TABLE dbo.CareTaskTemplates WITH CHECK ADD CONSTRAINT CK_CareTaskTemplates_TimeRange CHECK '+@TimeCheck+N';');
 END;
 IF COL_LENGTH(N'dbo.Contracts',N'ContractContent')<>-1
  THROW 51506,'ContractContent must remain nvarchar(max).',1;
 COMMIT TRANSACTION;
 SELECT N'COMPATIBILITY_APPLIED_OR_ALREADY_PRESENT' Result;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;
'''
(P/'04_Compatibility_Migration_Rehearsal.sql').write_text(sql,encoding='utf-8')
# The combined package accepts either old or approved widened columns on reruns.
# All other 634 baseline columns are still checked exactly by the reviewed payment script.
payment=(P/'03_Payment_Migration_Rehearsal.sql').read_text(encoding='utf-8')
exceptions=[]
for t,c,old,new,nullable in changes:
    exceptions.append(f"(e.TableName={q(t)} AND e.ColumnName={q(c)} AND TYPE_NAME(c.user_type_id)=N'nvarchar' AND c.max_length={new*2} AND c.is_nullable={int(nullable)} AND c.is_computed=0)")
for c,nullable in [('ScheduledStartTime',False),('ScheduledEndTime',True)]:
    exceptions.append(f"(e.TableName=N'CareTaskTemplates' AND e.ColumnName={q(c)} AND TYPE_NAME(c.user_type_id)=N'time' AND c.scale=7 AND c.is_nullable={int(nullable)} AND c.is_computed=0)")
start=payment.index(' WHERE c.column_id IS NULL')
end=payment.index(';\n IF EXISTS(SELECT 1 FROM @BaselineDifferences)',start)
predicate=payment[start+7:end]
payment=payment[:start]+' WHERE ('+predicate+') AND NOT ('+' OR\n'.join(exceptions)+')'+payment[end:]
# Separate batches retain standalone local declarations and transaction rollback boundaries.
(P/'05_Combined_Migration_Rehearsal.sql').write_text(payment+'\nGO\n'+sql,encoding='utf-8')
print('Prepared compatibility and combined idempotent rehearsal package.')
