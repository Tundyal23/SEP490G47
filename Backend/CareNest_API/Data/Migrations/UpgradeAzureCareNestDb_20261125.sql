-- CareNestDB schema upgrade for the Azure schema exported on 2026-11-25.
-- Run in the TARGET DATABASE after taking and verifying a database backup.
-- This script does not create a database, remove data, or modify __EFMigrationsHistory.
-- It is intentionally idempotent. Review the final SELECT before considering it complete.

SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @lockResult int;
    EXEC @lockResult = sys.sp_getapplock
        @Resource = N'CareNest.SchemaUpgrade.20261125',
        @LockMode = N'Exclusive',
        @LockOwner = N'Transaction',
        @LockTimeout = 10000;
    IF @lockResult < 0
        THROW 51000, 'Could not acquire the CareNest schema upgrade lock.', 1;

    IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
       OR OBJECT_ID(N'dbo.UserRoles', N'U') IS NULL
       OR OBJECT_ID(N'dbo.Reports', N'U') IS NULL
       OR OBJECT_ID(N'dbo.VerificationRequests', N'U') IS NULL
       OR OBJECT_ID(N'dbo.CaregiverCertificates', N'U') IS NULL
       OR OBJECT_ID(N'dbo.CareTaskEvidences', N'U') IS NULL
       OR OBJECT_ID(N'dbo.CareTaskTemplates', N'U') IS NULL
       OR OBJECT_ID(N'dbo.CustomerSupportRequests', N'U') IS NULL
       OR OBJECT_ID(N'dbo.Permissions', N'U') IS NULL
       OR OBJECT_ID(N'dbo.RolePermissions', N'U') IS NULL
        THROW 51001, 'Target database is missing a required existing CareNest table.', 1;

    -- Refuse to create unique indexes over conflicting existing data.
    IF EXISTS (SELECT 1 FROM dbo.UserRoles WHERE IsDeleted = 0 GROUP BY UserId HAVING COUNT(*) > 1)
        THROW 51002, 'Multiple active UserRoles exist for a user. Resolve them before creating the unique index.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Permissions GROUP BY Code HAVING COUNT(*) > 1)
        THROW 51003, 'Duplicate Permissions.Code values exist.', 1;
    IF EXISTS (SELECT 1 FROM dbo.RolePermissions GROUP BY RoleId, PermissionId HAVING COUNT(*) > 1)
        THROW 51004, 'Duplicate RolePermissions pairs exist.', 1;
    IF EXISTS (
        SELECT 1 FROM dbo.CareTaskEvidences WHERE IsDeleted = 0
        GROUP BY StorageProvider, StorageKey HAVING COUNT(*) > 1
    )
        THROW 51005, 'Duplicate active care-task evidence storage keys exist.', 1;

    -- Reports: the current backend model has nine columns not present in the Azure export.
    IF COL_LENGTH(N'dbo.Reports', N'Severity') IS NULL
        ALTER TABLE dbo.Reports ADD Severity int NOT NULL
            CONSTRAINT DF_Reports_Severity DEFAULT (0) WITH VALUES;
    IF COL_LENGTH(N'dbo.Reports', N'EscalatedBy') IS NULL
        ALTER TABLE dbo.Reports ADD EscalatedBy uniqueidentifier NULL;
    IF COL_LENGTH(N'dbo.Reports', N'EscalatedAt') IS NULL
        ALTER TABLE dbo.Reports ADD EscalatedAt datetime2(7) NULL;
    IF COL_LENGTH(N'dbo.Reports', N'EscalationReason') IS NULL
        ALTER TABLE dbo.Reports ADD EscalationReason nvarchar(1000) NULL;
    IF COL_LENGTH(N'dbo.Reports', N'ModeratorRecommendation') IS NULL
        ALTER TABLE dbo.Reports ADD ModeratorRecommendation nvarchar(1000) NULL;
    IF COL_LENGTH(N'dbo.Reports', N'ManagerDecision') IS NULL
        ALTER TABLE dbo.Reports ADD ManagerDecision nvarchar(50) NULL;
    IF COL_LENGTH(N'dbo.Reports', N'ManagerDecisionNote') IS NULL
        ALTER TABLE dbo.Reports ADD ManagerDecisionNote nvarchar(1000) NULL;
    IF COL_LENGTH(N'dbo.Reports', N'ManagerDecidedBy') IS NULL
        ALTER TABLE dbo.Reports ADD ManagerDecidedBy uniqueidentifier NULL;
    IF COL_LENGTH(N'dbo.Reports', N'ManagerDecidedAt') IS NULL
        ALTER TABLE dbo.Reports ADD ManagerDecidedAt datetime2(7) NULL;

    IF NOT EXISTS (
        SELECT 1 FROM sys.default_constraints
        WHERE parent_object_id = OBJECT_ID(N'dbo.Reports')
          AND parent_column_id = COLUMNPROPERTY(OBJECT_ID(N'dbo.Reports'), N'Severity', 'ColumnId')
    )
        EXEC(N'ALTER TABLE dbo.Reports ADD CONSTRAINT DF_Reports_Severity DEFAULT (0) FOR Severity;');

    IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID(N'dbo.Reports') AND name = N'CK_Reports_Severity')
        EXEC(N'ALTER TABLE dbo.Reports WITH CHECK ADD CONSTRAINT CK_Reports_Severity CHECK (Severity IN (0, 1, 2));');

    -- Link a certificate verification request to the certificate being reviewed.
    IF COL_LENGTH(N'dbo.VerificationRequests', N'CaregiverCertificateId') IS NULL
        ALTER TABLE dbo.VerificationRequests ADD CaregiverCertificateId uniqueidentifier NULL;

    -- FCM registration table, matching AddUserPushDevicesForFcm migration.
    IF OBJECT_ID(N'dbo.UserPushDevices', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.UserPushDevices (
            Id uniqueidentifier NOT NULL CONSTRAINT DF_UserPushDevices_Id DEFAULT (newid()),
            UserId uniqueidentifier NOT NULL,
            Token nvarchar(max) NOT NULL,
            TokenHash char(64) NOT NULL,
            Platform nvarchar(30) NOT NULL,
            IsActive bit NOT NULL,
            CreatedAt datetime2(7) NOT NULL CONSTRAINT DF_UserPushDevices_CreatedAt DEFAULT (getutcdate()),
            LastSeenAt datetime2(7) NOT NULL CONSTRAINT DF_UserPushDevices_LastSeenAt DEFAULT (getutcdate()),
            DeactivatedAt datetime2(7) NULL,
            IsDeleted bit NOT NULL,
            CONSTRAINT PK_UserPushDevices PRIMARY KEY (Id)
        );
    END;

    -- Widen text columns where the EF model permits more characters than the old DB.
    -- Never shrink a column that is already wider. StorageKey is handled separately below.
    DECLARE @widen TABLE (TableName sysname, ColumnName sysname, TargetChars int);
    INSERT INTO @widen (TableName, ColumnName, TargetChars) VALUES
        (N'CareTaskEvidences', N'FileName', 510),
        (N'CareTaskEvidences', N'MimeType', 200),
        (N'CareTaskEvidences', N'StorageProvider', 100),
        (N'CareTaskOccurrences', N'CompletionNote', 2000),
        (N'CareTaskStatusHistories', N'ActionType', 100),
        (N'CareTaskStatusHistories', N'Note', 2000),
        (N'CareTaskTemplates', N'Description', 2000),
        (N'CareTaskTemplates', N'TimeZoneId', 200),
        (N'CareTaskTemplates', N'Title', 400),
        (N'CustomerSupportRequests', N'Category', 100),
        (N'CustomerSupportRequests', N'RelatedEntityType', 100),
        (N'CustomerSupportRequests', N'Subject', 400);

    DECLARE @table sysname, @column sysname, @targetChars int;
    DECLARE @length smallint, @nullable bit, @sql nvarchar(max);
    DECLARE @defaultName sysname, @defaultDefinition nvarchar(max);
    DECLARE widen_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT TableName, ColumnName, TargetChars FROM @widen;
    OPEN widen_cursor;
    FETCH NEXT FROM widen_cursor INTO @table, @column, @targetChars;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @length = NULL, @nullable = NULL, @defaultName = NULL, @defaultDefinition = NULL;
        SELECT @length = c.max_length, @nullable = c.is_nullable,
               @defaultName = d.name, @defaultDefinition = d.definition
        FROM sys.columns AS c
        JOIN sys.types AS t ON t.user_type_id = c.user_type_id
        LEFT JOIN sys.default_constraints AS d
          ON d.parent_object_id = c.object_id AND d.parent_column_id = c.column_id
        WHERE c.object_id = OBJECT_ID(N'dbo.' + @table)
          AND c.name = @column AND t.name = N'nvarchar';

        IF @length IS NULL
            THROW 51006, 'An expected NVARCHAR column is missing or has another type.', 1;

        IF @length <> -1 AND @length < @targetChars * 2
        BEGIN
            -- This existing unique index includes StorageProvider as a key column.
            IF @table = N'CareTaskEvidences' AND @column = N'StorageProvider'
               AND EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CareTaskEvidences') AND name = N'UQ_CareTaskEvidences_StorageKey')
                DROP INDEX UQ_CareTaskEvidences_StorageKey ON dbo.CareTaskEvidences;

            IF @defaultName IS NOT NULL
            BEGIN
                SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@table) + N' DROP CONSTRAINT ' + QUOTENAME(@defaultName) + N';';
                EXEC sys.sp_executesql @sql;
            END;

            SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@table) + N' ALTER COLUMN ' + QUOTENAME(@column)
                + N' nvarchar(' + CONVERT(nvarchar(10), @targetChars) + N') '
                + CASE WHEN @nullable = 1 THEN N'NULL' ELSE N'NOT NULL' END + N';';
            EXEC sys.sp_executesql @sql;

            IF @defaultName IS NOT NULL
            BEGIN
                SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@table) + N' ADD CONSTRAINT '
                    + QUOTENAME(@defaultName) + N' DEFAULT ' + @defaultDefinition + N' FOR ' + QUOTENAME(@column) + N';';
                EXEC sys.sp_executesql @sql;
            END;
        END;
        FETCH NEXT FROM widen_cursor INTO @table, @column, @targetChars;
    END;
    CLOSE widen_cursor;
    DEALLOCATE widen_cursor;

    -- Keep StorageKey at NVARCHAR(500): the existing unique index also keys on
    -- StorageProvider. The application-generated value is short; widening the
    -- indexed key to NVARCHAR(1000) would exceed SQL Server's index-key budget.
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CareTaskEvidences') AND name = N'UQ_CareTaskEvidences_StorageKey')
        EXEC(N'CREATE UNIQUE INDEX UQ_CareTaskEvidences_StorageKey ON dbo.CareTaskEvidences (StorageProvider, StorageKey) WHERE IsDeleted = 0;');

    -- Missing indexes from the local database. Each statement is independently repeatable.
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.AuditLogs') AND name = N'IX_AuditLogs_EntityType_EntityId_CreatedAt')
        EXEC(N'CREATE INDEX IX_AuditLogs_EntityType_EntityId_CreatedAt ON dbo.AuditLogs (EntityType, EntityId, CreatedAt DESC) WHERE IsDeleted = 0;');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Reports') AND name = N'IX_Reports_EscalatedBy')
        EXEC(N'CREATE INDEX IX_Reports_EscalatedBy ON dbo.Reports (EscalatedBy);');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Reports') AND name = N'IX_Reports_ManagerDecidedBy')
        EXEC(N'CREATE INDEX IX_Reports_ManagerDecidedBy ON dbo.Reports (ManagerDecidedBy);');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Reports') AND name = N'IX_Reports_Status_Severity_CreatedAt')
        EXEC(N'CREATE INDEX IX_Reports_Status_Severity_CreatedAt ON dbo.Reports (Status, Severity, CreatedAt DESC) WHERE IsDeleted = 0;');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.VerificationRequests') AND name = N'IX_VerificationRequests_CaregiverCertificateId_Status')
        EXEC(N'CREATE INDEX IX_VerificationRequests_CaregiverCertificateId_Status ON dbo.VerificationRequests (CaregiverCertificateId, Status) WHERE IsDeleted = 0;');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.UserPushDevices') AND name = N'IX_UserPushDevices_UserId_IsActive')
        EXEC(N'CREATE INDEX IX_UserPushDevices_UserId_IsActive ON dbo.UserPushDevices (UserId, IsActive) WHERE IsDeleted = 0;');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.UserPushDevices') AND name = N'UQ_UserPushDevices_TokenHash')
        EXEC(N'CREATE UNIQUE INDEX UQ_UserPushDevices_TokenHash ON dbo.UserPushDevices (TokenHash) WHERE IsDeleted = 0;');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.UserRoles') AND name = N'UQ_UserRoles_OneActiveRole')
        EXEC(N'CREATE UNIQUE INDEX UQ_UserRoles_OneActiveRole ON dbo.UserRoles (UserId) WHERE IsDeleted = 0;');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Permissions') AND name = N'UQ_Permissions_Code')
        EXEC(N'CREATE UNIQUE INDEX UQ_Permissions_Code ON dbo.Permissions (Code);');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.RolePermissions') AND name = N'UQ_RolePermissions_RoleId_PermissionId')
        EXEC(N'CREATE UNIQUE INDEX UQ_RolePermissions_RoleId_PermissionId ON dbo.RolePermissions (RoleId, PermissionId);');

    -- Missing relationships. WITH CHECK validates any pre-existing rows.
    IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'dbo.Reports') AND name = N'FK_Reports_EscalatedBy')
        EXEC(N'ALTER TABLE dbo.Reports WITH CHECK ADD CONSTRAINT FK_Reports_EscalatedBy FOREIGN KEY (EscalatedBy) REFERENCES dbo.Users (Id);');
    IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'dbo.Reports') AND name = N'FK_Reports_ManagerDecidedBy')
        EXEC(N'ALTER TABLE dbo.Reports WITH CHECK ADD CONSTRAINT FK_Reports_ManagerDecidedBy FOREIGN KEY (ManagerDecidedBy) REFERENCES dbo.Users (Id);');
    IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'dbo.VerificationRequests') AND name = N'FK_VerificationRequests_CaregiverCertificates')
        EXEC(N'ALTER TABLE dbo.VerificationRequests WITH CHECK ADD CONSTRAINT FK_VerificationRequests_CaregiverCertificates FOREIGN KEY (CaregiverCertificateId) REFERENCES dbo.CaregiverCertificates (Id);');
    IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'dbo.UserPushDevices') AND name = N'FK_UserPushDevices_Users')
        EXEC(N'ALTER TABLE dbo.UserPushDevices WITH CHECK ADD CONSTRAINT FK_UserPushDevices_Users FOREIGN KEY (UserId) REFERENCES dbo.Users (Id) ON DELETE CASCADE;');

    COMMIT TRANSACTION;
    PRINT N'CareNest schema upgrade completed.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT DB_NAME() AS DatabaseName,
       OBJECT_ID(N'dbo.UserPushDevices', N'U') AS UserPushDevicesObjectId,
       COL_LENGTH(N'dbo.Reports', N'Severity') AS ReportsSeverityBytes,
       COL_LENGTH(N'dbo.VerificationRequests', N'CaregiverCertificateId') AS CertificateLinkBytes,
       (SELECT COUNT(*) FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.UserRoles') AND name = N'UQ_UserRoles_OneActiveRole') AS ActiveRoleUniqueIndexCount;
