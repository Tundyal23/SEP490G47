/*
    CareNest Azure SQL schema upgrade runner

    Purpose:
    - Upgrade the existing 39-table Azure CareNestDB schema to the current 50-table schema.
    - Preserve the database and its existing schema/data.
    - Do not load local demo data.

    How to run in SQL Server Management Studio:
    1. Open this file from the cloned CareNest repository.
    2. Connect the query window to the Azure database named CareNestDB.
    3. Select Query > SQLCMD Mode.
    4. Execute the whole file once with F5.

    The :r commands below make this a single runner while retaining the reviewed,
    individually idempotent migration scripts as the source of truth.
*/

/* Update this only if the repository is cloned somewhere other than C:\SEP490\CareNest. */
:setvar CareNestRoot "C:\SEP490\CareNest"

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF DB_NAME() <> N'CareNestDB'
    THROW 51000, 'Connect this script to the Azure database named CareNestDB before running it.', 1;
GO

PRINT N'Preflight passed. Starting CareNest schema upgrade.';
GO

/* Staff roles, permissions, support requests, and account-status history. */
:r $(CareNestRoot)\Database\Migrations\20260926_AddStaffRolesPermissionsAndSupport.sql
GO

/*
   The data-reset script removes lookup rows too. These three public-facing roles
   are required by registration and caregiver onboarding, but are not seeded by
   the staff-role migration above. No user account is created here.
*/
UPDATE dbo.Roles
SET IsDeleted = 0,
    UpdatedAt = SYSUTCDATETIME()
WHERE Name IN (N'Family', N'Caregiver', N'Moderator')
  AND IsDeleted = 1;

INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, IsDeleted)
SELECT NEWID(), source.Name, source.Description, SYSUTCDATETIME(), 0
FROM (VALUES
    (N'Family', N'Gia dinh dang yeu cau cham soc.'),
    (N'Caregiver', N'Nguoi cung cap dich vu cham soc.'),
    (N'Moderator', N'Nguoi kiem duyet ho so va noi dung.')
) AS source(Name, Description)
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Roles AS role
    WHERE role.Name = source.Name
);
GO

/* Care task templates, occurrences, evidence, and related message columns. */
:r $(CareNestRoot)\Database\Migrations\20261001_AddCareTaskTracking.sql
GO

/* Login protection columns and system configuration defaults. */
:r $(CareNestRoot)\Database\Migrations\20261011_AddSystemConfigurationAndLoginProtection.sql
GO

/* Booking and contract signature fields. */
:r $(CareNestRoot)\Database\Migrations\20261012_AddBookingCareArrangement.sql
GO

/* Contract schedule slots. */
:r $(CareNestRoot)\Database\Migrations\20261013_AddContractScheduleSlots.sql
GO

/*
   Do not execute 20261013_ConsolidateAdminAndCustomerSupportRoles.sql here.
   That migration changes existing user-role assignments and is inappropriate for
   the empty Azure data set. This creates only its audit table so the schema is complete.
*/
IF OBJECT_ID(N'dbo.RoleConsolidationUserRoleBackup', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.RoleConsolidationUserRoleBackup
    (
        UserRoleId uniqueidentifier NOT NULL
            CONSTRAINT PK_RoleConsolidationUserRoleBackup PRIMARY KEY,
        UserId uniqueidentifier NOT NULL,
        OldRoleId uniqueidentifier NOT NULL,
        OldRoleName nvarchar(50) NOT NULL,
        PreviousUserStatus int NOT NULL,
        PreviousUserIsDeleted bit NOT NULL,
        MigrationAction nvarchar(50) NOT NULL,
        MigratedAtUtc datetime2(7) NOT NULL
    );
END;
GO

/* Admin/finance role support and Transactions.PaymentProvider. */
:r $(CareNestRoot)\Database\Migrations\20261014_AddAdminFinanceStaffAndFinanceReporting.sql
GO

/* Payment webhook idempotency: RowVersion and unique payment indexes. */
:r $(CareNestRoot)\Backend\DatabaseScripts\20261020_payment_idempotency.sql
GO

/* Post-run validation: fail loudly if a required schema object is missing. */
DECLARE @RequiredTables table (Name sysname NOT NULL PRIMARY KEY);

INSERT INTO @RequiredTables (Name)
VALUES
    (N'Permissions'),
    (N'RolePermissions'),
    (N'CustomerSupportRequests'),
    (N'CustomerSupportRequestNotes'),
    (N'UserAccountStatusHistories'),
    (N'CareTaskTemplates'),
    (N'CareTaskOccurrences'),
    (N'CareTaskEvidences'),
    (N'CareTaskStatusHistories'),
    (N'ContractScheduleSlots'),
    (N'RoleConsolidationUserRoleBackup');

IF EXISTS
(
    SELECT 1
    FROM @RequiredTables AS expected
    WHERE OBJECT_ID(N'dbo.' + QUOTENAME(expected.Name), N'U') IS NULL
)
    THROW 51001, 'Schema upgrade finished with required tables missing. Review the preceding error.', 1;

IF COL_LENGTH(N'dbo.Users', N'FailedLoginCount') IS NULL
   OR COL_LENGTH(N'dbo.Users', N'LockedUntilUtc') IS NULL
   OR COL_LENGTH(N'dbo.BookingRecords', N'AgreedRate') IS NULL
   OR COL_LENGTH(N'dbo.Contracts', N'FamilySignedAt') IS NULL
   OR COL_LENGTH(N'dbo.Transactions', N'PaymentProvider') IS NULL
   OR COL_LENGTH(N'dbo.Transactions', N'RowVersion') IS NULL
    THROW 51002, 'Schema upgrade finished with required columns missing. Review the preceding error.', 1;

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Transactions')
      AND name = N'UX_Transactions_PaymentGatewayTransactionId'
)
    THROW 51003, 'The payment transaction idempotency index was not created.', 1;

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.UserSubscriptions')
      AND name = N'UX_UserSubscriptions_PaymentTransactionId'
)
    THROW 51004, 'The subscription payment idempotency index was not created.', 1;

SELECT
    DB_NAME() AS DatabaseName,
    (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0) AS UserTableCount,
    (SELECT COUNT(*) FROM dbo.Roles WHERE IsDeleted = 0) AS ActiveRoleCount,
    (SELECT COUNT(*) FROM dbo.Permissions WHERE IsDeleted = 0) AS ActivePermissionCount,
    N'CareNest Azure SQL schema upgrade completed successfully.' AS Result;
GO
