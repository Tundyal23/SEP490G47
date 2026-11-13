/*
  Retire the legacy CustomerSupport role without deleting support history.
  Run once against a local or Azure CareNest database after backing it up.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @Now datetime2(7) = SYSUTCDATETIME();
    DECLARE @RetiredAssignments TABLE (UserId uniqueidentifier PRIMARY KEY);

    INSERT INTO @RetiredAssignments (UserId)
    SELECT DISTINCT userRole.UserId
    FROM dbo.UserRoles AS userRole
    INNER JOIN dbo.Roles AS role ON role.Id = userRole.RoleId
    WHERE userRole.IsDeleted = 0
      AND role.Name IN (N'CustomerSupport', N'Customer Support');

    UPDATE userRole
    SET IsDeleted = 1,
        UpdatedAt = @Now
    FROM dbo.UserRoles AS userRole
    INNER JOIN dbo.Roles AS role ON role.Id = userRole.RoleId
    WHERE userRole.IsDeleted = 0
      AND role.Name IN (N'CustomerSupport', N'Customer Support');

    UPDATE [user]
    SET Status = 2,
        UpdatedAt = @Now
    FROM dbo.Users AS [user]
    INNER JOIN @RetiredAssignments AS retired ON retired.UserId = [user].Id
    WHERE [user].IsDeleted = 0
      AND NOT EXISTS
      (
          SELECT 1
          FROM dbo.UserRoles AS activeRole
          INNER JOIN dbo.Roles AS role ON role.Id = activeRole.RoleId
          WHERE activeRole.UserId = [user].Id
            AND activeRole.IsDeleted = 0
            AND role.IsDeleted = 0
      );

    UPDATE token
    SET IsRevoked = 1,
        RevokedAt = @Now,
        UpdatedAt = @Now
    FROM dbo.RefreshTokens AS token
    INNER JOIN @RetiredAssignments AS retired ON retired.UserId = token.UserId
    WHERE token.IsDeleted = 0
      AND token.IsRevoked = 0;

    IF OBJECT_ID(N'dbo.RolePermissions', N'U') IS NOT NULL
        UPDATE rolePermission
        SET IsDeleted = 1,
            UpdatedAt = @Now
        FROM dbo.RolePermissions AS rolePermission
        INNER JOIN dbo.Roles AS role ON role.Id = rolePermission.RoleId
        WHERE rolePermission.IsDeleted = 0
          AND role.Name IN (N'CustomerSupport', N'Customer Support');

    UPDATE dbo.Roles
    SET IsDeleted = 1,
        UpdatedAt = @Now
    WHERE IsDeleted = 0
      AND Name IN (N'CustomerSupport', N'Customer Support');

    INSERT INTO dbo.AuditLogs
        (Id, UserId, Action, EntityType, EntityId, NewValue, CreatedAt, IsDeleted)
    SELECT NEWID(), NULL, N'System.CustomerSupportRoleRetired', N'User', retired.UserId,
        N'{"action":"deactivated"}', @Now, 0
    FROM @RetiredAssignments AS retired;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
