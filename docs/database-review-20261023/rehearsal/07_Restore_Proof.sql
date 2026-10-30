SET NOCOUNT ON; SET XACT_ABORT ON;
IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS' THROW 51400,'Wrong server.',1;

IF DB_NAME()<>N'master' THROW 51404,'Use master for restoring a new database.',1;
IF DB_ID(N'CareNestDB_RestoreProof_20261023_202657') IS NOT NULL THROW 51405,'Destination exists; restore refused.',1;
DECLARE @DataPath nvarchar(260)=CONVERT(nvarchar(260),SERVERPROPERTY('InstanceDefaultDataPath'));
DECLARE @LogPath nvarchar(260)=CONVERT(nvarchar(260),SERVERPROPERTY('InstanceDefaultLogPath'));
IF RIGHT(@DataPath,1)<>N'\' SET @DataPath+=N'\';
IF RIGHT(@LogPath,1)<>N'\' SET @LogPath+=N'\';
DECLARE @Mdf nvarchar(260)=@DataPath+N'CareNestDB_RestoreProof_20261023_202657.mdf';
DECLARE @Ldf nvarchar(260)=@LogPath+N'CareNestDB_RestoreProof_20261023_202657_log.ldf';
IF EXISTS(SELECT 1 FROM sys.dm_os_file_exists(@Mdf) WHERE file_exists=1)
 OR EXISTS(SELECT 1 FROM sys.dm_os_file_exists(@Ldf) WHERE file_exists=1)
 THROW 51406,'Destination file exists; restore refused.',1;
RESTORE DATABASE [CareNestDB_RestoreProof_20261023_202657] FROM DISK=N'C:\Program Files\Microsoft SQL Server\MSSQL16.SQLEXPRESS\MSSQL\Backup\CareNestDB_COPYONLY_20261023_202657.bak'
 WITH MOVE N'CareNestDB' TO @Mdf,MOVE N'CareNestDB_log' TO @Ldf,CHECKSUM,RECOVERY,STATS=10;
DBCC CHECKDB([CareNestDB_RestoreProof_20261023_202657]) WITH NO_INFOMSGS,ALL_ERRORMSGS;
GO
USE [CareNestDB_RestoreProof_20261023_202657];
EXEC sys.sp_addextendedproperty @name=N'CareNest.RehearsalRunId',@value=N'20261023_202657';
SELECT DB_NAME() RestoredDatabase,COUNT(*) UserTables FROM sys.tables WHERE is_ms_shipped=0;
