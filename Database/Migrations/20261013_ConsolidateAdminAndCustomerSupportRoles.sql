/*
  CareNest role consolidation for SQL Server / Azure SQL.
  Review the CustomerSupport-to-Moderator allow-list before execution.
  Back up the database before applying this migration to a shared environment.
  This script keeps all legacy business and support rows.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;

DECLARE @SupportModeratorAllowList TABLE (UserId uniqueidentifier PRIMARY KEY);
-- Add approved users only, for example:
-- INSERT INTO @SupportModeratorAllowList (UserId) VALUES ('00000000-0000-0000-0000-000000000000');

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @Now datetime2(7) = SYSUTCDATETIME();
    DECLARE @ManagerRoleId uniqueidentifier;
    DECLARE @ModeratorRoleId uniqueidentifier;

    IF OBJECT_ID(N'dbo.RolePermissions', N'U') IS NULL OR OBJECT_ID(N'dbo.Permissions', N'U') IS NULL
        THROW 51000, 'Apply the staff-role and permission migration before role consolidation.', 1;

    IF OBJECT_ID(N'dbo.RoleConsolidationUserRoleBackup', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.RoleConsolidationUserRoleBackup
        (
            UserRoleId uniqueidentifier NOT NULL CONSTRAINT PK_RoleConsolidationUserRoleBackup PRIMARY KEY,
            UserId uniqueidentifier NOT NULL,
            OldRoleId uniqueidentifier NOT NULL,
            OldRoleName nvarchar(50) NOT NULL,
            PreviousUserStatus int NOT NULL,
            PreviousUserIsDeleted bit NOT NULL,
            MigrationAction nvarchar(50) NOT NULL,
            MigratedAtUtc datetime2(7) NOT NULL
        );
    END;

    UPDATE dbo.Roles SET IsDeleted = 0, UpdatedAt = @Now
    WHERE Name IN (N'Family', N'Caregiver', N'Moderator', N'Manager') AND IsDeleted = 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Manager')
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, IsDeleted)
        VALUES (NEWID(), N'Manager', N'Quan ly nghiep vu va tai khoan CareNest', @Now, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Moderator')
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, IsDeleted)
        VALUES (NEWID(), N'Moderator', N'Kiem duyet CareNest', @Now, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Family' AND IsDeleted = 0)
        THROW 51001, 'Active Family role is missing.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Caregiver' AND IsDeleted = 0)
        THROW 51002, 'Active Caregiver role is missing.', 1;

    SELECT @ManagerRoleId = Id FROM dbo.Roles WHERE Name = N'Manager' AND IsDeleted = 0;
    SELECT @ModeratorRoleId = Id FROM dbo.Roles WHERE Name = N'Moderator' AND IsDeleted = 0;

    IF EXISTS (
        SELECT 1 FROM @SupportModeratorAllowList allowed
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.UserRoles ur
            JOIN dbo.Roles r ON r.Id = ur.RoleId
            WHERE ur.UserId = allowed.UserId AND ur.IsDeleted = 0
              AND r.IsDeleted = 0 AND r.Name IN (N'CustomerSupport', N'Customer Support')))
        THROW 51003, 'Allow-list contains a user without an active Customer Support role.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.UserRoles oldLink
        JOIN dbo.Roles oldRole ON oldRole.Id = oldLink.RoleId
        JOIN dbo.UserRoles otherLink ON otherLink.UserId = oldLink.UserId AND otherLink.Id <> oldLink.Id AND otherLink.IsDeleted = 0
        JOIN dbo.Roles otherRole ON otherRole.Id = otherLink.RoleId AND otherRole.IsDeleted = 0
        WHERE oldLink.IsDeleted = 0 AND oldRole.Name IN (N'Admin', N'CustomerSupport', N'Customer Support')
          AND otherRole.Name NOT IN (N'Admin', N'CustomerSupport', N'Customer Support'))
        THROW 51004, 'Mixed legacy and active roles require manual review before migration.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.UserRoles ur
        JOIN dbo.Roles r ON r.Id = ur.RoleId
        WHERE ur.IsDeleted = 0 AND r.Name IN (N'Admin', N'CustomerSupport', N'Customer Support')
        GROUP BY ur.UserId HAVING COUNT(DISTINCT r.Name) > 1)
        THROW 51007, 'Users with multiple legacy roles require manual review before migration.', 1;

    INSERT INTO dbo.RoleConsolidationUserRoleBackup
        (UserRoleId, UserId, OldRoleId, OldRoleName, PreviousUserStatus,
         PreviousUserIsDeleted, MigrationAction, MigratedAtUtc)
    SELECT ur.Id, ur.UserId, ur.RoleId, r.Name, u.Status, u.IsDeleted,
        CASE WHEN r.Name = N'Admin' THEN N'ToManager'
             WHEN EXISTS (SELECT 1 FROM @SupportModeratorAllowList allowed WHERE allowed.UserId = ur.UserId)
                THEN N'ToModerator'
             ELSE N'Deactivate' END,
        @Now
    FROM dbo.UserRoles ur
    JOIN dbo.Roles r ON r.Id = ur.RoleId
    JOIN dbo.Users u ON u.Id = ur.UserId
    WHERE ur.IsDeleted = 0 AND r.Name IN (N'Admin', N'CustomerSupport', N'Customer Support')
      AND NOT EXISTS (SELECT 1 FROM dbo.RoleConsolidationUserRoleBackup saved WHERE saved.UserRoleId = ur.Id);

    INSERT INTO dbo.UserRoles (Id, UserId, RoleId, CreatedAt, IsDeleted)
    SELECT NEWID(), saved.UserId,
        CASE WHEN saved.MigrationAction = N'ToManager' THEN @ManagerRoleId ELSE @ModeratorRoleId END,
        @Now, 0
    FROM dbo.RoleConsolidationUserRoleBackup saved
    JOIN dbo.UserRoles oldLink ON oldLink.Id = saved.UserRoleId AND oldLink.IsDeleted = 0
    WHERE saved.MigrationAction IN (N'ToManager', N'ToModerator')
      AND NOT EXISTS (
          SELECT 1 FROM dbo.UserRoles currentLink
          WHERE currentLink.UserId = saved.UserId AND currentLink.IsDeleted = 0
            AND currentLink.RoleId = CASE WHEN saved.MigrationAction = N'ToManager'
                THEN @ManagerRoleId ELSE @ModeratorRoleId END);

    UPDATE u SET Status = 2, UpdatedAt = @Now
    FROM dbo.Users u
    JOIN dbo.RoleConsolidationUserRoleBackup saved ON saved.UserId = u.Id
    JOIN dbo.UserRoles oldLink ON oldLink.Id = saved.UserRoleId AND oldLink.IsDeleted = 0
    WHERE saved.MigrationAction = N'Deactivate' AND u.IsDeleted = 0;

    UPDATE ur SET IsDeleted = 1, UpdatedAt = @Now
    FROM dbo.UserRoles ur
    JOIN dbo.Roles r ON r.Id = ur.RoleId
    WHERE ur.IsDeleted = 0 AND r.Name IN (N'Admin', N'CustomerSupport', N'Customer Support');

    UPDATE token SET IsRevoked = 1, RevokedAt = @Now, UpdatedAt = @Now
    FROM dbo.RefreshTokens token
    WHERE token.IsRevoked = 0 AND token.IsDeleted = 0
      AND EXISTS (SELECT 1 FROM dbo.RoleConsolidationUserRoleBackup saved WHERE saved.UserId = token.UserId);

    UPDATE dbo.Roles SET IsDeleted = 1, UpdatedAt = @Now
    WHERE Name IN (N'Admin', N'CustomerSupport', N'Customer Support') AND IsDeleted = 0;

    UPDATE rp SET IsDeleted = 1, UpdatedAt = @Now
    FROM dbo.RolePermissions rp
    JOIN dbo.Roles r ON r.Id = rp.RoleId
    WHERE r.Name IN (N'Admin', N'CustomerSupport', N'Customer Support') AND rp.IsDeleted = 0;

    INSERT INTO dbo.Permissions (Id, Code, Name, Description, Module, CreatedAt, IsDeleted)
    SELECT NEWID(), source.Code, source.Name, source.Description, source.Module, @Now, 0
    FROM (VALUES
        (N'manager.account.manage', N'Manage accounts and roles', N'Create, edit, deactivate and assign accounts.', N'Management'),
        (N'manager.audit_log.view', N'View audit logs', N'View system audit history.', N'Management'),
        (N'manager.skill.manage', N'Manage skills', N'Edit care skills.', N'Management'),
        (N'manager.contract_template.manage', N'Manage contract templates', N'Edit contract templates.', N'Management'),
        (N'manager.announcement.manage', N'Manage announcements', N'Send system announcements.', N'Management'),
        (N'moderation.account_status.manage', N'Moderate account status', N'Lock or unlock Family and Caregiver accounts.', N'Moderation')
    ) source(Code, Name, Description, Module)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Permissions p WHERE p.Code = source.Code);

    UPDATE dbo.Permissions SET IsDeleted = 0, UpdatedAt = @Now
    WHERE Code IN (N'manager.account.manage', N'manager.audit_log.view', N'manager.skill.manage',
                   N'manager.contract_template.manage', N'manager.announcement.manage',
                   N'moderation.account_status.manage') AND IsDeleted = 1;

    UPDATE p SET IsDeleted = 1, UpdatedAt = @Now
    FROM dbo.Permissions p
    WHERE p.IsDeleted = 0 AND (
        p.Code LIKE N'admin.%' OR p.Code LIKE N'support.%' OR p.Code = N'notification.support.send'
        OR p.Code IN (N'manager.application_hiring.manage', N'manager.contract.manage',
                      N'manager.report_oversight', N'manager.support_oversight'));

    UPDATE rp SET IsDeleted = 1, UpdatedAt = @Now
    FROM dbo.RolePermissions rp
    JOIN dbo.Permissions p ON p.Id = rp.PermissionId
    WHERE rp.IsDeleted = 0 AND (
        p.IsDeleted = 1 OR
        (rp.RoleId = @ManagerRoleId AND p.Module IN (N'Moderation', N'CustomerSupport')));

    UPDATE rp SET IsDeleted = 0, UpdatedAt = @Now
    FROM dbo.RolePermissions rp
    JOIN dbo.Permissions p ON p.Id = rp.PermissionId
    WHERE rp.RoleId = @ManagerRoleId AND p.IsDeleted = 0
      AND p.Code IN (N'manager.account.manage', N'manager.audit_log.view', N'manager.skill.manage',
                     N'manager.contract_template.manage', N'manager.announcement.manage');

    INSERT INTO dbo.RolePermissions (Id, RoleId, PermissionId, CreatedAt, IsDeleted)
    SELECT NEWID(), @ManagerRoleId, p.Id, @Now, 0
    FROM dbo.Permissions p
    WHERE p.IsDeleted = 0
      AND p.Code IN (N'manager.account.manage', N'manager.audit_log.view', N'manager.skill.manage',
                     N'manager.contract_template.manage', N'manager.announcement.manage')
      AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions rp WHERE rp.RoleId = @ManagerRoleId AND rp.PermissionId = p.Id);

    UPDATE rp SET IsDeleted = 0, UpdatedAt = @Now
    FROM dbo.RolePermissions rp
    JOIN dbo.Permissions p ON p.Id = rp.PermissionId
    WHERE rp.RoleId = @ModeratorRoleId AND p.Code = N'moderation.account_status.manage';

    INSERT INTO dbo.RolePermissions (Id, RoleId, PermissionId, CreatedAt, IsDeleted)
    SELECT NEWID(), @ModeratorRoleId, p.Id, @Now, 0
    FROM dbo.Permissions p
    WHERE p.Code = N'moderation.account_status.manage'
      AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions rp WHERE rp.RoleId = @ModeratorRoleId AND rp.PermissionId = p.Id);

    INSERT INTO dbo.AuditLogs (Id, UserId, Action, EntityType, EntityId, OldValue, NewValue, CreatedAt, IsDeleted)
    SELECT NEWID(), NULL, N'System.RoleConsolidation', N'User', saved.UserId,
        CONCAT(N'{"role":"', saved.OldRoleName, N'","status":', saved.PreviousUserStatus, N'}'),
        CONCAT(N'{"action":"', saved.MigrationAction, N'"}'), @Now, 0
    FROM dbo.RoleConsolidationUserRoleBackup saved
    WHERE saved.MigratedAtUtc = @Now;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.Users u
        JOIN dbo.UserRoles ur ON ur.UserId = u.Id AND ur.IsDeleted = 0
        WHERE ur.RoleId = @ManagerRoleId AND u.IsDeleted = 0 AND u.Status = 1)
        THROW 51005, 'Migration would leave no active Manager.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.UserRoles ur
        JOIN dbo.Roles r ON r.Id = ur.RoleId
        WHERE ur.IsDeleted = 0 AND r.Name IN (N'Admin', N'CustomerSupport', N'Customer Support'))
        THROW 51006, 'Retired role assignments remain active.', 1;

    COMMIT TRANSACTION;
    SELECT N'Role consolidation completed.' AS Result;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
