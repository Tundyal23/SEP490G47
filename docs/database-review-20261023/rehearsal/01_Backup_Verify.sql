SET NOCOUNT ON; SET XACT_ABORT ON;
IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS' THROW 51400,'Wrong server.',1;

IF DB_NAME()<>N'master' THROW 51401,'Use master for backup/restore preparation.',1;
IF DB_ID(N'CareNestDB_Rehearsal_20261023_202657') IS NOT NULL OR DB_ID(N'CareNestDB_RestoreProof_20261023_202657') IS NOT NULL THROW 51402,'Test database name collision; no overwrites allowed.',1;
IF EXISTS(SELECT 1 FROM sys.dm_os_file_exists(N'C:\Program Files\Microsoft SQL Server\MSSQL16.SQLEXPRESS\MSSQL\Backup\CareNestDB_COPYONLY_20261023_202657.bak') WHERE file_exists=1)
 THROW 51403,'Backup file exists; never append or overwrite.',1;
BACKUP DATABASE [CareNestDB] TO DISK=N'C:\Program Files\Microsoft SQL Server\MSSQL16.SQLEXPRESS\MSSQL\Backup\CareNestDB_COPYONLY_20261023_202657.bak'
 WITH COPY_ONLY,CHECKSUM,COMPRESSION,NAME=N'CareNest full copy-only rehearsal 20261023_202657',STATS=10;
RESTORE VERIFYONLY FROM DISK=N'C:\Program Files\Microsoft SQL Server\MSSQL16.SQLEXPRESS\MSSQL\Backup\CareNestDB_COPYONLY_20261023_202657.bak' WITH CHECKSUM;
RESTORE HEADERONLY FROM DISK=N'C:\Program Files\Microsoft SQL Server\MSSQL16.SQLEXPRESS\MSSQL\Backup\CareNestDB_COPYONLY_20261023_202657.bak';
RESTORE FILELISTONLY FROM DISK=N'C:\Program Files\Microsoft SQL Server\MSSQL16.SQLEXPRESS\MSSQL\Backup\CareNestDB_COPYONLY_20261023_202657.bak';
