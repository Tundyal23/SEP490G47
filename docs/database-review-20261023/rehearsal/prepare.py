from pathlib import Path
import json
P=Path(__file__).parent
c=json.loads((P/'config.json').read_text(encoding='utf-8-sig'))
q=lambda s:"N'"+s.replace("'","''")+"'"
test=c['TestDatabase'];proof=c['RestoreProofDatabase'];run=c['RunId'];backup=c['BackupFile']
assert test.startswith('CareNestDB_Rehearsal_') and proof.startswith('CareNestDB_RestoreProof_')
header="SET NOCOUNT ON; SET XACT_ABORT ON;\nIF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\\SQLEXPRESS' THROW 51400,'Wrong server.',1;\n"
backupsql=header+f"""
IF DB_NAME()<>N'master' THROW 51401,'Use master for backup/restore preparation.',1;
IF DB_ID({q(test)}) IS NOT NULL OR DB_ID({q(proof)}) IS NOT NULL THROW 51402,'Test database name collision; no overwrites allowed.',1;
IF EXISTS(SELECT 1 FROM sys.dm_os_file_exists({q(backup)}) WHERE file_exists=1)
 THROW 51403,'Backup file exists; never append or overwrite.',1;
BACKUP DATABASE [CareNestDB] TO DISK={q(backup)}
 WITH COPY_ONLY,CHECKSUM,COMPRESSION,NAME={q('CareNest full copy-only rehearsal '+run)},STATS=10;
RESTORE VERIFYONLY FROM DISK={q(backup)} WITH CHECKSUM;
RESTORE HEADERONLY FROM DISK={q(backup)};
RESTORE FILELISTONLY FROM DISK={q(backup)};
"""
(P/'01_Backup_Verify.sql').write_text(backupsql,encoding='utf-8')
for name,filename in [(test,'02_Restore_Rehearsal.sql'),(proof,'07_Restore_Proof.sql')]:
    restore=header+f"""
IF DB_NAME()<>N'master' THROW 51404,'Use master for restoring a new database.',1;
IF DB_ID({q(name)}) IS NOT NULL THROW 51405,'Destination exists; restore refused.',1;
DECLARE @DataPath nvarchar(260)=CONVERT(nvarchar(260),SERVERPROPERTY('InstanceDefaultDataPath'));
DECLARE @LogPath nvarchar(260)=CONVERT(nvarchar(260),SERVERPROPERTY('InstanceDefaultLogPath'));
IF RIGHT(@DataPath,1)<>N'\\' SET @DataPath+=N'\\';
IF RIGHT(@LogPath,1)<>N'\\' SET @LogPath+=N'\\';
DECLARE @Mdf nvarchar(260)=@DataPath+{q(name+'.mdf')};
DECLARE @Ldf nvarchar(260)=@LogPath+{q(name+'_log.ldf')};
IF EXISTS(SELECT 1 FROM sys.dm_os_file_exists(@Mdf) WHERE file_exists=1)
 OR EXISTS(SELECT 1 FROM sys.dm_os_file_exists(@Ldf) WHERE file_exists=1)
 THROW 51406,'Destination file exists; restore refused.',1;
RESTORE DATABASE [{name}] FROM DISK={q(backup)}
 WITH MOVE N'CareNestDB' TO @Mdf,MOVE N'CareNestDB_log' TO @Ldf,CHECKSUM,RECOVERY,STATS=10;
DBCC CHECKDB([{name}]) WITH NO_INFOMSGS,ALL_ERRORMSGS;
GO
USE [{name}];
EXEC sys.sp_addextendedproperty @name=N'CareNest.RehearsalRunId',@value={q(run)};
SELECT DB_NAME() RestoredDatabase,COUNT(*) UserTables FROM sys.tables WHERE is_ms_shipped=0;
"""
    (P/filename).write_text(restore,encoding='utf-8')
guard=header+f"""
IF DB_NAME()<>{q(test)} OR DB_NAME()=N'CareNestDB' THROW 51407,'Rehearsal database only; original is forbidden.',1;
IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'CareNest.RehearsalRunId' AND CONVERT(nvarchar(128),value)={q(run)})
 THROW 51408,'Rehearsal marker mismatch.',1;
"""
original=(P.parent/'Database_Migration_Safe.sql').read_text(encoding='utf-8')
payment=original.replace('DECLARE @ExecuteApprovedMigration bit=0;','DECLARE @ExecuteApprovedMigration bit=1;').replace('DECLARE @BaselineAndBackupReviewed bit=0;','DECLARE @BaselineAndBackupReviewed bit=1;').replace('DECLARE @ExpectedServerName nvarchar(128)=NULL;',"DECLARE @ExpectedServerName nvarchar(128)=N'Duxgn\\SQLEXPRESS';").replace("DECLARE @ExpectedDatabaseName sysname=N'CareNestDB';",f'DECLARE @ExpectedDatabaseName sysname={q(test)};')
(P/'03_Payment_Migration_Rehearsal.sql').write_text(guard+'\n'+payment,encoding='utf-8')
for src,dest in [('Live_Inspection_ReadOnly.sql','Inspect_Test.sql'),('Live_Data_Profile_ReadOnly.sql','Profile_Test.sql')]:
    text=(P.parent/src).read_text(encoding='utf-8').replace("IF DB_NAME()<>N'CareNestDB'",f'IF DB_NAME()<>{q(test)}')
    (P/dest).write_text(guard+'\n'+text,encoding='utf-8')
(P/'guard.sql').write_text(guard,encoding='utf-8')
print('Prepared scripts for',test,'and',proof)
