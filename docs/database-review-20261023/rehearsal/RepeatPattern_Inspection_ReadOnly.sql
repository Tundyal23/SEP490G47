/* SELECT only. Inspect original or the named rehearsal database. No API calls or test writes. */
SET NOCOUNT ON;
IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS'
 THROW 51720,'Unexpected SQL Server.',1;
IF DB_NAME() NOT IN(N'CareNestDB',N'CareNestDB_Rehearsal_20261023_202657')
 THROW 51721,'Unexpected database.',1;
SELECT @@SERVERNAME ServerName,DB_NAME() DatabaseName,SYSUTCDATETIME() CapturedAtUtc;
SELECT name,definition,is_disabled,is_not_trusted
FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.CareTaskTemplates')
 AND name=N'CK_CareTaskTemplates_RepeatPattern';
SELECT RepeatPattern,COUNT_BIG(*) TemplateRows,
 SUM(CASE WHEN IsDeleted=1 THEN CONVERT(bigint,1) ELSE CONVERT(bigint,0) END) SoftDeletedRows
FROM dbo.CareTaskTemplates GROUP BY RepeatPattern;
SELECT COUNT_BIG(*) TotalTemplateRows,
 COUNT_BIG(CASE WHEN RepeatPattern=0 THEN 1 END) ZeroRows,
 COUNT_BIG(CASE WHEN RepeatPattern NOT IN(1,2,3) THEN 1 END) InvalidForCurrentBackendRows,
 COUNT_BIG(CASE WHEN RepeatPattern=3 AND (DaysOfWeekMask IS NULL OR DaysOfWeekMask=0) THEN 1 END) WeeklyWithoutDaysRows
FROM dbo.CareTaskTemplates;
