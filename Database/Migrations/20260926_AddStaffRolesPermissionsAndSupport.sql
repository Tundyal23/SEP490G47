/*
  CareNest staff roles, permissions, customer support, and account-status history.
  Compatible with SQL Server and Azure SQL Database.
  Safe to run once on an existing database. Do not use this file to recreate the database.

  Support request statuses:
    0 = Received, 1 = InProgress, 2 = Resolved, 3 = Closed
*/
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

    IF OBJECT_ID(N'dbo.Permissions', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.Permissions
        (
            Id uniqueidentifier NOT NULL CONSTRAINT PK_Permissions PRIMARY KEY,
            Code nvarchar(100) NOT NULL,
            Name nvarchar(150) NOT NULL,
            Description nvarchar(500) NULL,
            Module nvarchar(100) NOT NULL,
            CreatedAt datetime2(7) NOT NULL CONSTRAINT DF_Permissions_CreatedAt DEFAULT SYSUTCDATETIME(),
            CreatedBy uniqueidentifier NULL,
            UpdatedAt datetime2(7) NULL,
            UpdatedBy uniqueidentifier NULL,
            IsDeleted bit NOT NULL CONSTRAINT DF_Permissions_IsDeleted DEFAULT 0,
            CONSTRAINT UQ_Permissions_Code UNIQUE (Code)
        );
    END;

    IF OBJECT_ID(N'dbo.RolePermissions', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.RolePermissions
        (
            Id uniqueidentifier NOT NULL CONSTRAINT PK_RolePermissions PRIMARY KEY,
            RoleId uniqueidentifier NOT NULL,
            PermissionId uniqueidentifier NOT NULL,
            CreatedAt datetime2(7) NOT NULL CONSTRAINT DF_RolePermissions_CreatedAt DEFAULT SYSUTCDATETIME(),
            CreatedBy uniqueidentifier NULL,
            UpdatedAt datetime2(7) NULL,
            UpdatedBy uniqueidentifier NULL,
            IsDeleted bit NOT NULL CONSTRAINT DF_RolePermissions_IsDeleted DEFAULT 0,
            CONSTRAINT FK_RolePermissions_Roles FOREIGN KEY (RoleId) REFERENCES dbo.Roles(Id),
            CONSTRAINT FK_RolePermissions_Permissions FOREIGN KEY (PermissionId) REFERENCES dbo.Permissions(Id),
            CONSTRAINT UQ_RolePermissions_RoleId_PermissionId UNIQUE (RoleId, PermissionId)
        );
    END;

    IF OBJECT_ID(N'dbo.CustomerSupportRequests', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.CustomerSupportRequests
        (
            Id uniqueidentifier NOT NULL CONSTRAINT PK_CustomerSupportRequests PRIMARY KEY,
            RequesterUserId uniqueidentifier NOT NULL,
            AssignedSupportUserId uniqueidentifier NULL,
            RelatedEntityId uniqueidentifier NULL,
            RelatedEntityType nvarchar(50) NULL,
            Category nvarchar(50) NOT NULL,
            Subject nvarchar(200) NOT NULL,
            Description nvarchar(max) NOT NULL,
            Status int NOT NULL CONSTRAINT DF_CustomerSupportRequests_Status DEFAULT 0,
            Resolution nvarchar(max) NULL,
            ResolvedAt datetime2(7) NULL,
            ClosedAt datetime2(7) NULL,
            CreatedAt datetime2(7) NOT NULL CONSTRAINT DF_CustomerSupportRequests_CreatedAt DEFAULT SYSUTCDATETIME(),
            CreatedBy uniqueidentifier NULL,
            UpdatedAt datetime2(7) NULL,
            UpdatedBy uniqueidentifier NULL,
            IsDeleted bit NOT NULL CONSTRAINT DF_CustomerSupportRequests_IsDeleted DEFAULT 0,
            CONSTRAINT CK_CustomerSupportRequests_Status CHECK (Status IN (0, 1, 2, 3)),
            CONSTRAINT FK_CustomerSupportRequests_Requester FOREIGN KEY (RequesterUserId) REFERENCES dbo.Users(Id),
            CONSTRAINT FK_CustomerSupportRequests_AssignedSupport FOREIGN KEY (AssignedSupportUserId) REFERENCES dbo.Users(Id)
        );

        CREATE INDEX IX_CustomerSupportRequests_Status_CreatedAt
            ON dbo.CustomerSupportRequests (Status, CreatedAt DESC)
            WHERE IsDeleted = 0;
        CREATE INDEX IX_CustomerSupportRequests_RequesterUserId
            ON dbo.CustomerSupportRequests (RequesterUserId, CreatedAt DESC)
            WHERE IsDeleted = 0;
        CREATE INDEX IX_CustomerSupportRequests_AssignedSupportUserId
            ON dbo.CustomerSupportRequests (AssignedSupportUserId, Status, CreatedAt DESC)
            WHERE IsDeleted = 0;
    END;

    IF OBJECT_ID(N'dbo.CustomerSupportRequestNotes', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.CustomerSupportRequestNotes
        (
            Id uniqueidentifier NOT NULL CONSTRAINT PK_CustomerSupportRequestNotes PRIMARY KEY,
            CustomerSupportRequestId uniqueidentifier NOT NULL,
            AuthorUserId uniqueidentifier NOT NULL,
            Content nvarchar(max) NOT NULL,
            IsInternal bit NOT NULL CONSTRAINT DF_CustomerSupportRequestNotes_IsInternal DEFAULT 1,
            CreatedAt datetime2(7) NOT NULL CONSTRAINT DF_CustomerSupportRequestNotes_CreatedAt DEFAULT SYSUTCDATETIME(),
            CreatedBy uniqueidentifier NULL,
            UpdatedAt datetime2(7) NULL,
            UpdatedBy uniqueidentifier NULL,
            IsDeleted bit NOT NULL CONSTRAINT DF_CustomerSupportRequestNotes_IsDeleted DEFAULT 0,
            CONSTRAINT FK_CustomerSupportRequestNotes_Request FOREIGN KEY (CustomerSupportRequestId)
                REFERENCES dbo.CustomerSupportRequests(Id),
            CONSTRAINT FK_CustomerSupportRequestNotes_Author FOREIGN KEY (AuthorUserId) REFERENCES dbo.Users(Id)
        );

        CREATE INDEX IX_CustomerSupportRequestNotes_RequestId_CreatedAt
            ON dbo.CustomerSupportRequestNotes (CustomerSupportRequestId, CreatedAt)
            WHERE IsDeleted = 0;
    END;

    IF OBJECT_ID(N'dbo.UserAccountStatusHistories', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.UserAccountStatusHistories
        (
            Id uniqueidentifier NOT NULL CONSTRAINT PK_UserAccountStatusHistories PRIMARY KEY,
            UserId uniqueidentifier NOT NULL,
            PreviousStatus int NOT NULL,
            NewStatus int NOT NULL,
            Reason nvarchar(1000) NOT NULL,
            CreatedAt datetime2(7) NOT NULL CONSTRAINT DF_UserAccountStatusHistories_CreatedAt DEFAULT SYSUTCDATETIME(),
            CreatedBy uniqueidentifier NOT NULL,
            UpdatedAt datetime2(7) NULL,
            UpdatedBy uniqueidentifier NULL,
            IsDeleted bit NOT NULL CONSTRAINT DF_UserAccountStatusHistories_IsDeleted DEFAULT 0,
            CONSTRAINT FK_UserAccountStatusHistories_User FOREIGN KEY (UserId) REFERENCES dbo.Users(Id),
            CONSTRAINT FK_UserAccountStatusHistories_ChangedBy FOREIGN KEY (CreatedBy) REFERENCES dbo.Users(Id)
        );

        CREATE INDEX IX_UserAccountStatusHistories_UserId_CreatedAt
            ON dbo.UserAccountStatusHistories (UserId, CreatedAt DESC)
            WHERE IsDeleted = 0;
    END;

    /* Staff roles. Existing roles are reactivated to make the script idempotent. */
    IF EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Manager')
        UPDATE dbo.Roles
        SET Description = N'Điều hành nghiệp vụ và ra quyết định vận hành.',
            IsDeleted = 0,
            UpdatedAt = SYSUTCDATETIME()
        WHERE Name = N'Manager';
    ELSE
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, IsDeleted)
        VALUES ('A1000000-0000-0000-0000-000000000001', N'Manager', N'Điều hành nghiệp vụ và ra quyết định vận hành.', SYSUTCDATETIME(), 0);

    IF EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'CustomerSupport')
        UPDATE dbo.Roles
        SET Description = N'Hỗ trợ khách hàng và quản lý yêu cầu hỗ trợ.',
            IsDeleted = 0,
            UpdatedAt = SYSUTCDATETIME()
        WHERE Name = N'CustomerSupport';
    ELSE
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, IsDeleted)
        VALUES ('A1000000-0000-0000-0000-000000000002', N'CustomerSupport', N'Hỗ trợ khách hàng và quản lý yêu cầu hỗ trợ.', SYSUTCDATETIME(), 0);

    /* Permission catalogue. The API will enforce these in a later implementation step. */
    INSERT INTO dbo.Permissions (Id, Code, Name, Description, Module, CreatedAt, IsDeleted)
    SELECT NEWID(), source.Code, source.Name, source.Description, source.Module, SYSUTCDATETIME(), 0
    FROM (VALUES
        (N'support.request.view', N'View support requests', N'Xem yêu cầu hỗ trợ.', N'CustomerSupport'),
        (N'support.request.manage', N'Manage support requests', N'Cập nhật yêu cầu hỗ trợ và ghi chú.', N'CustomerSupport'),
        (N'support.customer.view', N'View customer information', N'Tra cứu thông tin Family và Caregiver.', N'CustomerSupport'),
        (N'support.otp.resend', N'Resend OTP', N'Gửi lại OTP hỗ trợ người dùng.', N'CustomerSupport'),
        (N'notification.support.send', N'Send support notification', N'Gửi thông báo hỗ trợ.', N'CustomerSupport'),
        (N'moderation.dashboard.view', N'View moderation dashboard', N'Xem dashboard kiểm duyệt.', N'Moderation'),
        (N'caregiver.profile.moderate', N'Moderate caregiver profiles', N'Duyệt hoặc từ chối hồ sơ Caregiver.', N'Moderation'),
        (N'verification.request.moderate', N'Moderate verification requests', N'Xử lý yêu cầu xác minh.', N'Moderation'),
        (N'care_request.moderate', N'Moderate care requests', N'Duyệt hoặc từ chối yêu cầu chăm sóc.', N'Moderation'),
        (N'report.moderate', N'Moderate reports', N'Xử lý report nội dung.', N'Moderation'),
        (N'content.faq.manage', N'Manage FAQs', N'Quản lý FAQ.', N'Moderation'),
        (N'content.blog.manage', N'Manage blogs', N'Quản lý blog.', N'Moderation'),
        (N'content.category.manage', N'Manage blog categories', N'Quản lý danh mục blog.', N'Moderation'),
        (N'moderation.history.view', N'View moderation history', N'Xem lịch sử kiểm duyệt.', N'Moderation'),
        (N'notification.moderation.send', N'Send moderation notification', N'Gửi thông báo kiểm duyệt.', N'Moderation'),
        (N'admin.role.manage', N'Manage roles', N'Quản lý role.', N'Administration'),
        (N'admin.permission.manage', N'Manage permissions', N'Quản lý permission.', N'Administration'),
        (N'admin.internal_account.manage', N'Manage internal accounts', N'Quản lý tài khoản nội bộ.', N'Administration'),
        (N'admin.system_configuration.manage', N'Manage system configuration', N'Cấu hình hệ thống.', N'Administration'),
        (N'admin.master_data.manage', N'Manage master data', N'Quản lý dữ liệu nền.', N'Administration'),
        (N'admin.monitoring.view', N'View system monitoring', N'Xem giám sát hệ thống và database.', N'Administration'),
        (N'admin.audit_log.view', N'View audit logs', N'Xem audit logs.', N'Administration'),
        (N'admin.session_security.manage', N'Manage sessions and security', N'Quản lý refresh token và phiên đăng nhập.', N'Administration'),
        (N'admin.announcement.manage', N'Manage system announcements', N'Gửi thông báo kỹ thuật/bảo trì.', N'Administration'),
        (N'manager.dashboard.view', N'View business dashboard', N'Xem dashboard vận hành.', N'Management'),
        (N'manager.account.manage', N'Manage account status', N'Khóa hoặc mở khóa tài khoản theo nghiệp vụ.', N'Management'),
        (N'manager.application_hiring.manage', N'Manage applications and hiring', N'Theo dõi ứng tuyển và nhận việc.', N'Management'),
        (N'manager.contract.manage', N'Manage contracts', N'Quản lý hợp đồng.', N'Management'),
        (N'manager.report_oversight', N'Oversee reports', N'Giám sát và quyết định cuối cùng với report nghiêm trọng.', N'Management'),
        (N'manager.support_oversight', N'Oversee customer support', N'Giám sát lịch sử và chất lượng hỗ trợ.', N'Management'),
        (N'manager.subscription_plan.manage', N'Manage subscription plans', N'Quản lý gói dịch vụ.', N'Management'),
        (N'manager.reporting.export', N'View and export business reports', N'Xem và xuất báo cáo vận hành.', N'Management')
    ) source(Code, Name, Description, Module)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Permissions p WHERE p.Code = source.Code);

    /* Initial role-permission mapping. Manager receives all non-technical business permissions. */
    INSERT INTO dbo.RolePermissions (Id, RoleId, PermissionId, CreatedAt, IsDeleted)
    SELECT NEWID(), r.Id, p.Id, SYSUTCDATETIME(), 0
    FROM dbo.Roles r
    CROSS JOIN dbo.Permissions p
    WHERE r.Name = N'Admin'
      AND p.Code LIKE N'admin.%'
      AND r.IsDeleted = 0 AND p.IsDeleted = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions rp WHERE rp.RoleId = r.Id AND rp.PermissionId = p.Id);

    INSERT INTO dbo.RolePermissions (Id, RoleId, PermissionId, CreatedAt, IsDeleted)
    SELECT NEWID(), r.Id, p.Id, SYSUTCDATETIME(), 0
    FROM dbo.Roles r
    CROSS JOIN dbo.Permissions p
    WHERE r.Name = N'CustomerSupport'
      AND p.Code IN (N'support.request.view', N'support.request.manage', N'support.customer.view', N'support.otp.resend', N'notification.support.send')
      AND r.IsDeleted = 0 AND p.IsDeleted = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions rp WHERE rp.RoleId = r.Id AND rp.PermissionId = p.Id);

    INSERT INTO dbo.RolePermissions (Id, RoleId, PermissionId, CreatedAt, IsDeleted)
    SELECT NEWID(), r.Id, p.Id, SYSUTCDATETIME(), 0
    FROM dbo.Roles r
    CROSS JOIN dbo.Permissions p
    WHERE r.Name = N'Moderator'
      AND (p.Code LIKE N'moderation.%'
           OR p.Code LIKE N'caregiver.profile.%'
           OR p.Code LIKE N'verification.request.%'
           OR p.Code LIKE N'care_request.%'
           OR p.Code LIKE N'report.moderate'
           OR p.Code LIKE N'content.%'
           OR p.Code = N'notification.moderation.send')
      AND r.IsDeleted = 0 AND p.IsDeleted = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions rp WHERE rp.RoleId = r.Id AND rp.PermissionId = p.Id);

    INSERT INTO dbo.RolePermissions (Id, RoleId, PermissionId, CreatedAt, IsDeleted)
    SELECT NEWID(), r.Id, p.Id, SYSUTCDATETIME(), 0
    FROM dbo.Roles r
    CROSS JOIN dbo.Permissions p
    WHERE r.Name = N'Manager'
      AND p.Code NOT LIKE N'admin.%'
      AND r.IsDeleted = 0 AND p.IsDeleted = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions rp WHERE rp.RoleId = r.Id AND rp.PermissionId = p.Id);

    COMMIT TRANSACTION;
    SELECT N'Migration completed successfully.' AS Result;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
