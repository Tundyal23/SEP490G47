from pathlib import Path
import json,re,sys
P=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else Path(__file__).parent
ROOT=P.parents[1]
data=json.loads((P/'schema-inventory.json').read_text(encoding='utf-8'))
source,baseline=data[0],data[2]
ef=json.loads((P/'ef-model.json').read_text(encoding='utf-8'))
def q(s): return "N'"+str(s).replace("'","''")+"'"
def vals(rows): return ',\n'.join('    ('+', '.join('NULL' if c is None else str(c) if isinstance(c,int) else q(c) for c in row)+')' for row in rows)
def colrows(tables):
    result=[]
    for t,cols in tables.items():
        for c,d in cols.items():
            m=re.match(r'\[(\w+)\](?:\(([^)]+)\))?\s+(NULL|NOT NULL)',d)
            if not m: raise ValueError((t,c,d))
            typ,args,null=m.groups(); args=(args or '').replace(' ','')
            length=0; precision=0; scale=0
            if typ in ('nvarchar','nchar','varchar','char','varbinary','binary'):
                length=-1 if args=='max' else int(args)*(2 if typ.startswith('n') else 1)
            if typ in ('decimal','numeric'): precision,scale=map(int,args.split(','))
            if typ in ('datetime2','datetimeoffset','time'): scale=int(args or 7)
            result.append((t,c,typ,length,precision,scale,int(null=='NULL')))
    return result
cols=colrows(source['tables'])
expected_cte='''Expected(TableName,ColumnName,TypeName,ByteLength,PrecisionValue,ScaleValue,IsNullable) AS (SELECT * FROM (VALUES
%s
) v(TableName,ColumnName,TypeName,ByteLength,PrecisionValue,ScaleValue,IsNullable))'''
def colpredicate(e='e',c='c'):
    return f'''{c}.column_id IS NULL OR TYPE_NAME({c}.user_type_id) <> {e}.TypeName
    OR ({e}.ByteLength <> 0 AND {c}.max_length <> {e}.ByteLength)
    OR ({e}.PrecisionValue <> 0 AND {c}.precision <> {e}.PrecisionValue)
    OR ({e}.TypeName IN (N'decimal',N'numeric',N'datetime2',N'datetimeoffset',N'time') AND {c}.scale <> {e}.ScaleValue)
    OR {c}.is_nullable <> {e}.IsNullable OR {c}.is_computed = 1'''
def canon(expr):
    for a in ['[',']','(',')',' ', '\r','\n','\t']:
        val='NCHAR('+str(ord(a))+')' if a in '\r\n\t' else q(a)
        expr=f"REPLACE({expr},{val},N'')"
    return 'LOWER('+expr+')'

verify='''/* READ ONLY. Select the reviewed database in your SQL client before running.
   Generated from all objects in DBSQL22102026.sql. No migration is executed here.
   Multiple result sets: discrepancies are findings, not authorization to fix them.
   VIEW DEFINITION and SELECT on relevant tables are needed for complete results.
   Run before and after the approved migration. Save both outputs.
*/
SET NOCOUNT ON;
SET LOCK_TIMEOUT 15000;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SELECT @@SERVERNAME AS ServerName, DB_NAME() AS DatabaseName,
       HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'VIEW DEFINITION') AS CanViewDefinition,
       compatibility_level, collation_name, is_read_committed_snapshot_on, snapshot_isolation_state_desc
FROM sys.databases WHERE database_id=DB_ID();
IF DB_NAME() IN (N'master', N'model', N'msdb', N'tempdb')
    THROW 51100, 'Select the reviewed application database first.', 1;
IF COALESCE(HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','VIEW DEFINITION'),0) <> 1
    THROW 51101, 'VIEW DEFINITION is required; incomplete metadata cannot establish equivalence.', 1;

-- 1. Table inventory, including additional live tables (review; never delete).
;WITH Expected(TableName) AS (SELECT * FROM (VALUES
'''+vals([(t,) for t in source['tables']])+'''
)v(TableName)), Actual AS (
 SELECT t.name TableName FROM sys.tables t JOIN sys.schemas s ON s.schema_id=t.schema_id
 WHERE s.name=N'dbo' AND t.is_ms_shipped=0)
SELECT N'TABLE' Category, COALESCE(e.TableName,a.TableName) TableName,
 CASE WHEN a.TableName IS NULL THEN N'MISSING' WHEN e.TableName IS NULL THEN N'EXTRA_REVIEW' ELSE N'PRESENT' END Finding
FROM Expected e FULL JOIN Actual a ON a.TableName=e.TableName ORDER BY TableName;

-- 2. All expected columns: type, byte length, precision, scale, nullability, computed.
;WITH '''+expected_cte%vals(cols)+'''
SELECT N'COLUMN' Category,e.*,TYPE_NAME(c.user_type_id) ActualType,c.max_length ActualByteLength,
 c.precision ActualPrecision,c.scale ActualScale,c.is_nullable ActualNullable,c.is_computed
FROM Expected e LEFT JOIN sys.columns c ON c.object_id=OBJECT_ID(QUOTENAME(N'dbo')+N'.'+QUOTENAME(e.TableName),N'U') AND c.name=e.ColumnName
WHERE '''+colpredicate()+'''
ORDER BY e.TableName,e.ColumnName;

-- Extra columns in existing tables are informational; they are never removed.
;WITH Expected(TableName,ColumnName) AS (SELECT * FROM (VALUES
'''+vals([(r[0],r[1]) for r in cols])+'''
)v(TableName,ColumnName))
SELECT N'EXTRA_COLUMN_REVIEW' Category,t.name TableName,c.name ColumnName,TYPE_NAME(c.user_type_id) TypeName
FROM sys.tables t JOIN sys.schemas s ON s.schema_id=t.schema_id JOIN sys.columns c ON c.object_id=t.object_id
WHERE s.name=N'dbo' AND t.is_ms_shipped=0 AND NOT EXISTS(SELECT 1 FROM Expected e WHERE e.TableName=t.name AND e.ColumnName=c.name);
'''
def keycols(text): return ','.join(re.findall(r'\[(\w+)\]\s+(?:ASC|DESC)',text))
keys=[]
for k,v in source['pk'].items():
    t,n=k.split('.');keys.append((t,n,'PK' if v.startswith('PRIMARY') else 'UQ',keycols(v)))
actualkeys="""SELECT t.name TableName,k.name ConstraintName,k.type Kind,
 STUFF((SELECT N','+c.name FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
 WHERE ic.object_id=k.parent_object_id AND ic.index_id=k.unique_index_id AND ic.key_ordinal>0 ORDER BY ic.key_ordinal FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') KeyColumns
 FROM sys.key_constraints k JOIN sys.tables t ON t.object_id=k.parent_object_id WHERE SCHEMA_NAME(t.schema_id)=N'dbo'"""
verify+='\n-- 3. Primary and unique constraints (ordered columns).\n;WITH Expected(TableName,ConstraintName,Kind,KeyColumns) AS (SELECT * FROM (VALUES\n'+vals(keys)+'''
)v(TableName,ConstraintName,Kind,KeyColumns)), Actual AS ('''+actualkeys+''')
SELECT N'KEY_REVIEW' Category, e.*,a.Kind ActualKind,a.KeyColumns ActualColumns
FROM Expected e LEFT JOIN Actual a ON a.TableName=e.TableName AND a.ConstraintName=e.ConstraintName
WHERE a.ConstraintName IS NULL OR a.Kind<>e.Kind OR a.KeyColumns<>e.KeyColumns;
'''
fks=[]
for k,v in source['fk'].items():
    t,n=k.split('.');m=re.search(r'FOREIGN KEY\s*\((.*?)\)\s*REFERENCES\s*\[dbo\]\.\[(.*?)\]\s*\((.*?)\)',v,re.S)
    if not m: raise ValueError(k)
    fks.append((t,n,','.join(re.findall(r'\[(.*?)\]',m[1])),m[2],','.join(re.findall(r'\[(.*?)\]',m[3])),1 if 'ON DELETE CASCADE' in v else 2 if 'ON DELETE SET NULL' in v else 0,1 if 'ON UPDATE CASCADE' in v else 0))
verify+='\n-- 4. Foreign keys, parent/child column order, delete/update action, trust.\n;WITH Expected(TableName,ConstraintName,ChildColumns,ParentTable,ParentColumns,DeleteAction,UpdateAction) AS (SELECT * FROM (VALUES\n'+vals(fks)+'''
)v(TableName,ConstraintName,ChildColumns,ParentTable,ParentColumns,DeleteAction,UpdateAction)), Actual AS (
 SELECT t.name TableName,f.name ConstraintName,p.name ParentTable,SCHEMA_NAME(p.schema_id) ParentSchema,f.delete_referential_action DeleteAction,f.update_referential_action UpdateAction,f.is_disabled,f.is_not_trusted,
 STUFF((SELECT N','+COL_NAME(fc.parent_object_id,fc.parent_column_id) FROM sys.foreign_key_columns fc WHERE fc.constraint_object_id=f.object_id ORDER BY fc.constraint_column_id FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') ChildColumns,
 STUFF((SELECT N','+COL_NAME(fc.referenced_object_id,fc.referenced_column_id) FROM sys.foreign_key_columns fc WHERE fc.constraint_object_id=f.object_id ORDER BY fc.constraint_column_id FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') ParentColumns
 FROM sys.foreign_keys f JOIN sys.tables t ON t.object_id=f.parent_object_id JOIN sys.tables p ON p.object_id=f.referenced_object_id
 WHERE SCHEMA_NAME(t.schema_id)=N'dbo')
SELECT N'FK_REVIEW' Category,e.*,a.ParentTable ActualParent,a.ChildColumns ActualChildColumns,a.ParentColumns ActualParentColumns,a.DeleteAction ActualDeleteAction,a.UpdateAction ActualUpdateAction,a.is_disabled,a.is_not_trusted
FROM Expected e LEFT JOIN Actual a ON a.TableName=e.TableName AND a.ConstraintName=e.ConstraintName
WHERE a.ConstraintName IS NULL OR a.ParentSchema<>N'dbo' OR a.ParentTable<>e.ParentTable OR a.ChildColumns<>e.ChildColumns OR a.ParentColumns<>e.ParentColumns OR a.DeleteAction<>e.DeleteAction OR a.UpdateAction<>e.UpdateAction OR a.is_disabled=1 OR a.is_not_trusted=1;
'''
indexes=[]
for k,v in source['index'].items():
    t,n=k.split('.');m=re.search(r'ON \[dbo\]\.\[.*?\]\s*\((.*?)\)',v,re.S)
    keys=','.join(c+' '+direction for c,direction in re.findall(r'\[(.*?)\]\s+(ASC|DESC)',m[1]))
    inc=re.search(r'INCLUDE\s*\((.*?)\)',v,re.S); filt=re.search(r'WHERE\s+(.*)',v,re.S)
    indexes.append((t,n,int('CREATE UNIQUE' in v),keys,','.join(re.findall(r'\[(.*?)\]',inc[1])) if inc else '',filt[1].strip() if filt else ''))
actualidx='''SELECT t.name TableName,i.name IndexName,i.is_unique IsUnique,i.is_disabled,i.is_hypothetical,i.type,i.ignore_dup_key,
 STUFF((SELECT N','+c.name+CASE WHEN ic.is_descending_key=1 THEN N' DESC' ELSE N' ASC' END FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.key_ordinal>0 ORDER BY ic.key_ordinal FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') KeyColumns,
 COALESCE(STUFF((SELECT N','+c.name FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.is_included_column=1 ORDER BY ic.index_column_id FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N''),N'') IncludeColumns,
 COALESCE(i.filter_definition,N'') FilterDefinition
 FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id WHERE SCHEMA_NAME(t.schema_id)=N'dbo' AND i.index_id>0'''
verify+='\n-- 5. Index logical definitions; physical build/storage options are informational below.\n;WITH Expected(TableName,IndexName,IsUnique,KeyColumns,IncludeColumns,FilterDefinition) AS (SELECT * FROM (VALUES\n'+vals(indexes)+'''
)v(TableName,IndexName,IsUnique,KeyColumns,IncludeColumns,FilterDefinition)), Actual AS ('''+actualidx+''')
SELECT N'INDEX_REVIEW' Category,e.*,a.IsUnique ActualUnique,a.KeyColumns ActualKeys,a.IncludeColumns ActualInclude,a.FilterDefinition ActualFilter,a.is_disabled,a.is_hypothetical,a.type
FROM Expected e LEFT JOIN Actual a ON a.TableName=e.TableName AND a.IndexName=e.IndexName
WHERE a.IndexName IS NULL OR a.IsUnique<>e.IsUnique OR a.KeyColumns<>e.KeyColumns OR a.IncludeColumns<>e.IncludeColumns OR '''+canon('a.FilterDefinition')+'<>'+canon('e.FilterDefinition')+''' OR a.is_disabled=1 OR a.is_hypothetical=1 OR a.type<>2 OR a.ignore_dup_key=1;
'''
checks=[(*k.split('.'),re.sub(r'^CHECK\s*','',v)) for k,v in source['check'].items()]
verify+='\n-- 6. Check expressions (cosmetic brackets/parentheses normalized), enabled/trusted.\n;WITH Expected(TableName,ConstraintName,Definition) AS (SELECT * FROM (VALUES\n'+vals(checks)+'''
)v(TableName,ConstraintName,Definition))
SELECT N'CHECK_REVIEW' Category,e.*,c.definition ActualDefinition,c.is_disabled,c.is_not_trusted
FROM Expected e LEFT JOIN sys.check_constraints c ON c.parent_object_id=OBJECT_ID(QUOTENAME(N'dbo')+N'.'+QUOTENAME(e.TableName)) AND c.name=e.ConstraintName
WHERE c.object_id IS NULL OR '''+canon('c.definition')+'<>'+canon('e.Definition')+''' OR c.is_disabled=1 OR c.is_not_trusted=1;
'''
verify+='\n-- 7. Defaults compared by column, ignoring auto-generated constraint names.\n;WITH Expected(TableName,ColumnName,Definition) AS (SELECT * FROM (VALUES\n'+vals([(*k.split('.'),v) for k,v in source['default'].items()])+'''
)v(TableName,ColumnName,Definition))
SELECT N'DEFAULT_REVIEW' Category,e.*,d.name ActualConstraint,d.definition ActualDefinition
FROM Expected e LEFT JOIN sys.columns c ON c.object_id=OBJECT_ID(QUOTENAME(N'dbo')+N'.'+QUOTENAME(e.TableName)) AND c.name=e.ColumnName
LEFT JOIN sys.default_constraints d ON d.object_id=c.default_object_id
WHERE d.object_id IS NULL OR '''+canon('d.definition')+'<>'+canon('e.Definition')+''';

-- Full live constraint inventory also exposes extras absent from the attachment.
SELECT s.name SchemaName,t.name TableName,o.name ObjectName,o.type_desc,
 OBJECT_DEFINITION(o.object_id) Definition
FROM sys.objects o JOIN sys.tables t ON t.object_id=o.parent_object_id JOIN sys.schemas s ON s.schema_id=t.schema_id
WHERE o.type IN ('PK','UQ','F','C','D') ORDER BY s.name,t.name,o.type,o.name;
SELECT SCHEMA_NAME(t.schema_id) SchemaName,t.name TableName,i.name,i.is_unique,i.type_desc,i.filter_definition,
 i.fill_factor,i.ignore_dup_key,i.allow_row_locks,i.allow_page_locks,i.is_disabled,i.is_hypothetical
FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id WHERE i.index_id>0 ORDER BY SchemaName,TableName,i.name;

-- 8. No module in the attachment: list live procedures/views/functions/triggers for review.
SELECT SCHEMA_NAME(o.schema_id) SchemaName,o.name,o.type_desc,m.definition,
 OBJECTPROPERTY(o.object_id,'IsEncrypted') IsEncrypted
FROM sys.objects o LEFT JOIN sys.sql_modules m ON m.object_id=o.object_id
WHERE o.is_ms_shipped=0 AND o.type IN ('P','PC','V','FN','IF','TF','FS','FT','TR','TA');
SELECT name,is_disabled FROM sys.triggers WHERE parent_class=0;

-- 9. Financial duplicates: SELECT only, no identifiers or user details exported.
IF COL_LENGTH(N'dbo.Transactions',N'PaymentGatewayTransactionId') IS NOT NULL AND COL_LENGTH(N'dbo.Transactions',N'IsDeleted') IS NOT NULL
 EXEC sys.sp_executesql N'SELECT N''DUPLICATE_GATEWAY_GROUPS'' Finding,COUNT_BIG(*) DuplicateGroups FROM (SELECT PaymentGatewayTransactionId FROM dbo.Transactions WHERE PaymentGatewayTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentGatewayTransactionId HAVING COUNT_BIG(*)>1)d;';
IF COL_LENGTH(N'dbo.UserSubscriptions',N'PaymentTransactionId') IS NOT NULL AND COL_LENGTH(N'dbo.UserSubscriptions',N'IsDeleted') IS NOT NULL
 EXEC sys.sp_executesql N'SELECT N''DUPLICATE_SUBSCRIPTION_PAYMENT_GROUPS'' Finding,COUNT_BIG(*) DuplicateGroups FROM (SELECT PaymentTransactionId FROM dbo.UserSubscriptions WHERE PaymentTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentTransactionId HAVING COUNT_BIG(*)>1)d;';
IF COL_LENGTH(N'dbo.Transactions',N'PaymentProvider') IS NOT NULL
 EXEC sys.sp_executesql N'SELECT PaymentProvider,COUNT_BIG(*) TransactionCount FROM dbo.Transactions GROUP BY PaymentProvider;';

-- 10. Required role catalogue only. This does not prove account assignments are correct.
IF COL_LENGTH(N'dbo.Roles',N'Name') IS NOT NULL AND COL_LENGTH(N'dbo.Roles',N'IsDeleted') IS NOT NULL
 EXEC sys.sp_executesql N'SELECT e.Name,COUNT(r.Id) ActiveRoleCount FROM (VALUES (N''Manager''),(N''Admin''),(N''FinanceStaff''),(N''Family''),(N''Caregiver''),(N''Moderator''))e(Name) LEFT JOIN dbo.Roles r ON r.Name=e.Name AND r.IsDeleted=0 GROUP BY e.Name;';
IF COL_LENGTH(N'dbo.Permissions',N'Code') IS NOT NULL AND COL_LENGTH(N'dbo.Permissions',N'IsDeleted') IS NOT NULL
 EXEC sys.sp_executesql N'SELECT e.Code,COUNT(p.Id) ActivePermissionCount FROM (VALUES (N''admin.account.manage''),(N''admin.audit_log.view''),(N''admin.master_data.manage''),(N''admin.announcement.manage''),(N''finance.subscription_plan.manage''),(N''finance.report.view''))e(Code) LEFT JOIN dbo.Permissions p ON p.Code=e.Code AND p.IsDeleted=0 GROUP BY e.Code;';
IF COL_LENGTH(N'dbo.RolePermissions',N'RoleId') IS NOT NULL AND OBJECT_ID(N'dbo.Permissions',N'U') IS NOT NULL AND OBJECT_ID(N'dbo.Roles',N'U') IS NOT NULL
 EXEC sys.sp_executesql N'SELECT r.Name,p.Code,COUNT_BIG(*) ActiveAssignmentCount FROM dbo.RolePermissions rp JOIN dbo.Roles r ON r.Id=rp.RoleId JOIN dbo.Permissions p ON p.Id=rp.PermissionId WHERE rp.IsDeleted=0 AND r.IsDeleted=0 AND p.IsDeleted=0 AND r.Name IN(N''Admin'',N''FinanceStaff'') GROUP BY r.Name,p.Code;';
IF COL_LENGTH(N'dbo.SystemSettings',N'Key') IS NOT NULL AND COL_LENGTH(N'dbo.SystemSettings',N'IsDeleted') IS NOT NULL
 EXEC sys.sp_executesql N'SELECT e.[Key],COUNT(s.Id) ActiveSettingCount FROM (VALUES (N''Jwt.AccessTokenMinutes''),(N''Auth.RefreshTokenDays''),(N''Auth.OtpExpirationMinutes''),(N''Auth.MaxOtpAttempts''),(N''Auth.SupportOtpResendCooldownSeconds''),(N''PasswordPolicy.MinLength''),(N''PasswordPolicy.RequireDigit''),(N''PasswordPolicy.RequireUppercase''),(N''PasswordPolicy.RequireLowercase''),(N''PasswordPolicy.RequireSpecialChar''),(N''Login.MaxFailedAttempts''),(N''Login.LockoutMinutes''),(N''Email.FromName''),(N''Email.FromEmail''))e([Key]) LEFT JOIN dbo.SystemSettings s ON s.[Key]=e.[Key] AND s.IsDeleted=0 GROUP BY e.[Key];';
'''
# Model comparison is deliberately a second target, not silently merged with file expectations.
efrows=[]
for t in ef:
    for c in t['Columns']:
        typ=c['StoreType'];m=re.match(r'(\w+)(?:\((.*?)\))?',typ);tn,args=m.groups();args=args or ('7' if tn in ('time','datetime2','datetimeoffset') else '')
        d='['+('timestamp' if tn=='rowversion' else tn)+']'+('('+args+')' if args else '')+(' NULL' if c['IsNullable'] else ' NOT NULL')
        efrows+=colrows({t['Name']:{c['Name']:d}})
verify+='\n-- 11. Independent backend contract check: discrepancies may predate this import.\n;WITH '+expected_cte%vals(efrows)+'''
SELECT N'EF_COLUMN_REVIEW' Category,e.*,TYPE_NAME(c.user_type_id) ActualType,c.max_length ActualByteLength,c.scale ActualScale,c.is_nullable ActualNullable
FROM Expected e LEFT JOIN sys.columns c ON c.object_id=OBJECT_ID(QUOTENAME(N'dbo')+N'.'+QUOTENAME(e.TableName),N'U') AND c.name=e.ColumnName
WHERE '''+colpredicate()+''' ORDER BY e.TableName,e.ColumnName;
-- Empty discrepancy sets are necessary but not sufficient: run backend smoke checks separately.
'''
(P/'Database_Verify.sql').write_text(verify,encoding='utf-8')

migration='''/* PROPOSAL ONLY. No statement in this file has been executed against a database.
 Scope: payment delta from the repository's 2026-10-13 snapshot, not a full upgrade
 from Database/CareNestDB.sql (39 tables). No role/seed changes or column resizing.
 Default execution is blocked. After explicit human approval, backup and restore-test,
 review Database_Verify.sql output and fill in the guards below. Stop application
 writers during the maintenance window; index builds and rowversion may block writes.
 PaymentProvider=0 means legacy/unknown, never an inferred payment provider.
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

DECLARE @ExecuteApprovedMigration bit=0;
DECLARE @BaselineAndBackupReviewed bit=0;
DECLARE @ExpectedServerName nvarchar(128)=NULL; -- copy verified @@SERVERNAME
DECLARE @ExpectedDatabaseName sysname=N'CareNestDB';
DECLARE @AllowLegacyProviderInitialization bit=0; -- separate approval for existing rows
IF @ExecuteApprovedMigration<>1
BEGIN
 SELECT N'PROPOSAL_ONLY_NO_CHANGES' Result,N'Explicit approval and verified baseline are required.' Details;
 RETURN;
END;
IF @BaselineAndBackupReviewed<>1 OR @ExpectedServerName IS NULL
 THROW 51200,'Baseline verification, backup/restore test, and exact server name are required.',1;
IF ISNULL(CONVERT(nvarchar(128),@@SERVERNAME),N'')<>@ExpectedServerName OR DB_NAME()<>@ExpectedDatabaseName
 THROW 51201,'Wrong server or database; no changes allowed.',1;
IF @@TRANCOUNT<>0 THROW 51202,'Run as a standalone transaction.',1;
IF COALESCE(HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','VIEW DEFINITION'),0)<>1
 THROW 51203,'Complete metadata visibility is required.',1;

BEGIN TRY
 BEGIN TRANSACTION;
 DECLARE @LockResult int;
 EXEC @LockResult=sys.sp_getapplock @Resource=N'CareNest:reviewed-payment-migration',@LockMode=N'Exclusive',@LockOwner=N'Transaction',@LockTimeout=15000;
 IF @LockResult<0 THROW 51204,'Could not acquire migration lock.',1;

 -- Validate all 50 snapshot tables and every baseline column before changing schema.
 ;WITH '''+expected_cte%vals(colrows(baseline['tables']))+'''
 SELECT e.TableName,e.ColumnName INTO #BaselineDifferences
 FROM Expected e LEFT JOIN sys.columns c ON c.object_id=OBJECT_ID(QUOTENAME(N'dbo')+N'.'+QUOTENAME(e.TableName),N'U') AND c.name=e.ColumnName
 WHERE '''+colpredicate()+''';
 IF EXISTS(SELECT 1 FROM #BaselineDifferences)
 BEGIN
  SELECT * FROM #BaselineDifferences;
  THROW 51205,'Baseline column mismatch. Review separately; this script cannot upgrade a 39-table database.',1;
 END;

 -- Lock financial tables until commit, preventing duplicates between validation and index creation.
 DECLARE @TransactionRows bigint,@SubscriptionRows bigint;
 SELECT @TransactionRows=COUNT_BIG(*) FROM dbo.Transactions WITH(TABLOCKX,HOLDLOCK);
 SELECT @SubscriptionRows=COUNT_BIG(*) FROM dbo.UserSubscriptions WITH(TABLOCKX,HOLDLOCK);
 IF EXISTS(SELECT PaymentGatewayTransactionId FROM dbo.Transactions WHERE PaymentGatewayTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentGatewayTransactionId HAVING COUNT_BIG(*)>1)
  THROW 51206,'Duplicate active gateway IDs; no rows will be changed or removed.',1;
 IF EXISTS(SELECT PaymentTransactionId FROM dbo.UserSubscriptions WHERE PaymentTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentTransactionId HAVING COUNT_BIG(*)>1)
  THROW 51207,'Duplicate active subscription payment IDs; manual business review required.',1;

 IF COL_LENGTH(N'dbo.Transactions',N'PaymentProvider') IS NULL
 BEGIN
  IF @TransactionRows>0 AND @AllowLegacyProviderInitialization<>1
   THROW 51208,'Adding PaymentProvider would initialize existing rows to legacy/unknown (0); separate approval required.',1;
  IF OBJECT_ID(N'dbo.DF_Transactions_PaymentProvider') IS NOT NULL
   THROW 51209,'Default constraint name collision.',1;
  EXEC sys.sp_executesql N'ALTER TABLE dbo.Transactions ADD PaymentProvider int NOT NULL CONSTRAINT DF_Transactions_PaymentProvider DEFAULT ((0));';
 END;
 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Transactions') AND name=N'PaymentProvider' AND TYPE_NAME(user_type_id)=N'int' AND is_nullable=0 AND is_computed=0)
  THROW 51210,'Existing PaymentProvider has an incompatible definition.',1;
 DECLARE @Default nvarchar(max);
 SELECT @Default=d.definition FROM sys.columns c LEFT JOIN sys.default_constraints d ON d.object_id=c.default_object_id
 WHERE c.object_id=OBJECT_ID(N'dbo.Transactions') AND c.name=N'PaymentProvider';
 IF @Default IS NULL
 BEGIN
  IF OBJECT_ID(N'dbo.DF_Transactions_PaymentProvider') IS NOT NULL THROW 51211,'Default name collision.',1;
  EXEC sys.sp_executesql N'ALTER TABLE dbo.Transactions ADD CONSTRAINT DF_Transactions_PaymentProvider DEFAULT ((0)) FOR PaymentProvider;';
 END
 ELSE IF REPLACE(REPLACE(REPLACE(@Default,N'(',N''),N')',N''),N' ',N'')<>N'0'
  THROW 51212,'Existing PaymentProvider default differs from 0; review instead of overwriting.',1;

 IF COL_LENGTH(N'dbo.Transactions',N'RowVersion') IS NULL
 BEGIN
  IF EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Transactions') AND system_type_id=189)
   THROW 51213,'Another rowversion column already exists; mapping needs review.',1;
  EXEC sys.sp_executesql N'ALTER TABLE dbo.Transactions ADD RowVersion rowversion NOT NULL;';
 END;
 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Transactions') AND name=N'RowVersion' AND system_type_id=189 AND is_nullable=0 AND is_computed=0)
  THROW 51214,'Existing RowVersion is incompatible; no automatic conversion allowed.',1;
'''
for t,n,unique,keys,include,filt in indexes:
    if n not in ('UX_Transactions_PaymentGatewayTransactionId','UX_UserSubscriptions_PaymentTransactionId','IX_Transactions_FinanceReport'): continue
    # Compare definitions by signature; equivalent index under another name avoids duplicate creation.
    condition=f"a.TableName={q(t)} AND a.IsUnique={unique} AND a.KeyColumns={q(keys)} AND a.IncludeColumns=N'' AND {canon('a.FilterDefinition')}={canon(q(filt))} AND a.is_disabled=0 AND a.is_hypothetical=0 AND a.type=2 AND a.ignore_dup_key=0"
    migration+=f'''
 -- {t}.{n}: reject a conflicting name; reuse an equivalent enabled index.
 IF EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.{t}') AND name={q(n)})
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM ({actualidx})a WHERE {condition} AND a.IndexName={q(n)})
   THROW 51215,'Existing index {n} has an incompatible definition.',1;
 END;
 IF NOT EXISTS(SELECT 1 FROM ({actualidx})a WHERE {condition})
  EXEC sys.sp_executesql {q(source['index'][t+'.'+n]+';')};
'''
migration+='''
 -- Existing IX_UserSubscriptions_PaymentTransactionId is deliberately retained.
 -- No seed imports, authorization changes, or inference of historical provider values.
 COMMIT TRANSACTION;
 SELECT N'PAYMENT_DELTA_APPLIED_OR_ALREADY_PRESENT' Result,N'Run Database_Verify.sql and backend smoke checks; this is not full schema certification.' Details;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;
'''
# Keep temporary metadata local to a table variable: no SELECT INTO/temp object residue.
migration=migration.replace(' -- Validate all 50 snapshot tables', ' DECLARE @BaselineDifferences TABLE(TableName sysname,ColumnName sysname);\n -- Validate all 50 snapshot tables')
migration=migration.replace(' SELECT e.TableName,e.ColumnName INTO #BaselineDifferences',' INSERT INTO @BaselineDifferences(TableName,ColumnName)\n SELECT e.TableName,e.ColumnName').replace('#BaselineDifferences','@BaselineDifferences')
if len(sys.argv)==1:
    (P/'Database_Migration_Safe.sql').write_text(migration,encoding='utf-8')
print('Generated proposals only:',len(cols),'source columns;',len(keys) if isinstance(keys,list) else len(source['pk']),'keys;',len(fks),'FKs;',len(indexes),'indexes.')
