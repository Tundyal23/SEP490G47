SET NOCOUNT ON; SET XACT_ABORT ON;
IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS' THROW 51400,'Wrong server.',1;

IF DB_NAME()<>N'CareNestDB_Rehearsal_20261023_202657' OR DB_NAME()=N'CareNestDB' THROW 51407,'Rehearsal database only; original is forbidden.',1;
IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'CareNest.RehearsalRunId' AND CONVERT(nvarchar(128),value)=N'20261023_202657')
 THROW 51408,'Rehearsal marker mismatch.',1;
