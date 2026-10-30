/* Approved execution copy of 08_RepeatPattern_Fix_PROPOSED.sql. Original database remains forbidden. */
/* PROPOSAL ONLY. Explicit user approval is still required before any rehearsal DDL.
   Canonical current web/API values: 1=Once, 2=Daily, 3=Weekly.
   No row remapping, seed, source deployment, or permission changes.
   Original CareNestDB is unconditionally forbidden by this script.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET LOCK_TIMEOUT 15000;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;

IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS'
 THROW 51700,'Wrong SQL Server.',1;
IF DB_NAME()<>N'CareNestDB_Rehearsal_20261023_202657' OR DB_NAME()=N'CareNestDB'
 THROW 51701,'Only the approved rehearsal database is permitted; original is forbidden.',1;
IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0
 AND name=N'CareNest.RehearsalRunId' AND CONVERT(nvarchar(128),value)=N'20261023_202657')
 THROW 51702,'Rehearsal marker mismatch.',1;

DECLARE @UserApprovedRehearsalFix bit=1; -- Explicit user approval for rehearsal only, 2026-10-23.
IF @UserApprovedRehearsalFix<>1
BEGIN
 SELECT N'PROPOSAL_ONLY_NO_CHANGES' Result,N'Awaiting explicit approval to fix the rehearsal CHECK.' Details;
 RETURN;
END;
IF @@TRANCOUNT<>0 THROW 51703,'Run as a standalone transaction.',1;
IF COALESCE(HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','VIEW DEFINITION'),0)<>1
 THROW 51704,'Complete metadata visibility is required.',1;

BEGIN TRY
 BEGIN TRANSACTION;
 DECLARE @LockResult int;
 EXEC @LockResult=sys.sp_getapplock @Resource=N'CareNest:RepeatPattern:1-2-3',
  @LockMode=N'Exclusive',@LockOwner=N'Transaction',@LockTimeout=15000;
 IF @LockResult<0 THROW 51705,'Could not acquire migration lock.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.columns
  WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates',N'U') AND name=N'RepeatPattern'
  AND TYPE_NAME(user_type_id)=N'tinyint' AND is_nullable=0 AND is_computed=0)
  THROW 51706,'Unexpected RepeatPattern column definition.',1;

 DECLARE @Rows bigint;
 SELECT @Rows=COUNT_BIG(*) FROM dbo.CareTaskTemplates WITH(TABLOCKX,HOLDLOCK);
 DECLARE @Definition nvarchar(max),@Disabled bit,@Untrusted bit;
 SELECT @Definition=definition,@Disabled=is_disabled,@Untrusted=is_not_trusted
 FROM sys.check_constraints
 WHERE parent_object_id=OBJECT_ID(N'dbo.CareTaskTemplates')
  AND name=N'CK_CareTaskTemplates_RepeatPattern';
 IF @Definition IS NULL OR @Disabled<>0 OR @Untrusted<>0
  THROW 51707,'The reviewed enabled/trusted CHECK must exist; no automatic repair of unknown metadata.',1;
 DECLARE @Canonical nvarchar(max)=LOWER(@Definition);
 SET @Canonical=REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@Canonical,N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N'');
 SET @Canonical=REPLACE(REPLACE(REPLACE(@Canonical,NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N'');

 IF @Canonical IN(N'repeatpatternin1,2,3',N'repeatpattern=3orrepeatpattern=2orrepeatpattern=1')
 BEGIN
  IF EXISTS(SELECT 1 FROM dbo.CareTaskTemplates WHERE RepeatPattern NOT IN(1,2,3))
   THROW 51708,'Existing values contradict the target CHECK.',1;
  COMMIT TRANSACTION;
  SELECT N'ALREADY_ALIGNED_NO_CHANGES' Result,@Rows TemplateRows;
  RETURN;
 END;
 IF @Canonical NOT IN(N'repeatpatternin0,1,2',N'repeatpattern=2orrepeatpattern=1orrepeatpattern=0')
  THROW 51709,'Unrecognized CHECK expression; inspect manually instead of replacing.',1;

 -- Old 1/2 values are semantically ambiguous, even when numerically valid in the new set.
 -- Include soft-deleted records. Never silently reinterpret or remap them.
 IF @Rows<>0
  THROW 51710,'Rows exist under the old 0/1/2 contract. Review their meaning before changing the CHECK.',1;

 ALTER TABLE dbo.CareTaskTemplates DROP CONSTRAINT CK_CareTaskTemplates_RepeatPattern;
 ALTER TABLE dbo.CareTaskTemplates WITH CHECK ADD CONSTRAINT CK_CareTaskTemplates_RepeatPattern
  CHECK (RepeatPattern IN (1,2,3));
 IF NOT EXISTS(SELECT 1 FROM sys.check_constraints
  WHERE parent_object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name=N'CK_CareTaskTemplates_RepeatPattern'
  AND is_disabled=0 AND is_not_trusted=0)
  THROW 51711,'Target CHECK was not created in the required state.',1;
 COMMIT TRANSACTION;
 SELECT N'REHEARSAL_REPEAT_PATTERN_ALIGNED' Result,N'1=Once; 2=Daily; 3=Weekly' Contract;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;
