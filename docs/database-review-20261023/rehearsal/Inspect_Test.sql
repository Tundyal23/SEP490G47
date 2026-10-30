SET NOCOUNT ON; SET XACT_ABORT ON;
IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS' THROW 51400,'Wrong server.',1;

IF DB_NAME()<>N'CareNestDB_Rehearsal_20261023_202657' OR DB_NAME()=N'CareNestDB' THROW 51407,'Rehearsal database only; original is forbidden.',1;
IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'CareNest.RehearsalRunId' AND CONVERT(nvarchar(128),value)=N'20261023_202657')
 THROW 51408,'Rehearsal marker mismatch.',1;

/* READ ONLY: catalog metadata and aggregate lengths/counts only.
   No migration, application startup, user identifiers, gateway IDs, secrets, or text data.
*/
SET NOCOUNT ON;
SET LOCK_TIMEOUT 15000;
IF DB_NAME()<>N'CareNestDB_Rehearsal_20261023_202657' THROW 51300,'Unexpected database.',1;
IF COALESCE(HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','VIEW DEFINITION'),0)<>1
 THROW 51301,'Metadata visibility required.',1;

SELECT
 CAST(SERVERPROPERTY('ServerName') AS nvarchar(128)) ServerName,
 CAST(SERVERPROPERTY('InstanceName') AS nvarchar(128)) InstanceName,
 CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128)) ProductVersion,
 CAST(SERVERPROPERTY('Edition') AS nvarchar(128)) Edition,
 DB_NAME() DatabaseName,SYSUTCDATETIME() CapturedAtUtc,
 JSON_QUERY((SELECT name,compatibility_level,collation_name,state_desc,recovery_model_desc,
 is_read_committed_snapshot_on,snapshot_isolation_state_desc,page_verify_option_desc
 FROM sys.databases WHERE database_id=DB_ID() FOR JSON PATH)) DatabaseOptions,
 JSON_QUERY((SELECT s.name SchemaName,t.name TableName,
 (SELECT SUM(p.rows) FROM sys.partitions p WHERE p.object_id=t.object_id AND p.index_id IN(0,1)) ApproximateRows,
 JSON_QUERY((SELECT c.name ColumnName,TYPE_NAME(c.user_type_id) TypeName,c.max_length ByteLength,c.precision PrecisionValue,c.scale ScaleValue,c.is_nullable IsNullable,c.is_computed IsComputed,c.is_identity IsIdentity,d.name DefaultName,d.definition DefaultDefinition
 FROM sys.columns c LEFT JOIN sys.default_constraints d ON d.object_id=c.default_object_id
 WHERE c.object_id=t.object_id ORDER BY c.column_id FOR JSON PATH)) Columns,
 JSON_QUERY((SELECT i.name IndexName,i.type_desc TypeDescription,i.is_unique IsUnique,i.is_primary_key IsPrimaryKey,i.is_unique_constraint IsUniqueConstraint,i.is_disabled IsDisabled,i.ignore_dup_key IgnoreDuplicateKey,i.filter_definition FilterDefinition,
 JSON_QUERY((SELECT c.name ColumnName,ic.key_ordinal KeyOrdinal,ic.is_descending_key IsDescending,ic.is_included_column IsIncluded FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id ORDER BY ic.index_column_id FOR JSON PATH)) Columns
 FROM sys.indexes i WHERE i.object_id=t.object_id AND i.index_id>0 FOR JSON PATH)) Indexes,
 JSON_QUERY((SELECT fk.name ConstraintName,OBJECT_SCHEMA_NAME(fk.referenced_object_id) ParentSchema,OBJECT_NAME(fk.referenced_object_id) ParentTable,fk.delete_referential_action_desc DeleteAction,fk.update_referential_action_desc UpdateAction,fk.is_disabled IsDisabled,fk.is_not_trusted IsNotTrusted,
 JSON_QUERY((SELECT COL_NAME(fc.parent_object_id,fc.parent_column_id) ChildColumn,COL_NAME(fc.referenced_object_id,fc.referenced_column_id) ParentColumn FROM sys.foreign_key_columns fc WHERE fc.constraint_object_id=fk.object_id ORDER BY fc.constraint_column_id FOR JSON PATH)) Columns
 FROM sys.foreign_keys fk WHERE fk.parent_object_id=t.object_id FOR JSON PATH)) ForeignKeys,
 JSON_QUERY((SELECT cc.name ConstraintName,cc.definition Definition,cc.is_disabled IsDisabled,cc.is_not_trusted IsNotTrusted FROM sys.check_constraints cc WHERE cc.parent_object_id=t.object_id FOR JSON PATH)) CheckConstraints
 FROM sys.tables t JOIN sys.schemas s ON s.schema_id=t.schema_id WHERE t.is_ms_shipped=0 ORDER BY s.name,t.name FOR JSON PATH)) Tables,
 JSON_QUERY((SELECT SCHEMA_NAME(o.schema_id) SchemaName,o.name ObjectName,o.type_desc TypeDescription,OBJECTPROPERTY(o.object_id,'IsEncrypted') IsEncrypted,sm.definition Definition
 FROM sys.objects o LEFT JOIN sys.sql_modules sm ON sm.object_id=o.object_id WHERE o.is_ms_shipped=0 AND o.type IN('P','PC','V','FN','IF','TF','FS','FT','TR','TA') FOR JSON PATH)) Modules
FOR JSON PATH,WITHOUT_ARRAY_WRAPPER;
