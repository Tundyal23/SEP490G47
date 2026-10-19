/*
   CareNest role expansion and finance-reporting support.
   Safe to run after 20261013_ConsolidateAdminAndCustomerSupportRoles.sql.
*/
SET XACT_ABORT ON;
GO

SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO

BEGIN TRANSACTION;
GO

DECLARE @Now datetime2(7) = SYSUTCDATETIME();
DECLARE @AdminRoleId uniqueidentifier = '10000000-0000-0000-0000-000000000006';
DECLARE @FinanceStaffRoleId uniqueidentifier = '10000000-0000-0000-0000-000000000007';

IF EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Admin')
BEGIN
    UPDATE dbo.Roles
    SET IsDeleted = 0,
        Description = N'Quản trị hệ thống CareNest',
        UpdatedAt = @Now
    WHERE Name = N'Admin';

    SELECT @AdminRoleId = Id FROM dbo.Roles WHERE Name = N'Admin';
END
ELSE
BEGIN
    INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, IsDeleted)
    VALUES (@AdminRoleId, N'Admin', N'Quản trị hệ thống CareNest', @Now, 0);
END;

IF EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'FinanceStaff')
BEGIN
    UPDATE dbo.Roles
    SET IsDeleted = 0,
        Description = N'Nhân viên tài chính CareNest',
        UpdatedAt = @Now
    WHERE Name = N'FinanceStaff';

    SELECT @FinanceStaffRoleId = Id FROM dbo.Roles WHERE Name = N'FinanceStaff';
END
ELSE
BEGIN
    INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, IsDeleted)
    VALUES (@FinanceStaffRoleId, N'FinanceStaff', N'Nhân viên tài chính CareNest', @Now, 0);
END;

IF COL_LENGTH('dbo.Transactions', 'PaymentProvider') IS NULL
BEGIN
    ALTER TABLE dbo.Transactions
        ADD PaymentProvider int NOT NULL CONSTRAINT DF_Transactions_PaymentProvider DEFAULT ((0));
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Transactions') AND name = N'IX_Transactions_FinanceReport')
BEGIN
    CREATE NONCLUSTERED INDEX IX_Transactions_FinanceReport
        ON dbo.Transactions (PaymentProvider, Status, CompletedAt)
        WHERE IsDeleted = 0;
END;

UPDATE dbo.Permissions
SET IsDeleted = 0
WHERE Code IN (
    N'admin.account.manage',
    N'admin.audit_log.view',
    N'admin.master_data.manage',
    N'admin.announcement.manage',
    N'finance.subscription_plan.manage',
    N'finance.report.view');

INSERT INTO dbo.Permissions (Id, Code, Name, Description, Module, CreatedAt, IsDeleted)
SELECT NEWID(), source.Code, source.Name, source.Description, source.Module, @Now, 0
FROM (VALUES
    (N'admin.account.manage', N'Manage accounts and roles', N'Create, update, restore and assign account roles.', N'Administration'),
    (N'admin.audit_log.view', N'View audit logs', N'View system activity history.', N'Administration'),
    (N'admin.master_data.manage', N'Manage skills and contract templates', N'Manage system master data.', N'Administration'),
    (N'admin.announcement.manage', N'Manage system announcements', N'Create and publish system announcements.', N'Administration'),
    (N'finance.subscription_plan.manage', N'Manage subscription plans', N'Create, update, activate and order plans.', N'Finance'),
    (N'finance.report.view', N'View finance reports', N'View and export payment and subscription reports.', N'Finance')
) AS source(Code, Name, Description, Module)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Permissions permission WHERE permission.Code = source.Code);

UPDATE rolePermission
SET IsDeleted = 0
FROM dbo.RolePermissions rolePermission
JOIN (VALUES
    (@AdminRoleId, N'admin.account.manage'),
    (@AdminRoleId, N'admin.audit_log.view'),
    (@AdminRoleId, N'admin.master_data.manage'),
    (@AdminRoleId, N'admin.announcement.manage'),
    (@FinanceStaffRoleId, N'finance.subscription_plan.manage'),
    (@FinanceStaffRoleId, N'finance.report.view')
) AS assignment(RoleId, PermissionCode) ON assignment.RoleId = rolePermission.RoleId
JOIN dbo.Permissions permission ON permission.Code = assignment.PermissionCode
WHERE rolePermission.PermissionId = permission.Id;

INSERT INTO dbo.RolePermissions (Id, RoleId, PermissionId, CreatedAt, IsDeleted)
SELECT NEWID(), assignment.RoleId, permission.Id, @Now, 0
FROM (VALUES
    (@AdminRoleId, N'admin.account.manage'),
    (@AdminRoleId, N'admin.audit_log.view'),
    (@AdminRoleId, N'admin.master_data.manage'),
    (@AdminRoleId, N'admin.announcement.manage'),
    (@FinanceStaffRoleId, N'finance.subscription_plan.manage'),
    (@FinanceStaffRoleId, N'finance.report.view')
) AS assignment(RoleId, PermissionCode)
JOIN dbo.Permissions permission ON permission.Code = assignment.PermissionCode AND permission.IsDeleted = 0
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.RolePermissions rolePermission
    WHERE rolePermission.RoleId = assignment.RoleId
      AND rolePermission.PermissionId = permission.Id);

COMMIT TRANSACTION;
GO
