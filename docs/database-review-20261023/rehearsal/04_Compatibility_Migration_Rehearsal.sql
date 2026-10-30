SET NOCOUNT ON; SET XACT_ABORT ON;
IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS' THROW 51400,'Wrong server.',1;

IF DB_NAME()<>N'CareNestDB_Rehearsal_20261023_202657' OR DB_NAME()=N'CareNestDB' THROW 51407,'Rehearsal database only; original is forbidden.',1;
IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'CareNest.RehearsalRunId' AND CONVERT(nvarchar(128),value)=N'20261023_202657')
 THROW 51408,'Rehearsal marker mismatch.',1;

SET ANSI_NULLS ON; SET ANSI_PADDING ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON; SET QUOTED_IDENTIFIER ON; SET NUMERIC_ROUNDABORT OFF;
SET LOCK_TIMEOUT 15000;
IF @@TRANCOUNT<>0 THROW 51500,'Standalone migration required.',1;
BEGIN TRY
 BEGIN TRANSACTION;
 DECLARE @LockResult int;
 EXEC @LockResult=sys.sp_getapplock @Resource=N'CareNest:reviewed-compatibility-migration',@LockMode=N'Exclusive',@LockOwner=N'Transaction',@LockTimeout=15000;
 IF @LockResult<0 THROW 51501,'Migration lock unavailable.',1;

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskEvidences',N'U') AND name=N'FileName' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(510,1020) AND is_nullable=0 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskEvidences.FileName; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskEvidences',N'FileName')=510
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskEvidences] ALTER COLUMN [FileName] nvarchar(510) NOT NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskOccurrences',N'U') AND name=N'CompletionNote' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(2000,4000) AND is_nullable=1 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskOccurrences.CompletionNote; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskOccurrences',N'CompletionNote')=2000
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskOccurrences] ALTER COLUMN [CompletionNote] nvarchar(2000) NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskStatusHistories',N'U') AND name=N'Note' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(2000,4000) AND is_nullable=1 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskStatusHistories.Note; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskStatusHistories',N'Note')=2000
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskStatusHistories] ALTER COLUMN [Note] nvarchar(2000) NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates',N'U') AND name=N'Description' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(2000,4000) AND is_nullable=1 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskTemplates.Description; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskTemplates',N'Description')=2000
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskTemplates] ALTER COLUMN [Description] nvarchar(2000) NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates',N'U') AND name=N'Title' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(400,800) AND is_nullable=0 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskTemplates.Title; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskTemplates',N'Title')=400
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskTemplates] ALTER COLUMN [Title] nvarchar(400) NOT NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CustomerSupportRequests',N'U') AND name=N'Category' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(100,200) AND is_nullable=0 AND is_computed=0)
  THROW 51502,'Unexpected definition for CustomerSupportRequests.Category; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CustomerSupportRequests',N'Category')=100
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CustomerSupportRequests] ALTER COLUMN [Category] nvarchar(100) NOT NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CustomerSupportRequests',N'U') AND name=N'RelatedEntityType' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(100,200) AND is_nullable=1 AND is_computed=0)
  THROW 51502,'Unexpected definition for CustomerSupportRequests.RelatedEntityType; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CustomerSupportRequests',N'RelatedEntityType')=100
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CustomerSupportRequests] ALTER COLUMN [RelatedEntityType] nvarchar(100) NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CustomerSupportRequests',N'U') AND name=N'Subject' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(400,800) AND is_nullable=0 AND is_computed=0)
  THROW 51502,'Unexpected definition for CustomerSupportRequests.Subject; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CustomerSupportRequests',N'Subject')=400
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CustomerSupportRequests] ALTER COLUMN [Subject] nvarchar(400) NOT NULL;';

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
