/*
  CareNest complete local seed. Run after finaldb.sql on an empty CareNestDB.
  Part 1 below is the complete base seed from CareNest_SeedData.sql.
  Part 2 fills the remaining business tables and creates 20 test journeys.
  No other seed script is required. Local development only.
*/
USE [CareNestDB];
GO

SET XACT_ABORT ON;
GO

-- Required when inserting into tables that have filtered indexes in the exported local schema.
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    /*
      CareNest local development seed data.
      Run after CareNest_Update_13102026.sql on a new local database.
      All email/password test accounts use: Password123!
    */
    DECLARE @Now datetime2(7) = SYSUTCDATETIME();
    -- Password for all seeded email accounts: Password123!
    -- Generated with BCrypt.Net.BCrypt.HashPassword('Password123!').
    DECLARE @PasswordHash nvarchar(500) = N'$2a$11$Pw5TgFQc8OYpTuoVaxGaYeZcYrlXm52on5oRzg/jy4sTI6lD/jAOK';

    DECLARE
        @ManagerRoleId uniqueidentifier = '10000000-0000-0000-0000-000000000005',
        @AdminRoleId uniqueidentifier = '10000000-0000-0000-0000-000000000006',
        @FinanceStaffRoleId uniqueidentifier = '10000000-0000-0000-0000-000000000007',
        @FamilyRoleId uniqueidentifier = '10000000-0000-0000-0000-000000000002',
        @CaregiverRoleId uniqueidentifier = '10000000-0000-0000-0000-000000000003',
        @ModeratorRoleId uniqueidentifier = '10000000-0000-0000-0000-000000000004';

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Manager' AND IsDeleted = 0)
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@ManagerRoleId, N'Manager', N'Quan ly CareNest', @Now, NULL, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Admin' AND IsDeleted = 0)
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@AdminRoleId, N'Admin', N'Quan tri he thong CareNest', @Now, NULL, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'FinanceStaff' AND IsDeleted = 0)
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@FinanceStaffRoleId, N'FinanceStaff', N'Nhan vien tai chinh CareNest', @Now, NULL, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Family' AND IsDeleted = 0)
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@FamilyRoleId, N'Family', N'Gia dinh tim nguoi cham soc nguoi cao tuoi', @Now, NULL, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Caregiver' AND IsDeleted = 0)
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@CaregiverRoleId, N'Caregiver', N'Nguoi cham soc nguoi cao tuoi', @Now, NULL, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Moderator' AND IsDeleted = 0)
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@ModeratorRoleId, N'Moderator', N'Nguoi kiem duyet ho so va bai dang', @Now, NULL, NULL, NULL, 0);

    SELECT @ManagerRoleId = Id FROM dbo.Roles WHERE Name = N'Manager' AND IsDeleted = 0;
    SELECT @AdminRoleId = Id FROM dbo.Roles WHERE Name = N'Admin' AND IsDeleted = 0;
    SELECT @FinanceStaffRoleId = Id FROM dbo.Roles WHERE Name = N'FinanceStaff' AND IsDeleted = 0;
    SELECT @FamilyRoleId = Id FROM dbo.Roles WHERE Name = N'Family' AND IsDeleted = 0;
    SELECT @CaregiverRoleId = Id FROM dbo.Roles WHERE Name = N'Caregiver' AND IsDeleted = 0;
    SELECT @ModeratorRoleId = Id FROM dbo.Roles WHERE Name = N'Moderator' AND IsDeleted = 0;

    DECLARE
        @ManagerUserId uniqueidentifier = '20000000-0000-0000-0000-000000000003',
        @AdminUserId uniqueidentifier = '20000000-0000-0000-0000-000000000005',
        @FinanceStaffUserId uniqueidentifier = '20000000-0000-0000-0000-000000000006',
        @ModeratorUserId uniqueidentifier = '20000000-0000-0000-0000-000000000002',
        @FamilyUser1Id uniqueidentifier = '20000000-0000-0000-0000-000000000101',
        @FamilyUser2Id uniqueidentifier = '20000000-0000-0000-0000-000000000102',
        @CaregiverUser1Id uniqueidentifier = '20000000-0000-0000-0000-000000000201',
        @CaregiverUser2Id uniqueidentifier = '20000000-0000-0000-0000-000000000202',
        @CaregiverUser3Id uniqueidentifier = '20000000-0000-0000-0000-000000000203',
        @FamilyPendingUserId uniqueidentifier = '20000000-0000-0000-0000-000000000103',
        @CaregiverBannedUserId uniqueidentifier = '20000000-0000-0000-0000-000000000204',
        @ManagerAssistantUserId uniqueidentifier = '20000000-0000-0000-0000-000000000004';

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'manager@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, AvatarUrl, DateOfBirth, Gender, Address, City, District, Ward, Latitude, Longitude, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, GoogleId, LastLoginAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@ManagerUserId, N'manager@carenest.local', @PasswordHash, N'Manager', N'CareNest', N'0900000001', NULL, '1990-01-01', 1, N'Quan 1, TP HCM', N'TP HCM', N'Quan 1', N'Ben Nghe', 10.776900, 106.700900, 1, 1, 1, 0, NULL, @Now, @Now, NULL, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'moderator@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, AvatarUrl, DateOfBirth, Gender, Address, City, District, Ward, Latitude, Longitude, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, GoogleId, LastLoginAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@ModeratorUserId, N'moderator@carenest.local', @PasswordHash, N'Minh', N'Kiem Duyet', N'0900000002', NULL, '1992-05-10', 1, N'Quan 3, TP HCM', N'TP HCM', N'Quan 3', N'Vo Thi Sau', 10.782000, 106.686000, 1, 1, 1, 0, NULL, @Now, @Now, @ManagerUserId, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'admin@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, CreatedAt, CreatedBy, IsDeleted)
        VALUES (@AdminUserId, N'admin@carenest.local', @PasswordHash, N'Admin', N'CareNest', N'0900000005', 1, 1, 1, 0, @Now, @ManagerUserId, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'finance@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, CreatedAt, CreatedBy, IsDeleted)
        VALUES (@FinanceStaffUserId, N'finance@carenest.local', @PasswordHash, N'Finance', N'CareNest', N'0900000006', 1, 1, 1, 0, @Now, @ManagerUserId, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'family.hoang@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, AvatarUrl, DateOfBirth, Gender, Address, City, District, Ward, Latitude, Longitude, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, GoogleId, LastLoginAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@FamilyUser1Id, N'family.hoang@carenest.local', @PasswordHash, N'Hoang', N'Nguyen', N'0911000001', NULL, '1988-09-12', 1, N'Vinhomes Central Park', N'TP HCM', N'Binh Thanh', N'22', 10.794600, 106.721900, 1, 1, 1, 0, NULL, @Now, @Now, NULL, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'family.linh@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, AvatarUrl, DateOfBirth, Gender, Address, City, District, Ward, Latitude, Longitude, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, GoogleId, LastLoginAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@FamilyUser2Id, N'family.linh@carenest.local', @PasswordHash, N'Linh', N'Tran', N'0911000002', NULL, '1991-03-22', 2, N'Phu My Hung', N'TP HCM', N'Quan 7', N'Tan Phu', 10.729000, 106.721000, 1, 1, 1, 0, NULL, @Now, @Now, NULL, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'caregiver.mai@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, AvatarUrl, DateOfBirth, Gender, Address, City, District, Ward, Latitude, Longitude, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, GoogleId, LastLoginAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@CaregiverUser1Id, N'caregiver.mai@carenest.local', @PasswordHash, N'Mai', N'Pham', N'0922000001', N'https://images.unsplash.com/photo-1494790108377-be9c29b29330', '1995-04-18', 2, N'Thu Duc', N'TP HCM', N'Thu Duc', N'Linh Trung', 10.850000, 106.771000, 1, 1, 1, 0, NULL, @Now, @Now, @ModeratorUserId, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'caregiver.thao@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, AvatarUrl, DateOfBirth, Gender, Address, City, District, Ward, Latitude, Longitude, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, GoogleId, LastLoginAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@CaregiverUser2Id, N'caregiver.thao@carenest.local', @PasswordHash, N'Thao', N'Le', N'0922000002', N'https://images.unsplash.com/photo-1438761681033-6461ffad8d80', '1990-11-02', 2, N'Go Vap', N'TP HCM', N'Go Vap', N'7', 10.838000, 106.665000, 1, 1, 1, 0, NULL, @Now, @Now, @ModeratorUserId, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'caregiver.hanh@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, AvatarUrl, DateOfBirth, Gender, Address, City, District, Ward, Latitude, Longitude, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, GoogleId, LastLoginAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@CaregiverUser3Id, N'caregiver.hanh@carenest.local', @PasswordHash, N'Hanh', N'Do', N'0922000003', N'https://images.unsplash.com/photo-1544005313-94ddf0286df2', '1987-07-28', 2, N'Tan Binh', N'TP HCM', N'Tan Binh', N'2', 10.801000, 106.653000, 1, 1, 1, 0, NULL, @Now, @Now, @ModeratorUserId, NULL, NULL, 0);

    -- Extra accounts expose Pending, Banned and multiple-Manager states in local FE tests.
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'family.pending@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, CreatedAt, CreatedBy, IsDeleted)
        VALUES (@FamilyPendingUserId, N'family.pending@carenest.local', @PasswordHash, N'An', N'Cho Xac Minh', N'0911000003', 3, 0, 0, 0, @Now, @ManagerUserId, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'caregiver.banned@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, CreatedAt, CreatedBy, IsDeleted)
        VALUES (@CaregiverBannedUserId, N'caregiver.banned@carenest.local', @PasswordHash, N'Bao', N'Tai Khoan Bi Khoa', N'0922000004', 4, 1, 1, 0, @Now, @ModeratorUserId, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'manager.assistant@carenest.local' AND IsDeleted = 0)
        INSERT INTO dbo.Users (Id, Email, PasswordHash, FirstName, LastName, PhoneNumber, Status, EmailConfirmed, PhoneConfirmed, AuthProvider, CreatedAt, CreatedBy, IsDeleted)
        VALUES (@ManagerAssistantUserId, N'manager.assistant@carenest.local', @PasswordHash, N'Assistant', N'Manager', N'0900000004', 1, 1, 1, 0, @Now, @ManagerUserId, 0);

    SELECT @ManagerUserId = Id FROM dbo.Users WHERE Email = N'manager@carenest.local' AND IsDeleted = 0;
    SELECT @AdminUserId = Id FROM dbo.Users WHERE Email = N'admin@carenest.local' AND IsDeleted = 0;
    SELECT @FinanceStaffUserId = Id FROM dbo.Users WHERE Email = N'finance@carenest.local' AND IsDeleted = 0;
    SELECT @ModeratorUserId = Id FROM dbo.Users WHERE Email = N'moderator@carenest.local' AND IsDeleted = 0;
    SELECT @FamilyUser1Id = Id FROM dbo.Users WHERE Email = N'family.hoang@carenest.local' AND IsDeleted = 0;
    SELECT @FamilyUser2Id = Id FROM dbo.Users WHERE Email = N'family.linh@carenest.local' AND IsDeleted = 0;
    SELECT @CaregiverUser1Id = Id FROM dbo.Users WHERE Email = N'caregiver.mai@carenest.local' AND IsDeleted = 0;
    SELECT @CaregiverUser2Id = Id FROM dbo.Users WHERE Email = N'caregiver.thao@carenest.local' AND IsDeleted = 0;
    SELECT @CaregiverUser3Id = Id FROM dbo.Users WHERE Email = N'caregiver.hanh@carenest.local' AND IsDeleted = 0;
    SELECT @FamilyPendingUserId = Id FROM dbo.Users WHERE Email = N'family.pending@carenest.local' AND IsDeleted = 0;
    SELECT @CaregiverBannedUserId = Id FROM dbo.Users WHERE Email = N'caregiver.banned@carenest.local' AND IsDeleted = 0;
    SELECT @ManagerAssistantUserId = Id FROM dbo.Users WHERE Email = N'manager.assistant@carenest.local' AND IsDeleted = 0;

    INSERT INTO dbo.UserRoles (Id, UserId, RoleId, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
    SELECT NEWID(), v.UserId, v.RoleId, @Now, @ManagerUserId, NULL, NULL, 0
    FROM (VALUES
        (@ManagerUserId, @ManagerRoleId),
        (@AdminUserId, @AdminRoleId),
        (@FinanceStaffUserId, @FinanceStaffRoleId),
        (@ModeratorUserId, @ModeratorRoleId),
        (@FamilyUser1Id, @FamilyRoleId),
        (@FamilyUser2Id, @FamilyRoleId),
        (@CaregiverUser1Id, @CaregiverRoleId),
        (@CaregiverUser2Id, @CaregiverRoleId),
        (@CaregiverUser3Id, @CaregiverRoleId),
        (@FamilyPendingUserId, @FamilyRoleId),
        (@CaregiverBannedUserId, @CaregiverRoleId),
        (@ManagerAssistantUserId, @ManagerRoleId)
    ) AS v(UserId, RoleId)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.UserRoles ur WHERE ur.UserId = v.UserId AND ur.RoleId = v.RoleId AND ur.IsDeleted = 0);

    -- Permission catalogue for Manager, Admin, Finance Staff and Moderator.
    INSERT INTO dbo.Permissions (Id, Code, Name, Description, Module, CreatedAt, CreatedBy, IsDeleted)
    SELECT NEWID(), source.Code, source.Name, source.Description, source.Module, @Now, @ManagerUserId, 0
    FROM (VALUES
        (N'manager.dashboard.view', N'View business dashboard', N'View management dashboard.', N'Management'),
        (N'manager.account.manage', N'Manage accounts and roles', N'Create, update, deactivate and change account roles.', N'Management'),
        (N'manager.audit_log.view', N'View audit logs', N'View system activity history.', N'Management'),
        (N'manager.skill.manage', N'Manage skills', N'Manage skills master data.', N'Management'),
        (N'manager.contract_template.manage', N'Manage contract templates', N'Manage contract templates.', N'Management'),
        (N'manager.subscription_plan.manage', N'Manage subscription plans', N'Manage subscription plans.', N'Management'),
        (N'manager.reporting.export', N'Export business reports', N'Export business data.', N'Management'),
        (N'manager.announcement.manage', N'Manage system announcements', N'Send system announcements.', N'Management'),
        (N'admin.account.manage', N'Manage accounts and roles', N'Create, update, restore and assign account roles.', N'Administration'),
        (N'admin.audit_log.view', N'View audit logs', N'View system activity history.', N'Administration'),
        (N'admin.master_data.manage', N'Manage skills and contract templates', N'Manage system master data.', N'Administration'),
        (N'admin.announcement.manage', N'Manage system announcements', N'Create and publish system announcements.', N'Administration'),
        (N'finance.subscription_plan.manage', N'Manage subscription plans', N'Manage subscription plans.', N'Finance'),
        (N'finance.report.view', N'View finance reports', N'View and export payment and subscription reports.', N'Finance'),
        (N'moderation.dashboard.view', N'View moderation dashboard', N'View moderation dashboard.', N'Moderation'),
        (N'caregiver.profile.moderate', N'Moderate caregiver profiles', N'Moderate caregiver profiles.', N'Moderation'),
        (N'verification.request.moderate', N'Moderate verification requests', N'Review verification requests.', N'Moderation'),
        (N'care_request.moderate', N'Moderate care requests', N'Review care requests.', N'Moderation'),
        (N'report.moderate', N'Moderate reports', N'Resolve reports.', N'Moderation'),
        (N'content.faq.manage', N'Manage FAQs', N'Manage FAQs.', N'Moderation'),
        (N'content.blog.manage', N'Manage blogs', N'Manage blogs.', N'Moderation'),
        (N'content.category.manage', N'Manage blog categories', N'Manage blog categories.', N'Moderation'),
        (N'moderation.history.view', N'View moderation history', N'View moderation history.', N'Moderation'),
        (N'moderation.account_status.manage', N'Moderate account status', N'Ban or unban Family and Caregiver accounts.', N'Moderation'),
        (N'notification.moderation.send', N'Send moderation notification', N'Send notifications as Moderator.', N'Moderation')
    ) AS source(Code, Name, Description, Module)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Permissions permission WHERE permission.Code = source.Code);

    INSERT INTO dbo.RolePermissions (Id, RoleId, PermissionId, CreatedAt, CreatedBy, IsDeleted)
    SELECT NEWID(), role.Id, permission.Id, @Now, @ManagerUserId, 0
    FROM dbo.Roles role
    JOIN dbo.Permissions permission ON permission.IsDeleted = 0
    WHERE role.IsDeleted = 0
      AND ((role.Name = N'Manager' AND permission.Code LIKE N'manager.%')
        OR (role.Name = N'Admin' AND permission.Code LIKE N'admin.%')
        OR (role.Name = N'FinanceStaff' AND permission.Code LIKE N'finance.%')
        OR (role.Name = N'Moderator' AND (permission.Module = N'Moderation'
            OR permission.Code LIKE N'caregiver.profile.%'
            OR permission.Code LIKE N'verification.request.%'
            OR permission.Code LIKE N'care_request.%'
            OR permission.Code = N'report.moderate')))
      AND NOT EXISTS (
          SELECT 1 FROM dbo.RolePermissions link
          WHERE link.RoleId = role.Id AND link.PermissionId = permission.Id AND link.IsDeleted = 0);

    DECLARE
        @SkillInfant uniqueidentifier = '30000000-0000-0000-0000-000000000001',
        @SkillToddler uniqueidentifier = '30000000-0000-0000-0000-000000000002',
        @SkillCooking uniqueidentifier = '30000000-0000-0000-0000-000000000003',
        @SkillFirstAid uniqueidentifier = '30000000-0000-0000-0000-000000000004',
        @SkillEnglish uniqueidentifier = '30000000-0000-0000-0000-000000000005',
        @SkillHousework uniqueidentifier = '30000000-0000-0000-0000-000000000006';

    INSERT INTO dbo.Skills (Id, Name, Category, Description, SortOrder, IsActive, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
    SELECT v.Id, v.Name, v.Category, v.Description, v.SortOrder, 1, @Now, @ModeratorUserId, NULL, NULL, 0
    FROM (VALUES
        (@SkillInfant, N'Cham soc nguoi cao tuoi', N'ElderCare', N'Kinh nghiem ho tro sinh hoat va theo doi suc khoe nguoi cao tuoi', 1),
        (@SkillToddler, N'Ho tro sinh hoat hang ngay', N'ElderCare', N'Ho tro an uong, di lai, nhac nho dung thuoc va sinh hoat ca ngay', 2),
        (@SkillCooking, N'Nau an dinh duong', N'Household', N'Len thuc don va nau bua an phu hop cho nguoi cao tuoi', 3),
        (@SkillFirstAid, N'So cap cuu co ban', N'Safety', N'Biet xu ly tinh huong khan cap va so cuu ban dau', 4),
        (@SkillEnglish, N'Giao tiep nhe nhang', N'Communication', N'Co the giao tiep lich su va de hieu voi nguoi cao tuoi', 5),
        (@SkillHousework, N'Ho tro viec nha nhe', N'Household', N'Don dep khu vuc sinh hoat va giat do ca nhan', 6)
    ) AS v(Id, Name, Category, Description, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Skills s WHERE s.Name = v.Name AND s.IsDeleted = 0);

    SELECT @SkillInfant = Id FROM dbo.Skills WHERE Name = N'Cham soc nguoi cao tuoi' AND IsDeleted = 0;
    SELECT @SkillToddler = Id FROM dbo.Skills WHERE Name = N'Ho tro sinh hoat hang ngay' AND IsDeleted = 0;
    SELECT @SkillCooking = Id FROM dbo.Skills WHERE Name = N'Nau an dinh duong' AND IsDeleted = 0;
    SELECT @SkillFirstAid = Id FROM dbo.Skills WHERE Name = N'So cap cuu co ban' AND IsDeleted = 0;
    SELECT @SkillEnglish = Id FROM dbo.Skills WHERE Name = N'Giao tiep nhe nhang' AND IsDeleted = 0;
    SELECT @SkillHousework = Id FROM dbo.Skills WHERE Name = N'Ho tro viec nha nhe' AND IsDeleted = 0;

    DECLARE
        @FamilyProfile1Id uniqueidentifier = '40000000-0000-0000-0000-000000000101',
        @FamilyProfile2Id uniqueidentifier = '40000000-0000-0000-0000-000000000102',
        @CaregiverProfile1Id uniqueidentifier = '40000000-0000-0000-0000-000000000201',
        @CaregiverProfile2Id uniqueidentifier = '40000000-0000-0000-0000-000000000202',
        @CaregiverProfile3Id uniqueidentifier = '40000000-0000-0000-0000-000000000203';

    IF NOT EXISTS (SELECT 1 FROM dbo.FamilyProfiles WHERE UserId = @FamilyUser1Id AND IsDeleted = 0)
        INSERT INTO dbo.FamilyProfiles (Id, UserId, FamilyDescription, NumberOfElders, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@FamilyProfile1Id, @FamilyUser1Id, N'Gia dinh co nguoi cao tuoi can ho tro sinh hoat hang ngay va uong thuoc dung gio.', 1, @Now, @FamilyUser1Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.FamilyProfiles WHERE UserId = @FamilyUser2Id AND IsDeleted = 0)
        INSERT INTO dbo.FamilyProfiles (Id, UserId, FamilyDescription, NumberOfElders, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@FamilyProfile2Id, @FamilyUser2Id, N'Gia dinh can nguoi ho tro ong noi buoi sang, di lai cham va trao doi nhe nhang.', 1, @Now, @FamilyUser2Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.CaregiverProfiles WHERE UserId = @CaregiverUser1Id AND IsDeleted = 0)
        INSERT INTO dbo.CaregiverProfiles (Id, UserId, Bio, YearsOfExperience, EducationLevel, ExpectedRateMin, ExpectedRateMax, RateType, MaxTravelDistance, VerificationStatus, VerifiedAt, VerifiedBy, AverageRating, TotalReviews, ProfileCompleteness, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, Embedding, EmbeddingUpdatedAt)
        VALUES (@CaregiverProfile1Id, @CaregiverUser1Id, N'Nguoi cham soc tan tam, co kinh nghiem ho tro nguoi cao tuoi tai nha, theo doi gio uong thuoc va sinh hoat.', 5, 2, 9000000, 12000000, 2, 12, 2, DATEADD(day, -8, @Now), @ModeratorUserId, 4.80, 5, 95, @Now, @CaregiverUser1Id, NULL, NULL, 0, NULL, NULL);

    IF NOT EXISTS (SELECT 1 FROM dbo.CaregiverProfiles WHERE UserId = @CaregiverUser2Id AND IsDeleted = 0)
        INSERT INTO dbo.CaregiverProfiles (Id, UserId, Bio, YearsOfExperience, EducationLevel, ExpectedRateMin, ExpectedRateMax, RateType, MaxTravelDistance, VerificationStatus, VerifiedAt, VerifiedBy, AverageRating, TotalReviews, ProfileCompleteness, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, Embedding, EmbeddingUpdatedAt)
        VALUES (@CaregiverProfile2Id, @CaregiverUser2Id, N'Co kinh nghiem cham soc nguoi lon, nhe nhang, ki nhan va biet ho tro an uong, sinh hoat.', 8, 1, 70000, 95000, 1, 10, 2, DATEADD(day, -5, @Now), @ModeratorUserId, 4.60, 3, 90, @Now, @CaregiverUser2Id, NULL, NULL, 0, NULL, NULL);

    IF NOT EXISTS (SELECT 1 FROM dbo.CaregiverProfiles WHERE UserId = @CaregiverUser3Id AND IsDeleted = 0)
        INSERT INTO dbo.CaregiverProfiles (Id, UserId, Bio, YearsOfExperience, EducationLevel, ExpectedRateMin, ExpectedRateMax, RateType, MaxTravelDistance, VerificationStatus, VerifiedAt, VerifiedBy, AverageRating, TotalReviews, ProfileCompleteness, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, Embedding, EmbeddingUpdatedAt)
        VALUES (@CaregiverProfile3Id, @CaregiverUser3Id, N'Dieu duong nghi viec, uu tien cham soc nguoi cao tuoi can theo doi suc khoe va so cap cuu co ban.', 10, 2, 11000000, 15000000, 2, 15, 1, NULL, NULL, 0, 0, 82, @Now, @CaregiverUser3Id, NULL, NULL, 0, NULL, NULL);

    SELECT @FamilyProfile1Id = Id FROM dbo.FamilyProfiles WHERE UserId = @FamilyUser1Id AND IsDeleted = 0;
    SELECT @FamilyProfile2Id = Id FROM dbo.FamilyProfiles WHERE UserId = @FamilyUser2Id AND IsDeleted = 0;
    SELECT @CaregiverProfile1Id = Id FROM dbo.CaregiverProfiles WHERE UserId = @CaregiverUser1Id AND IsDeleted = 0;
    SELECT @CaregiverProfile2Id = Id FROM dbo.CaregiverProfiles WHERE UserId = @CaregiverUser2Id AND IsDeleted = 0;
    SELECT @CaregiverProfile3Id = Id FROM dbo.CaregiverProfiles WHERE UserId = @CaregiverUser3Id AND IsDeleted = 0;

    INSERT INTO dbo.CaregiverSkills (Id, CaregiverProfileId, SkillId, ProficiencyLevel, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
    SELECT NEWID(), v.CaregiverProfileId, v.SkillId, v.ProficiencyLevel, @Now, v.UserId, NULL, NULL, 0
    FROM (VALUES
        (@CaregiverProfile1Id, @CaregiverUser1Id, @SkillInfant, 3),
        (@CaregiverProfile1Id, @CaregiverUser1Id, @SkillFirstAid, 2),
        (@CaregiverProfile1Id, @CaregiverUser1Id, @SkillCooking, 2),
        (@CaregiverProfile2Id, @CaregiverUser2Id, @SkillToddler, 3),
        (@CaregiverProfile2Id, @CaregiverUser2Id, @SkillEnglish, 2),
        (@CaregiverProfile2Id, @CaregiverUser2Id, @SkillHousework, 2),
        (@CaregiverProfile3Id, @CaregiverUser3Id, @SkillFirstAid, 3),
        (@CaregiverProfile3Id, @CaregiverUser3Id, @SkillInfant, 2)
    ) AS v(CaregiverProfileId, UserId, SkillId, ProficiencyLevel)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CaregiverSkills ns WHERE ns.CaregiverProfileId = v.CaregiverProfileId AND ns.SkillId = v.SkillId AND ns.IsDeleted = 0);

    INSERT INTO dbo.CaregiverAvailabilities (Id, CaregiverProfileId, DayOfWeek, IsAvailable, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, TimeSlot)
    SELECT NEWID(), v.CaregiverProfileId, v.DayOfWeek, 1, @Now, v.UserId, NULL, NULL, 0, v.TimeSlot
    FROM (VALUES
        (@CaregiverProfile1Id, @CaregiverUser1Id, 1, 1), (@CaregiverProfile1Id, @CaregiverUser1Id, 1, 2), (@CaregiverProfile1Id, @CaregiverUser1Id, 2, 1), (@CaregiverProfile1Id, @CaregiverUser1Id, 3, 1),
        (@CaregiverProfile2Id, @CaregiverUser2Id, 1, 2), (@CaregiverProfile2Id, @CaregiverUser2Id, 3, 2), (@CaregiverProfile2Id, @CaregiverUser2Id, 5, 2), (@CaregiverProfile2Id, @CaregiverUser2Id, 6, 1),
        (@CaregiverProfile3Id, @CaregiverUser3Id, 2, 1), (@CaregiverProfile3Id, @CaregiverUser3Id, 4, 1), (@CaregiverProfile3Id, @CaregiverUser3Id, 6, 2)
    ) AS v(CaregiverProfileId, UserId, DayOfWeek, TimeSlot)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CaregiverAvailabilities na WHERE na.CaregiverProfileId = v.CaregiverProfileId AND na.DayOfWeek = v.DayOfWeek AND na.TimeSlot = v.TimeSlot AND na.IsDeleted = 0);

    DECLARE
        @Child1Id uniqueidentifier = '50000000-0000-0000-0000-000000000101',
        @Child2Id uniqueidentifier = '50000000-0000-0000-0000-000000000102';

    IF NOT EXISTS (SELECT 1 FROM dbo.ElderProfiles WHERE Id = @Child1Id)
        INSERT INTO dbo.ElderProfiles (Id, FamilyProfileId, SpecialNeeds, Notes, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, Characteristic, ElderCareLevel)
        VALUES (@Child1Id, @FamilyProfile1Id, N'Huyet ap cao', N'Cu ba 78 tuoi, can nguoi theo doi suc khoe, nhac uong thuoc va ho tro di lai.', @Now, @FamilyUser1Id, NULL, NULL, 0, N'Hoi nhat voi nguoi la, thich nghe nhac nhe.', 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.ElderProfiles WHERE Id = @Child2Id)
        INSERT INTO dbo.ElderProfiles (Id, FamilyProfileId, SpecialNeeds, Notes, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, Characteristic, ElderCareLevel)
        VALUES (@Child2Id, @FamilyProfile2Id, N'Thay khop goi', N'Cu ong 72 tuoi, can ho tro di lai va chu y khi len xuong cau thang.', @Now, @FamilyUser2Id, NULL, NULL, 0, N'Tinh tinh diu dang, thich nghe truyen va di bo nhe.', 2);

    DECLARE
        @Job1Id uniqueidentifier = '60000000-0000-0000-0000-000000000101',
        @Job2Id uniqueidentifier = '60000000-0000-0000-0000-000000000102',
        @Job3Id uniqueidentifier = '60000000-0000-0000-0000-000000000103',
        @Job4Id uniqueidentifier = '60000000-0000-0000-0000-000000000104';

    IF NOT EXISTS (SELECT 1 FROM dbo.CareRequests WHERE Id = @Job1Id)
        INSERT INTO dbo.CareRequests (Id, FamilyProfileId, Title, Description, CareType, RateMin, RateMax, RateType, RateNegotiable, NumberOfElders, Location, City, District, Latitude, Longitude, Status, ModerationStatus, ModerationNote, ModeratedBy, ModeratedAt, ExpiresAt, PublishedAt, ClosedAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, MinCaregiverAge, MaxCaregiverAge, ElderProfileId, Embedding, EmbeddingUpdatedAt)
        VALUES (@Job1Id, @FamilyProfile1Id, N'Tim nguoi cham soc nguoi cao tuoi ban ngay', N'Can nguoi ho tro tu thu 2 den thu 6, uu tien co kinh nghiem cham soc tai nha, biet nhac thuoc va ho tro di lai.', 1, 9000000, 12000000, 2, 1, 1, N'Vinhomes Central Park, Binh Thanh', N'TP HCM', N'Binh Thanh', 10.794600, 106.721900, 1, 2, N'Da duyet seed data', @ModeratorUserId, DATEADD(day, -2, @Now), DATEADD(day, 30, @Now), DATEADD(day, -2, @Now), NULL, DATEADD(day, -3, @Now), @FamilyUser1Id, NULL, NULL, 0, 24, 50, @Child1Id, NULL, NULL);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareRequests WHERE Id = @Job2Id)
        INSERT INTO dbo.CareRequests (Id, FamilyProfileId, Title, Description, CareType, RateMin, RateMax, RateType, RateNegotiable, NumberOfElders, Location, City, District, Latitude, Longitude, Status, ModerationStatus, ModerationNote, ModeratedBy, ModeratedAt, ExpiresAt, PublishedAt, ClosedAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, MinCaregiverAge, MaxCaregiverAge, ElderProfileId, Embedding, EmbeddingUpdatedAt)
        VALUES (@Job2Id, @FamilyProfile2Id, N'Tim nguoi ho tro ong noi buoi chieu tai Quan 7', N'Can nguoi ho tro ong noi tu 14h den 19h, uu tien biet giao tiep nhe nhang va theo doi sinh hoat ca nhan.', 2, 70000, 100000, 1, 1, 1, N'Phu My Hung, Quan 7', N'TP HCM', N'Quan 7', 10.729000, 106.721000, 1, 2, N'Da duyet seed data', @ModeratorUserId, DATEADD(day, -1, @Now), DATEADD(day, 25, @Now), DATEADD(day, -1, @Now), NULL, DATEADD(day, -2, @Now), @FamilyUser2Id, NULL, NULL, 0, 22, 55, @Child2Id, NULL, NULL);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareRequests WHERE Id = @Job3Id)
        INSERT INTO dbo.CareRequests (Id, FamilyProfileId, Title, Description, CareType, RateMin, RateMax, RateType, RateNegotiable, NumberOfElders, Location, City, District, Latitude, Longitude, Status, ModerationStatus, ExpiresAt, CreatedAt, CreatedBy, IsDeleted, MinCaregiverAge, MaxCaregiverAge, ElderProfileId)
        VALUES (@Job3Id, @FamilyProfile1Id, N'Can nguoi cham soc dem sau phau thuat', N'Gia dinh can nguoi cham soc tai nha trong thoi gian hoi phuc. Bai dang nay dang cho Moderator duyet.', 3, 120000, 160000, 1, 1, 1, N'Binh Thanh, TP HCM', N'TP HCM', N'Binh Thanh', 10.801200, 106.714800, 2, 0, DATEADD(day, 20, @Now), @Now, @FamilyUser1Id, 0, 25, 60, @Child1Id);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareRequests WHERE Id = @Job4Id)
        INSERT INTO dbo.CareRequests (Id, FamilyProfileId, Title, Description, CareType, RateMin, RateMax, RateType, RateNegotiable, NumberOfElders, Location, City, District, Latitude, Longitude, Status, ModerationStatus, ModerationNote, ModeratedBy, ModeratedAt, ExpiresAt, CreatedAt, CreatedBy, IsDeleted, MinCaregiverAge, MaxCaregiverAge, ElderProfileId)
        VALUES (@Job4Id, @FamilyProfile2Id, N'Bai dang can bo sung thong tin lich cham soc', N'Bai dang mau da bi tu choi de test giao dien moderation va chinh sua lai yeu cau.', 1, 80000, 100000, 1, 1, 1, N'Quan 7, TP HCM', N'TP HCM', N'Quan 7', 10.730000, 106.700000, 2, 1, N'Vui long bo sung lich lam viec va nhu cau cham soc cu the.', @ModeratorUserId, DATEADD(day, -1, @Now), DATEADD(day, 15, @Now), DATEADD(day, -2, @Now), @FamilyUser2Id, 0, 22, 55, @Child2Id);

    INSERT INTO dbo.CareRequirements (Id, CareRequestId, SkillId, IsRequired, MinProficiencyLevel, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
    SELECT NEWID(), v.CareRequestId, v.SkillId, v.IsRequired, v.MinLevel, @Now, v.CreatedBy, NULL, NULL, 0
    FROM (VALUES
        (@Job1Id, @SkillInfant, 1, 2, @FamilyUser1Id),
        (@Job1Id, @SkillFirstAid, 0, 1, @FamilyUser1Id),
        (@Job1Id, @SkillCooking, 1, 2, @FamilyUser1Id),
        (@Job2Id, @SkillToddler, 1, 2, @FamilyUser2Id),
        (@Job2Id, @SkillEnglish, 0, 1, @FamilyUser2Id)
    ) AS v(CareRequestId, SkillId, IsRequired, MinLevel, CreatedBy)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareRequirements jr WHERE jr.CareRequestId = v.CareRequestId AND jr.SkillId = v.SkillId AND jr.IsDeleted = 0);

    INSERT INTO dbo.CareScheduleRequirements (Id, CareRequestId, DayOfWeek, TimeSlot, IsRequired, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
    SELECT NEWID(), v.CareRequestId, v.DayOfWeek, v.TimeSlot, 1, @Now, v.CreatedBy, NULL, NULL, 0
    FROM (VALUES
        (@Job1Id, 1, 1, @FamilyUser1Id), (@Job1Id, 2, 1, @FamilyUser1Id), (@Job1Id, 3, 1, @FamilyUser1Id), (@Job1Id, 4, 1, @FamilyUser1Id), (@Job1Id, 5, 1, @FamilyUser1Id),
        (@Job2Id, 1, 2, @FamilyUser2Id), (@Job2Id, 3, 2, @FamilyUser2Id), (@Job2Id, 5, 2, @FamilyUser2Id)
    ) AS v(CareRequestId, DayOfWeek, TimeSlot, CreatedBy)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareScheduleRequirements js WHERE js.CareRequestId = v.CareRequestId AND js.DayOfWeek = v.DayOfWeek AND js.TimeSlot = v.TimeSlot AND js.IsDeleted = 0);

    DECLARE
        @Application1Id uniqueidentifier = '70000000-0000-0000-0000-000000000101',
        @Application2Id uniqueidentifier = '70000000-0000-0000-0000-000000000102',
        @Application3Id uniqueidentifier = '70000000-0000-0000-0000-000000000103';

    IF NOT EXISTS (SELECT 1 FROM dbo.CareApplications WHERE CareRequestId = @Job1Id AND CaregiverProfileId = @CaregiverProfile1Id AND IsDeleted = 0)
        INSERT INTO dbo.CareApplications (Id, CareRequestId, CaregiverProfileId, Status, RejectionReason, ReviewedAt, WithdrawnAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Application1Id, @Job1Id, @CaregiverProfile1Id, 1, NULL, DATEADD(day, -1, @Now), NULL, DATEADD(day, -2, @Now), @CaregiverUser1Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareApplications WHERE CareRequestId = @Job1Id AND CaregiverProfileId = @CaregiverProfile3Id AND IsDeleted = 0)
        INSERT INTO dbo.CareApplications (Id, CareRequestId, CaregiverProfileId, Status, RejectionReason, ReviewedAt, WithdrawnAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Application2Id, @Job1Id, @CaregiverProfile3Id, 2, N'Ho so xac minh cua Caregiver chua hoan tat.', DATEADD(hour, -12, @Now), NULL, DATEADD(day, -1, @Now), @CaregiverUser3Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareApplications WHERE CareRequestId = @Job2Id AND CaregiverProfileId = @CaregiverProfile2Id AND IsDeleted = 0)
        INSERT INTO dbo.CareApplications (Id, CareRequestId, CaregiverProfileId, Status, RejectionReason, ReviewedAt, WithdrawnAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Application3Id, @Job2Id, @CaregiverProfile2Id, 0, NULL, NULL, NULL, DATEADD(hour, -10, @Now), @CaregiverUser2Id, NULL, NULL, 0);

    SELECT @Application1Id = Id FROM dbo.CareApplications WHERE CareRequestId = @Job1Id AND CaregiverProfileId = @CaregiverProfile1Id AND IsDeleted = 0;

    -- Correct records if this seed was executed before CareApplicationStatus values were aligned.
    UPDATE dbo.CareApplications
    SET Status = CASE Id WHEN @Application1Id THEN 1 WHEN @Application2Id THEN 2 WHEN @Application3Id THEN 0 ELSE Status END,
        RejectionReason = CASE WHEN Id = @Application2Id THEN N'Ho so xac minh cua Caregiver chua hoan tat.' ELSE RejectionReason END,
        UpdatedAt = @Now,
        UpdatedBy = @ModeratorUserId
    WHERE Id IN (@Application1Id, @Application2Id, @Application3Id) AND IsDeleted = 0;

    DECLARE @TemplateId uniqueidentifier = '80000000-0000-0000-0000-000000000001';
    IF NOT EXISTS (SELECT 1 FROM dbo.ContractTemplates WHERE Id = @TemplateId)
        INSERT INTO dbo.ContractTemplates (Id, Name, Content, Version, IsActive, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@TemplateId, N'Mau hop dong cham soc nguoi cao tuoi co ban', N'Hop dong giua gia dinh {{FamilyName}} va nguoi cham soc {{CaregiverName}}, thoi gian {{StartDate}} den {{EndDate}}, muc luong {{Rate}}.', N'1.0', 1, @Now, @ModeratorUserId, NULL, NULL, 0);

    DECLARE @Booking1Id uniqueidentifier = '81000000-0000-0000-0000-000000000001';
    IF NOT EXISTS (SELECT 1 FROM dbo.BookingRecords WHERE CareApplicationId = @Application1Id AND IsDeleted = 0)
        INSERT INTO dbo.BookingRecords (Id, CareApplicationId, FamilyProfileId, CaregiverProfileId, StartDate, EndDate, ContractDuration, Status, FamilyConfirmedAt, CaregiverConfirmedAt, ContractTemplateId, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Booking1Id, @Application1Id, @FamilyProfile1Id, @CaregiverProfile1Id, DATEADD(day, 3, CAST(@Now AS date)), DATEADD(month, 3, CAST(@Now AS date)), 90, 1, DATEADD(hour, -20, @Now), DATEADD(hour, -18, @Now), @TemplateId, DATEADD(day, -1, @Now), @FamilyUser1Id, NULL, NULL, 0);

    SELECT @Booking1Id = Id FROM dbo.BookingRecords WHERE CareApplicationId = @Application1Id AND IsDeleted = 0;

    DECLARE @Contract1Id uniqueidentifier = '82000000-0000-0000-0000-000000000001';
    IF NOT EXISTS (SELECT 1 FROM dbo.Contracts WHERE BookingRecordId = @Booking1Id AND IsDeleted = 0)
        INSERT INTO dbo.Contracts (Id, BookingRecordId, ContractTemplateId, ContractContent, SignedByFamily, SignedByCaregiver, SignedAt, PdfUrl, Status, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Contract1Id, @Booking1Id, @TemplateId, N'Hop dong cham soc nguoi cao tuoi cho gia dinh Hoang Nguyen va nguoi cham soc Mai Pham.', 1, 1, DATEADD(hour, -12, @Now), NULL, 1, DATEADD(day, -1, @Now), @FamilyUser1Id, NULL, NULL, 0);

    SELECT @Contract1Id = Id FROM dbo.Contracts WHERE BookingRecordId = @Booking1Id AND IsDeleted = 0;

    INSERT INTO dbo.ContractScheduleSlots (Id, ContractId, DayOfWeek, TimeSlot, CreatedAt, CreatedBy, IsDeleted)
    SELECT NEWID(), @Contract1Id, source.DayOfWeek, source.TimeSlot, @Now, @FamilyUser1Id, 0
    FROM (VALUES (1, 1), (2, 1), (3, 1), (4, 1), (5, 1)) source(DayOfWeek, TimeSlot)
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.ContractScheduleSlots slot
        WHERE slot.ContractId = @Contract1Id AND slot.DayOfWeek = source.DayOfWeek
          AND slot.TimeSlot = source.TimeSlot AND slot.IsDeleted = 0);

    -- A completed, overdue and future occurrence lets both Family and Caregiver test Care Task screens.
    DECLARE
        @CareTaskTemplate1Id uniqueidentifier = '88000000-0000-0000-0000-000000000001',
        @TaskOccurrenceCompletedId uniqueidentifier = '88000000-0000-0000-0000-000000000101',
        @TaskOccurrenceOverdueId uniqueidentifier = '88000000-0000-0000-0000-000000000102',
        @TaskOccurrencePendingId uniqueidentifier = '88000000-0000-0000-0000-000000000103';

    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskTemplates WHERE Id = @CareTaskTemplate1Id)
        INSERT INTO dbo.CareTaskTemplates (Id, ContractId, ElderProfileId, Title, Description, RepeatPattern, StartDate, EndDate, ScheduledStartTime, ScheduledEndTime, DaysOfWeekMask, TimeZoneId, ReminderOffsetMinutes, IsActive, CreatedAt, CreatedBy, IsDeleted)
        VALUES (@CareTaskTemplate1Id, @Contract1Id, @Child1Id, N'Nhac uong thuoc buoi sang', N'Nhac cu ba uong thuoc huyet ap sau khi an sang va ghi chu neu co bat thuong.', 2, DATEADD(day, -7, CAST(@Now AS date)), DATEADD(day, 30, CAST(@Now AS date)), '09:00:00', '09:30:00', NULL, N'SE Asia Standard Time', 15, 1, @Now, @FamilyUser1Id, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskOccurrences WHERE Id = @TaskOccurrenceCompletedId)
        INSERT INTO dbo.CareTaskOccurrences (Id, CareTaskTemplateId, ScheduledStartAtUtc, ScheduledEndAtUtc, Status, ReminderSentAt, CompletedAt, CompletedByUserId, CompletionNote, CreatedAt, CreatedBy, IsDeleted)
        VALUES (@TaskOccurrenceCompletedId, @CareTaskTemplate1Id, DATEADD(hour, 2, CONVERT(datetime2, CONVERT(date, DATEADD(day, -1, @Now)))), DATEADD(minute, 30, DATEADD(hour, 2, CONVERT(datetime2, CONVERT(date, DATEADD(day, -1, @Now))))), 1, DATEADD(hour, 1, CONVERT(datetime2, CONVERT(date, DATEADD(day, -1, @Now)))), DATEADD(hour, 2, CONVERT(datetime2, CONVERT(date, DATEADD(day, -1, @Now)))), @CaregiverUser1Id, N'Da nhac cu ba uong thuoc day du sau bua sang.', DATEADD(day, -1, @Now), @FamilyUser1Id, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskOccurrences WHERE Id = @TaskOccurrenceOverdueId)
        INSERT INTO dbo.CareTaskOccurrences (Id, CareTaskTemplateId, ScheduledStartAtUtc, ScheduledEndAtUtc, Status, ReminderSentAt, CreatedAt, CreatedBy, IsDeleted)
        VALUES (@TaskOccurrenceOverdueId, @CareTaskTemplate1Id, DATEADD(hour, 2, CONVERT(datetime2, CONVERT(date, DATEADD(day, -2, @Now)))), DATEADD(minute, 30, DATEADD(hour, 2, CONVERT(datetime2, CONVERT(date, DATEADD(day, -2, @Now))))), 2, DATEADD(hour, 1, CONVERT(datetime2, CONVERT(date, DATEADD(day, -2, @Now)))), DATEADD(day, -2, @Now), @FamilyUser1Id, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskOccurrences WHERE Id = @TaskOccurrencePendingId)
        INSERT INTO dbo.CareTaskOccurrences (Id, CareTaskTemplateId, ScheduledStartAtUtc, ScheduledEndAtUtc, Status, CreatedAt, CreatedBy, IsDeleted)
        VALUES (@TaskOccurrencePendingId, @CareTaskTemplate1Id, DATEADD(hour, 2, CONVERT(datetime2, CONVERT(date, DATEADD(day, 1, @Now)))), DATEADD(minute, 30, DATEADD(hour, 2, CONVERT(datetime2, CONVERT(date, DATEADD(day, 1, @Now))))), 0, @Now, @FamilyUser1Id, 0);

    INSERT INTO dbo.CareTaskStatusHistories (Id, CareTaskOccurrenceId, PreviousStatus, NewStatus, ActionType, Note, PerformedByUserId, CreatedAt)
    SELECT source.Id, source.OccurrenceId, source.PreviousStatus, source.NewStatus, source.ActionType, source.Note, source.PerformedBy, source.CreatedAt
    FROM (VALUES
        ('88000000-0000-0000-0000-000000000201', @TaskOccurrenceCompletedId, CONVERT(tinyint, 0), CONVERT(tinyint, 1), N'Completed', N'Da nhac uong thuoc va ghi nhan ket qua.', @CaregiverUser1Id, DATEADD(day, -1, @Now)),
        ('88000000-0000-0000-0000-000000000202', @TaskOccurrenceOverdueId, CONVERT(tinyint, 0), CONVERT(tinyint, 2), N'AutoMarkedOverdue', N'Qua thoi gian thuc hien du kien.', NULL, DATEADD(day, -2, @Now)),
        ('88000000-0000-0000-0000-000000000203', @TaskOccurrencePendingId, NULL, CONVERT(tinyint, 0), N'Created', N'Nhiem vu da duoc tao.', @FamilyUser1Id, @Now)
    ) source(Id, OccurrenceId, PreviousStatus, NewStatus, ActionType, Note, PerformedBy, CreatedAt)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareTaskStatusHistories history WHERE history.Id = source.Id);

    DECLARE @Conversation1Id uniqueidentifier = '83000000-0000-0000-0000-000000000001';
    IF NOT EXISTS (SELECT 1 FROM dbo.Conversations WHERE Id = @Conversation1Id)
        INSERT INTO dbo.Conversations (Id, Type, Title, LastMessageAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Conversation1Id, 1, N'Trao doi cong viec cham soc nguoi cao tuoi', DATEADD(hour, -2, @Now), DATEADD(day, -2, @Now), @FamilyUser1Id, NULL, NULL, 0);

    INSERT INTO dbo.ConversationParticipants (Id, ConversationId, UserId, JoinedAt, IsHidden, IsBlocked, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
    SELECT NEWID(), @Conversation1Id, v.UserId, DATEADD(day, -2, @Now), 0, 0, @Now, @FamilyUser1Id, NULL, NULL, 0
    FROM (VALUES (@FamilyUser1Id), (@CaregiverUser1Id)) AS v(UserId)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.ConversationParticipants cp WHERE cp.ConversationId = @Conversation1Id AND cp.UserId = v.UserId AND cp.IsDeleted = 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Messages WHERE ConversationId = @Conversation1Id AND SenderUserId = @FamilyUser1Id AND Content = N'Chao chi Mai, gia dinh minh can ho tro tu thu 2 tuan sau.' AND IsDeleted = 0)
        INSERT INTO dbo.Messages (Id, ConversationId, SenderUserId, Content, MessageType, AttachmentUrl, ReadAt, IsDeleted, CreatedAt, UpdatedAt)
        VALUES (NEWID(), @Conversation1Id, @FamilyUser1Id, N'Chao chi Mai, gia dinh minh can ho tro tu thu 2 tuan sau.', 1, NULL, DATEADD(hour, -3, @Now), 0, DATEADD(hour, -4, @Now), NULL);

    IF NOT EXISTS (SELECT 1 FROM dbo.Messages WHERE ConversationId = @Conversation1Id AND SenderUserId = @CaregiverUser1Id AND Content = N'Em co the bat dau tu thu 2, minh hen trao doi them lich sinh hoat cua be nhe.' AND IsDeleted = 0)
        INSERT INTO dbo.Messages (Id, ConversationId, SenderUserId, Content, MessageType, AttachmentUrl, ReadAt, IsDeleted, CreatedAt, UpdatedAt)
        VALUES (NEWID(), @Conversation1Id, @CaregiverUser1Id, N'Em co the bat dau tu thu 2, minh hen trao doi them lich sinh hoat va gio uong thuoc nhe.', 1, NULL, NULL, 0, DATEADD(hour, -2, @Now), NULL);

    IF NOT EXISTS (SELECT 1 FROM dbo.FavoriteCaregivers WHERE FamilyProfileId = @FamilyProfile1Id AND CaregiverProfileId = @CaregiverProfile2Id AND IsDeleted = 0)
        INSERT INTO dbo.FavoriteCaregivers (Id, FamilyProfileId, CaregiverProfileId, Note, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), @FamilyProfile1Id, @CaregiverProfile2Id, N'Phu hop cho ca ban thoi gian neu can them nguoi.', @Now, @FamilyUser1Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.FavoriteCareRequests WHERE CaregiverProfileId = @CaregiverProfile3Id AND CareRequestId = @Job1Id AND IsDeleted = 0)
        INSERT INTO dbo.FavoriteCareRequests (Id, CaregiverProfileId, CareRequestId, Note, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), @CaregiverProfile3Id, @Job1Id, N'Gan nha va phu hop kinh nghiem so sinh.', @Now, @CaregiverUser3Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.ContactRequests WHERE FamilyProfileId = @FamilyProfile2Id AND CaregiverProfileId = @CaregiverProfile2Id AND IsDeleted = 0)
        INSERT INTO dbo.ContactRequests (Id, FamilyProfileId, CaregiverProfileId, Message, Status, ResponseMessage, RespondedAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), @FamilyProfile2Id, @CaregiverProfile2Id, N'Gia dinh muon trao doi them ve lich buoi chieu.', 1, NULL, NULL, @Now, @FamilyUser2Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.CaregiverCertificates WHERE CaregiverProfileId = @CaregiverProfile1Id AND Name = N'Chung chi so cap cuu co ban' AND IsDeleted = 0)
        INSERT INTO dbo.CaregiverCertificates (Id, CaregiverProfileId, Name, IssuingOrganization, IssueDate, ExpiryDate, CertificateUrl, VerificationStatus, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), @CaregiverProfile1Id, N'Chung chi so cap cuu co ban', N'Vietnam Red Cross', '2024-06-01', '2027-06-01', N'https://example.com/certificates/mai-first-aid.pdf', 2, @Now, @CaregiverUser1Id, NULL, NULL, 0);

    DECLARE @VerificationRequest1Id uniqueidentifier = '84000000-0000-0000-0000-000000000001';
    IF NOT EXISTS (SELECT 1 FROM dbo.VerificationRequests WHERE Id = @VerificationRequest1Id)
        INSERT INTO dbo.VerificationRequests (Id, CaregiverProfileId, Status, ReviewedBy, ReviewedAt, RejectionReason, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, RequestType)
        VALUES (@VerificationRequest1Id, @CaregiverProfile1Id, 2, @ModeratorUserId, DATEADD(day, -8, @Now), NULL, DATEADD(day, -10, @Now), @CaregiverUser1Id, NULL, NULL, 0, 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.VerificationDocuments WHERE VerificationRequestId = @VerificationRequest1Id AND DocumentType = 1 AND IsDeleted = 0)
        INSERT INTO dbo.VerificationDocuments (Id, VerificationRequestId, DocumentType, DocumentUrl, FileName, FileSize, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, ExpiryDate)
        VALUES (NEWID(), @VerificationRequest1Id, 1, N'https://example.com/documents/mai-cccd.pdf', N'mai-cccd.pdf', 340000, @Now, @CaregiverUser1Id, NULL, NULL, 0, '2030-01-01');

    DECLARE
        @BasicPlanId uniqueidentifier = '85000000-0000-0000-0000-000000000001',
        @PremiumPlanId uniqueidentifier = '85000000-0000-0000-0000-000000000002';

    IF NOT EXISTS (SELECT 1 FROM dbo.SubscriptionPlans WHERE Name = N'Basic' AND IsDeleted = 0)
        INSERT INTO dbo.SubscriptionPlans (Id, Name, Description, Price, DurationDays, Features, IsActive, SortOrder, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, CanUseRecommendation)
        VALUES (@BasicPlanId, N'Basic', N'Goi co ban cho phu huynh xem va luu ho so bao mau.', 99000, 30, N'{"contactLimit":5,"featured":false}', 1, 1, @Now, @ManagerUserId, NULL, NULL, 0, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.SubscriptionPlans WHERE Name = N'Premium' AND IsDeleted = 0)
        INSERT INTO dbo.SubscriptionPlans (Id, Name, Description, Price, DurationDays, Features, IsActive, SortOrder, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, CanUseRecommendation)
        VALUES (@PremiumPlanId, N'Premium', N'Goi nang cao co goi y bao mau phu hop va uu tien ho tro.', 199000, 30, N'{"contactLimit":20,"featured":true}', 1, 2, @Now, @ManagerUserId, NULL, NULL, 0, 1);

    SELECT @PremiumPlanId = Id FROM dbo.SubscriptionPlans WHERE Name = N'Premium' AND IsDeleted = 0;

    DECLARE @Transaction1Id uniqueidentifier = '86000000-0000-0000-0000-000000000001';
    IF NOT EXISTS (SELECT 1 FROM dbo.Transactions WHERE Id = @Transaction1Id)
        INSERT INTO dbo.Transactions (Id, UserId, Amount, PaymentGatewayTransactionId, Status, PaymentProvider, Description, Type, CreatedAt, CompletedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Transaction1Id, @FamilyUser1Id, 199000, N'SEED-TXN-0001', 2, 1, N'Thanh toan goi Premium seed data', 1, DATEADD(day, -4, @Now), DATEADD(day, -4, @Now), @FamilyUser1Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.UserSubscriptions WHERE UserId = @FamilyUser1Id AND Status = 1 AND IsDeleted = 0)
        INSERT INTO dbo.UserSubscriptions (Id, UserId, SubscriptionPlanId, StartDate, EndDate, Status, PaymentTransactionId, CreatedAt, CancelledAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), @FamilyUser1Id, @PremiumPlanId, DATEADD(day, -4, @Now), DATEADD(day, 26, @Now), 1, @Transaction1Id, DATEADD(day, -4, @Now), NULL, @FamilyUser1Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Reviews WHERE ReviewerUserId = @FamilyUser1Id AND BookingRecordId = @Booking1Id AND IsDeleted = 0)
        INSERT INTO dbo.Reviews (Id, ReviewerUserId, RevieweeUserId, BookingRecordId, Rating, Comment, IsVisible, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), @FamilyUser1Id, @CaregiverUser1Id, @Booking1Id, 5, N'Chi Mai dung gio, giao tiep voi be rat nhe nhang va ghi chep lich sinh hoat ro rang.', 1, @Now, @FamilyUser1Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Notifications WHERE UserId = @CaregiverUser1Id AND RelatedEntityId = @Job1Id AND RelatedEntityType = N'CareRequest' AND IsDeleted = 0)
        INSERT INTO dbo.Notifications (Id, UserId, Title, Content, Type, IsRead, RelatedEntityId, RelatedEntityType, CreatedAt, ReadAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), @CaregiverUser1Id, N'Ho so ung tuyen duoc chap nhan', N'Phu huynh da chap nhan ung tuyen cua ban cho cong viec cham be 8 thang.', 1, 0, @Job1Id, N'CareRequest', @Now, NULL, @FamilyUser1Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.BlogCategories WHERE Slug = N'kinh-nghiem-cham-soc-nguoi-cao-tuoi' AND IsDeleted = 0)
        INSERT INTO dbo.BlogCategories (Id, Name, Slug, SortOrder, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES ('87000000-0000-0000-0000-000000000001', N'Kinh nghiem cham soc nguoi cao tuoi', N'kinh-nghiem-cham-soc-nguoi-cao-tuoi', 1, @Now, @ModeratorUserId, NULL, NULL, 0);

    DECLARE @BlogCategoryId uniqueidentifier;
    SELECT @BlogCategoryId = Id FROM dbo.BlogCategories WHERE Slug = N'kinh-nghiem-cham-soc-nguoi-cao-tuoi' AND IsDeleted = 0;

    IF NOT EXISTS (SELECT 1 FROM dbo.Blogs WHERE Slug = N'cach-chon-nguoi-cham-soc-phu-hop' AND IsDeleted = 0)
        INSERT INTO dbo.Blogs (Id, Title, Slug, Summary, Content, ThumbnailUrl, AuthorUserId, CategoryId, Status, ViewCount, PublishedAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES ('87000000-0000-0000-0000-000000000101', N'Cach chon nguoi cham soc phu hop cho gia dinh', N'cach-chon-nguoi-cham-soc-phu-hop', N'Mot so tieu chi co ban khi phong van va thu viec nguoi cham soc.', N'Noi dung mau: gia dinh nen xem kinh nghiem, chung chi, thai do giao tiep va muc do phu hop voi nguoi cao tuoi.', NULL, @ModeratorUserId, @BlogCategoryId, 1, 120, DATEADD(day, -1, @Now), @Now, @ModeratorUserId, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.FAQs WHERE Question = N'Lam sao de lien he nguoi cham soc?' AND IsDeleted = 0)
        INSERT INTO dbo.FAQs (Id, Question, Answer, Category, SortOrder, IsActive, ViewCount, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), N'Lam sao de lien he nguoi cham soc?', N'Gia dinh can dang nhap, hoan thien ho so va gui yeu cau lien he den nguoi cham soc mong muon.', N'Family', 1, 1, 0, @Now, @ModeratorUserId, NULL, NULL, 0);

    -- Additional contact-request states for Family and Caregiver screens.
    INSERT INTO dbo.ContactRequests (Id, FamilyProfileId, CaregiverProfileId, Message, Status, ResponseMessage, RespondedAt, CreatedAt, CreatedBy, IsDeleted)
    SELECT source.Id, source.FamilyProfileId, source.CaregiverProfileId, source.Message, source.Status,
           source.ResponseMessage, source.RespondedAt, source.CreatedAt, source.CreatedBy, 0
    FROM (VALUES
        ('89000000-0000-0000-0000-000000000001', @FamilyProfile1Id, @CaregiverProfile1Id, N'Gia dinh da xem ho so va muon hen trao doi ve lich bat dau.', 1, N'Toi dong y trao doi them ve lich sinh hoat.', DATEADD(day, -2, @Now), DATEADD(day, -3, @Now), @FamilyUser1Id),
        ('89000000-0000-0000-0000-000000000002', @FamilyProfile1Id, @CaregiverProfile3Id, N'Gia dinh muon trao doi ve kinh nghiem cham soc ban dem.', 2, N'Hien tai toi chua the nhan lich cham soc ban dem.', DATEADD(day, -1, @Now), DATEADD(day, -2, @Now), @FamilyUser1Id)
    ) source(Id, FamilyProfileId, CaregiverProfileId, Message, Status, ResponseMessage, RespondedAt, CreatedAt, CreatedBy)
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.ContactRequests request
        WHERE request.FamilyProfileId = source.FamilyProfileId
          AND request.CaregiverProfileId = source.CaregiverProfileId
          AND request.IsDeleted = 0);

    -- Verification queue: approved, pending and rejected examples for Moderator testing.
    DECLARE
        @VerificationRequest2Id uniqueidentifier = '84000000-0000-0000-0000-000000000002',
        @VerificationRequest3Id uniqueidentifier = '84000000-0000-0000-0000-000000000003';

    IF NOT EXISTS (SELECT 1 FROM dbo.VerificationRequests WHERE Id = @VerificationRequest2Id)
        INSERT INTO dbo.VerificationRequests (Id, CaregiverProfileId, Status, CreatedAt, CreatedBy, IsDeleted, RequestType)
        VALUES (@VerificationRequest2Id, @CaregiverProfile3Id, 1, DATEADD(hour, -6, @Now), @CaregiverUser3Id, 0, 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.VerificationRequests WHERE Id = @VerificationRequest3Id)
        INSERT INTO dbo.VerificationRequests (Id, CaregiverProfileId, Status, ReviewedBy, ReviewedAt, RejectionReason, CreatedAt, CreatedBy, IsDeleted, RequestType)
        VALUES (@VerificationRequest3Id, @CaregiverProfile2Id, 3, @ModeratorUserId, DATEADD(day, -20, @Now), N'Anh chup giay to khong ro, vui long gui lai ban moi.', DATEADD(day, -22, @Now), @CaregiverUser2Id, 0, 1);

    INSERT INTO dbo.VerificationDocuments (Id, VerificationRequestId, DocumentType, DocumentUrl, FileName, FileSize, CreatedAt, CreatedBy, IsDeleted, ExpiryDate)
    SELECT source.Id, source.VerificationRequestId, source.DocumentType, source.DocumentUrl, source.FileName,
           source.FileSize, source.CreatedAt, source.CreatedBy, 0, source.ExpiryDate
    FROM (VALUES
        ('84000000-0000-0000-0000-000000000101', @VerificationRequest2Id, 1, N'https://example.com/documents/hanh-id-front.jpg', N'hanh-id-front.jpg', 410000, DATEADD(hour, -6, @Now), @CaregiverUser3Id, CONVERT(datetime2, '2031-01-01')),
        ('84000000-0000-0000-0000-000000000102', @VerificationRequest2Id, 4, N'https://example.com/documents/hanh-selfie.jpg', N'hanh-selfie.jpg', 520000, DATEADD(hour, -6, @Now), @CaregiverUser3Id, CONVERT(datetime2, NULL)),
        ('84000000-0000-0000-0000-000000000103', @VerificationRequest3Id, 1, N'https://example.com/documents/thao-id-unreadable.jpg', N'thao-id-unreadable.jpg', 180000, DATEADD(day, -22, @Now), @CaregiverUser2Id, CONVERT(datetime2, '2030-01-01'))
    ) source(Id, VerificationRequestId, DocumentType, DocumentUrl, FileName, FileSize, CreatedAt, CreatedBy, ExpiryDate)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.VerificationDocuments document WHERE document.Id = source.Id);

    DECLARE @BasicPlanSeedId uniqueidentifier;
    SELECT @BasicPlanSeedId = Id FROM dbo.SubscriptionPlans WHERE Name = N'Basic' AND IsDeleted = 0;

    DECLARE @Transaction2Id uniqueidentifier = '86000000-0000-0000-0000-000000000002';
    IF NOT EXISTS (SELECT 1 FROM dbo.Transactions WHERE Id = @Transaction2Id)
        INSERT INTO dbo.Transactions (Id, UserId, Amount, PaymentGatewayTransactionId, Status, PaymentProvider, Description, Type, CreatedAt, CompletedAt, CreatedBy, IsDeleted)
        VALUES (@Transaction2Id, @FamilyUser2Id, 99000, N'SEED-TXN-0002', 2, 2, N'Giao dich goi Basic da het han.', 1, DATEADD(day, -45, @Now), DATEADD(day, -45, @Now), @FamilyUser2Id, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.UserSubscriptions WHERE UserId = @FamilyUser2Id AND PaymentTransactionId = @Transaction2Id AND IsDeleted = 0)
        INSERT INTO dbo.UserSubscriptions (Id, UserId, SubscriptionPlanId, StartDate, EndDate, Status, PaymentTransactionId, CreatedAt, CreatedBy, IsDeleted)
        VALUES ('86000000-0000-0000-0000-000000000102', @FamilyUser2Id, @BasicPlanSeedId, DATEADD(day, -45, @Now), DATEADD(day, -15, @Now), 0, @Transaction2Id, DATEADD(day, -45, @Now), @FamilyUser2Id, 0);

    -- Reports and audit trails drive Moderator history and Manager audit-log screens.
    INSERT INTO dbo.Reports (Id, ReporterUserId, ReportedEntityId, ReportedEntityType, Reason, Evidence, Status, Severity, CreatedAt, CreatedBy, IsDeleted)
    SELECT source.Id, source.ReporterUserId, source.ReportedEntityId, source.ReportedEntityType, source.Reason,
           source.Evidence, source.Status, source.Severity, source.CreatedAt, source.ReporterUserId, 0
    FROM (VALUES
        ('8A000000-0000-0000-0000-000000000001', @FamilyUser2Id, @CaregiverUser3Id, N'User', N'Ho so caregiver co thong tin chua ro rang.', N'Can kiem tra lai ho so va giay to xac minh.', 0, 1, DATEADD(hour, -4, @Now)),
        ('8A000000-0000-0000-0000-000000000002', @FamilyUser1Id, @Job4Id, N'CareRequest', N'Noi dung bai dang thieu thong tin ca lam.', NULL, 1, 0, DATEADD(day, -3, @Now))
    ) source(Id, ReporterUserId, ReportedEntityId, ReportedEntityType, Reason, Evidence, Status, Severity, CreatedAt)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Reports report WHERE report.Id = source.Id);

    UPDATE dbo.Reports
    SET HandledBy = @ModeratorUserId,
        HandledAt = DATEADD(day, -2, @Now),
        Resolution = N'Yeu cau gia dinh bo sung thong tin lich cham soc.',
        ActionTaken = N'RequestUpdated',
        UpdatedAt = @Now,
        UpdatedBy = @ModeratorUserId
    WHERE Id = '8A000000-0000-0000-0000-000000000002' AND IsDeleted = 0;

    INSERT INTO dbo.UserAccountStatusHistories (Id, UserId, PreviousStatus, NewStatus, Reason, CreatedAt, CreatedBy, IsDeleted)
    SELECT '8B000000-0000-0000-0000-000000000001', @CaregiverBannedUserId, 1, 4,
           N'Tai khoan mau bi khoa de test luong Moderator mo khoa.', DATEADD(day, -1, @Now), @ModeratorUserId, 0
    WHERE NOT EXISTS (SELECT 1 FROM dbo.UserAccountStatusHistories WHERE Id = '8B000000-0000-0000-0000-000000000001');

    INSERT INTO dbo.AuditLogs (Id, UserId, Action, EntityType, EntityId, OldValue, NewValue, CreatedAt, IsDeleted)
    SELECT source.Id, source.UserId, source.Action, source.EntityType, source.EntityId, source.OldValue, source.NewValue, source.CreatedAt, 0
    FROM (VALUES
        ('8C000000-0000-0000-0000-000000000001', @ModeratorUserId, N'Moderation.CareRequest.Approved', N'CareRequest', @Job1Id, N'{"status":"Pending"}', N'{"status":"Approved"}', DATEADD(day, -2, @Now)),
        ('8C000000-0000-0000-0000-000000000002', @ModeratorUserId, N'Moderation.AccountStatusChanged', N'User', @CaregiverBannedUserId, N'{"status":"Active"}', N'{"status":"Banned"}', DATEADD(day, -1, @Now)),
        ('8C000000-0000-0000-0000-000000000003', @ManagerUserId, N'Manager.SubscriptionPlan.Updated', N'SubscriptionPlan', @PremiumPlanId, N'{"price":179000}', N'{"price":199000}', DATEADD(hour, -8, @Now))
    ) source(Id, UserId, Action, EntityType, EntityId, OldValue, NewValue, CreatedAt)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.AuditLogs log WHERE log.Id = source.Id);

    INSERT INTO dbo.Notifications (Id, UserId, Title, Content, Type, IsRead, RelatedEntityId, RelatedEntityType, CreatedAt, CreatedBy, IsDeleted)
    SELECT source.Id, source.UserId, source.Title, source.Content, source.Type, source.IsRead,
           source.RelatedEntityId, source.RelatedEntityType, source.CreatedAt, source.CreatedBy, 0
    FROM (VALUES
        ('8D000000-0000-0000-0000-000000000001', @FamilyUser1Id, N'Nhiem vu cham soc da hoan thanh', N'Caregiver da hoan thanh nhiem vu nhac uong thuoc buoi sang.', 101, 0, @TaskOccurrenceCompletedId, N'CareTaskOccurrence', DATEADD(day, -1, @Now), @CaregiverUser1Id),
        ('8D000000-0000-0000-0000-000000000002', @CaregiverUser1Id, N'Nhac nhiem vu cham soc', N'Ban co nhiem vu nhac uong thuoc vao ngay mai.', 100, 0, @TaskOccurrencePendingId, N'CareTaskOccurrence', @Now, @FamilyUser1Id),
        ('8D000000-0000-0000-0000-000000000003', @CaregiverBannedUserId, N'Tai khoan da bi khoa', N'Tai khoan mau dang o trang thai khoa de test luong Moderator mo khoa.', 106, 0, @CaregiverBannedUserId, N'User', DATEADD(day, -1, @Now), @ModeratorUserId)
    ) source(Id, UserId, Title, Content, Type, IsRead, RelatedEntityId, RelatedEntityType, CreatedAt, CreatedBy)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Notifications notification WHERE notification.Id = source.Id);

    -- System settings mirror the default registry so local configuration screens have data immediately.
    INSERT INTO dbo.SystemSettings (Id, [Key], [Value], Description, DataType, CreatedAt, CreatedBy, IsDeleted)
    SELECT NEWID(), source.[Key], source.[Value], source.Description, source.DataType, @Now, @ManagerUserId, 0
    FROM (VALUES
        (N'Jwt.AccessTokenMinutes', N'30', N'Thoi han access token (phut).', N'Integer'),
        (N'Auth.RefreshTokenDays', N'7', N'Thoi han refresh token (ngay).', N'Integer'),
        (N'Auth.OtpExpirationMinutes', N'10', N'Thoi han OTP (phut).', N'Integer'),
        (N'Auth.MaxOtpAttempts', N'5', N'So lan nhap OTP sai toi da.', N'Integer'),
        (N'Login.MaxFailedAttempts', N'5', N'So lan dang nhap sai truoc khi khoa tam thoi.', N'Integer'),
        (N'Login.LockoutMinutes', N'15', N'Thoi gian khoa tam thoi (phut).', N'Integer'),
        (N'Email.FromName', N'CareNest', N'Ten hien thi cua email gui di.', N'String'),
        (N'Email.FromEmail', N'noreply@carenest.local', N'Email gui di cho moi truong local.', N'Email')
    ) source([Key], [Value], Description, DataType)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.SystemSettings setting WHERE setting.[Key] = source.[Key] AND setting.IsDeleted = 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.SystemSettings WHERE [Key] = N'SeedDataVersion' AND IsDeleted = 0)
        INSERT INTO dbo.SystemSettings (Id, [Key], [Value], Description, DataType, CreatedAt, CreatedBy, IsDeleted)
        VALUES (NEWID(), N'SeedDataVersion', N'2026-10-13', N'Danh dau bo du lieu mau cho CareNest.', N'String', @Now, @ManagerUserId, 0);
    ELSE
        UPDATE dbo.SystemSettings
        SET [Value] = N'2026-10-13', UpdatedAt = @Now, UpdatedBy = @ManagerUserId
        WHERE [Key] = N'SeedDataVersion' AND IsDeleted = 0;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO

-- Part 2: complete sample journeys and table coverage.
/*
  CareNest local SQL Server sample data. Create an empty CareNestDB, run
  finaldb.sql, then run this file. It includes the required base seed.
  The script fills business tables to at least 20 rows and builds 20 isolated
  Family/Caregiver care journeys. Existing rows are kept.
  Roles and Permissions are controlled application catalogs and are not padded
  with fake values; sysdiagrams and RoleConsolidationUserRoleBackup are excluded.
  Synthetic accounts created below use Password123!.
  Media URLs/keys below are placeholders; no files are uploaded to Azure Blob.
  Run on a disposable development database only.
*/
USE [CareNestDB];
GO
SET XACT_ABORT ON;
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'dbo.CareTaskEvidences', N'U') IS NULL
       OR OBJECT_ID(N'dbo.CustomerSupportRequests', N'U') IS NULL
       OR OBJECT_ID(N'dbo.ContractScheduleSlots', N'U') IS NULL
       OR COL_LENGTH(N'dbo.Transactions', N'PaymentProvider') IS NULL
        THROW 51000, N'Apply all CareNest migrations before running Seed20.', 1;

    DECLARE @Now datetime2(7) = SYSUTCDATETIME();
    DECLARE @Need int;
    DECLARE @FamilyRole uniqueidentifier = (SELECT TOP (1) Id FROM dbo.Roles WHERE Name = N'Family' AND IsDeleted = 0);
    DECLARE @CaregiverRole uniqueidentifier = (SELECT TOP (1) Id FROM dbo.Roles WHERE Name = N'Caregiver' AND IsDeleted = 0);
    DECLARE @ModeratorUser uniqueidentifier = (SELECT TOP (1) u.Id FROM dbo.Users u JOIN dbo.UserRoles ur ON ur.UserId=u.Id JOIN dbo.Roles r ON r.Id=ur.RoleId WHERE r.Name=N'Moderator' AND u.IsDeleted=0);
    DECLARE @StaffUser uniqueidentifier = (SELECT TOP (1) u.Id FROM dbo.Users u JOIN dbo.UserRoles ur ON ur.UserId=u.Id JOIN dbo.Roles r ON r.Id=ur.RoleId WHERE r.Name IN (N'Manager', N'Admin') AND u.IsDeleted=0);
    DECLARE @Hash nvarchar(500) = N'$2a$11$Pw5TgFQc8OYpTuoVaxGaYeZcYrlXm52on5oRzg/jy4sTI6lD/jAOK';
    IF @FamilyRole IS NULL OR @CaregiverRole IS NULL OR @ModeratorUser IS NULL OR @StaffUser IS NULL
        THROW 51001, N'Run Database/CareNest_SeedData.sql first to create the standard roles and staff.', 1;

    CREATE TABLE #N (n int NOT NULL PRIMARY KEY);
    INSERT #N(n) VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20);
    CREATE TABLE #Ids (n int NOT NULL PRIMARY KEY, FamilyUserId uniqueidentifier NOT NULL, FamilyProfileId uniqueidentifier NOT NULL, CaregiverUserId uniqueidentifier NOT NULL, CaregiverProfileId uniqueidentifier NOT NULL);
    INSERT #Ids(n,FamilyUserId,FamilyProfileId,CaregiverUserId,CaregiverProfileId)
    SELECT n,
      CONVERT(uniqueidentifier, CONCAT('B2010000-0000-0000-0000-', RIGHT('000000000000'+CONVERT(varchar(12),n),12))),
      CONVERT(uniqueidentifier, CONCAT('B2020000-0000-0000-0000-', RIGHT('000000000000'+CONVERT(varchar(12),n),12))),
      CONVERT(uniqueidentifier, CONCAT('B2030000-0000-0000-0000-', RIGHT('000000000000'+CONVERT(varchar(12),n),12))),
      CONVERT(uniqueidentifier, CONCAT('B2040000-0000-0000-0000-', RIGHT('000000000000'+CONVERT(varchar(12),n),12)))
    FROM #N;

    INSERT dbo.Users (Id,Email,PasswordHash,FirstName,LastName,PhoneNumber,DateOfBirth,Gender,Address,City,District,Latitude,Longitude,Status,EmailConfirmed,PhoneConfirmed,AuthProvider,CreatedAt,CreatedBy,IsDeleted,FailedLoginCount)
    SELECT i.FamilyUserId,CONCAT(N'seed20.family.',i.n,N'@carenest.local'),@Hash,N'Gia đình',CONCAT(N'Mẫu ',i.n),CONCAT(N'0988',RIGHT('000000'+CONVERT(varchar(6),i.n),6)),DATEADD(YEAR,-35,CONVERT(date,@Now)),i.n%2,N'Địa chỉ dữ liệu mẫu',N'Thành phố Hồ Chí Minh',N'Phường Sài Gòn',10.7769+CONVERT(decimal(8,5),i.n)/1000,106.7009+CONVERT(decimal(8,5),i.n)/1000,1,1,0,0,@Now,@StaffUser,0,0
    FROM #Ids i WHERE NOT EXISTS (SELECT 1 FROM dbo.Users u WHERE u.Id=i.FamilyUserId);
    INSERT dbo.Users (Id,Email,PasswordHash,FirstName,LastName,PhoneNumber,DateOfBirth,Gender,Address,City,District,Latitude,Longitude,Status,EmailConfirmed,PhoneConfirmed,AuthProvider,CreatedAt,CreatedBy,IsDeleted,FailedLoginCount)
    SELECT i.CaregiverUserId,CONCAT(N'seed20.caregiver.',i.n,N'@carenest.local'),@Hash,N'Chăm sóc',CONCAT(N'Mẫu ',i.n),CONCAT(N'0989',RIGHT('000000'+CONVERT(varchar(6),i.n),6)),DATEADD(YEAR,-30,CONVERT(date,@Now)),i.n%2,N'Địa chỉ dữ liệu mẫu',N'Thành phố Hồ Chí Minh',N'Phường Sài Gòn',10.7869+CONVERT(decimal(8,5),i.n)/1000,106.7109+CONVERT(decimal(8,5),i.n)/1000,1,1,0,0,@Now,@StaffUser,0,0
    FROM #Ids i WHERE NOT EXISTS (SELECT 1 FROM dbo.Users u WHERE u.Id=i.CaregiverUserId);

    INSERT dbo.UserRoles (Id,UserId,RoleId,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),i.FamilyUserId,@FamilyRole,@Now,@StaffUser,0 FROM #Ids i
    WHERE NOT EXISTS (SELECT 1 FROM dbo.UserRoles ur WHERE ur.UserId=i.FamilyUserId AND ur.RoleId=@FamilyRole);
    INSERT dbo.UserRoles (Id,UserId,RoleId,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),i.CaregiverUserId,@CaregiverRole,@Now,@StaffUser,0 FROM #Ids i
    WHERE NOT EXISTS (SELECT 1 FROM dbo.UserRoles ur WHERE ur.UserId=i.CaregiverUserId AND ur.RoleId=@CaregiverRole);

    INSERT dbo.FamilyProfiles (Id,UserId,FamilyDescription,NumberOfElders,CreatedAt,CreatedBy,IsDeleted)
    SELECT i.FamilyProfileId,i.FamilyUserId,CONCAT(N'Gia đình dữ liệu mẫu số ',i.n),1,@Now,i.FamilyUserId,0
    FROM #Ids i WHERE NOT EXISTS (SELECT 1 FROM dbo.FamilyProfiles f WHERE f.UserId=i.FamilyUserId);
    INSERT dbo.CaregiverProfiles (Id,UserId,Bio,YearsOfExperience,EducationLevel,ExpectedRateMin,ExpectedRateMax,RateType,MaxTravelDistance,VerificationStatus,TotalReviews,ProfileCompleteness,CreatedAt,CreatedBy,IsDeleted)
    SELECT i.CaregiverProfileId,i.CaregiverUserId,CONCAT(N'Người chăm sóc dữ liệu mẫu số ',i.n),1+i.n%8,2,100000,250000,1,15,2,0,80,@Now,i.CaregiverUserId,0
    FROM #Ids i WHERE NOT EXISTS (SELECT 1 FROM dbo.CaregiverProfiles c WHERE c.UserId=i.CaregiverUserId);

    SELECT i.n,f.Id,f.UserId INTO #F FROM #Ids i JOIN dbo.FamilyProfiles f ON f.Id=i.FamilyProfileId WHERE f.IsDeleted=0;
    SELECT i.n,c.Id,c.UserId INTO #C FROM #Ids i JOIN dbo.CaregiverProfiles c ON c.Id=i.CaregiverProfileId WHERE c.IsDeleted=0;
    SELECT ROW_NUMBER() OVER (ORDER BY u.Id) AS n,u.Id INTO #U FROM dbo.Users u JOIN #Ids i ON u.Id IN (i.FamilyUserId,i.CaregiverUserId) WHERE u.IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.BlogCategories;
    INSERT dbo.BlogCategories (Id,Name,Slug,SortOrder,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),CONCAT(N'Chủ đề chăm sóc mẫu ',n),CONCAT('seed20-blog-category-',n),100+n,@Now,@ModeratorUser,0
    FROM #N ORDER BY n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Skills;
    INSERT dbo.Skills (Id,Name,Category,Description,SortOrder,IsActive,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),CONCAT(N'Kỹ năng chăm sóc mẫu ',n),N'Chăm sóc người cao tuổi',CONCAT(N'Kỹ năng dữ liệu mẫu ',n),100+n,1,@Now,@StaffUser,0 FROM #N ORDER BY n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.SubscriptionPlans;
    INSERT dbo.SubscriptionPlans (Id,Name,Description,Price,DurationDays,Features,IsActive,SortOrder,CreatedAt,CreatedBy,IsDeleted,CanUseRecommendation)
    SELECT TOP (@Need) NEWID(),CONCAT(N'Gói dữ liệu mẫu ',n),N'Chỉ dùng để thử nghiệm dữ liệu',100000+n*10000,30,N'{"MonthlyCareRequestLimit":10,"ListingDurationDays":30}',0,100+n,@Now,@StaffUser,0,0 FROM #N ORDER BY n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.ContractTemplates;
    INSERT dbo.ContractTemplates (Id,Name,Content,Version,IsActive,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),CONCAT(N'Mẫu hợp đồng thử nghiệm ',n),CONCAT(N'Hợp đồng chăm sóc dữ liệu mẫu số ',n),N'1.0',0,@Now,@StaffUser,0 FROM #N ORDER BY n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.SystemSettings;
    INSERT dbo.SystemSettings (Id,[Key],[Value],Description,DataType,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),CONCAT(N'seed20.demo.',n),N'false',N'Cài đặt dữ liệu mẫu, không được ứng dụng sử dụng',N'boolean',@Now,@StaffUser,0 FROM #N ORDER BY n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.FAQs;
    INSERT dbo.FAQs (Id,Question,Answer,Category,SortOrder,IsActive,ViewCount,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),CONCAT(N'Câu hỏi chăm sóc mẫu ',n,N'?'),CONCAT(N'Câu trả lời dữ liệu mẫu ',n),N'Dữ liệu mẫu',100+n,1,0,@Now,@ModeratorUser,0 FROM #N ORDER BY n;

    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id INTO #Skills FROM dbo.Skills WHERE IsDeleted=0 AND IsActive=1;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id INTO #Plans FROM dbo.SubscriptionPlans WHERE IsDeleted=0 AND IsActive=1;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id INTO #ContractTemplates FROM dbo.ContractTemplates WHERE IsDeleted=0;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id INTO #Categories FROM dbo.BlogCategories WHERE IsDeleted=0;

    -- One elder and one published care request per dedicated sample family.
    INSERT dbo.ElderProfiles (Id,FamilyProfileId,SpecialNeeds,Notes,CreatedAt,CreatedBy,IsDeleted,Characteristic,ElderCareLevel)
    SELECT NEWID(),f.Id,N'Cần hỗ trợ sinh hoạt hằng ngày',N'Hồ sơ người cao tuổi dữ liệu mẫu',@Now,f.UserId,0,CONCAT(N'Người cao tuổi mẫu ',f.n),CONVERT(tinyint,f.n%3)
    FROM #F f WHERE NOT EXISTS (SELECT 1 FROM dbo.ElderProfiles e WHERE e.FamilyProfileId=f.Id AND e.IsDeleted=0) ORDER BY f.n;
    SELECT f.n,e.Id,e.FamilyProfileId INTO #E FROM #F f JOIN dbo.ElderProfiles e ON e.FamilyProfileId=f.Id WHERE e.IsDeleted=0;

    INSERT dbo.CareRequests (Id,FamilyProfileId,ElderProfileId,Title,Description,CareType,RateMin,RateMax,RateType,RateNegotiable,NumberOfElders,Location,City,District,Latitude,Longitude,Status,ModerationStatus,ModeratedBy,ModeratedAt,PublishedAt,ExpiresAt,CreatedAt,CreatedBy,IsDeleted,MinCaregiverAge,MaxCaregiverAge)
    SELECT NEWID(),e.FamilyProfileId,e.Id,CONCAT(N'Cần người chăm sóc người cao tuổi mẫu ',e.n),CONCAT(N'Gia đình cần hỗ trợ chăm sóc người cao tuổi trong dữ liệu mẫu số ',e.n,N'.'),1,100000,250000,1,0,1,CONCAT(N'Địa chỉ thử nghiệm số ',e.n),N'Thành phố Hồ Chí Minh',N'Phường Sài Gòn',10.7769+CONVERT(decimal(8,5),e.n)/1000,106.7009+CONVERT(decimal(8,5),e.n)/1000,1,2,@ModeratorUser,@Now,@Now,DATEADD(DAY,90,@Now),@Now,f.UserId,0,20,65
    FROM #E e JOIN #F f ON f.Id=e.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareRequests r WHERE r.ElderProfileId=e.Id AND r.Title=CONCAT(N'Cần người chăm sóc người cao tuổi mẫu ',e.n) AND r.IsDeleted=0);
    SELECT f.n,r.Id,r.FamilyProfileId,r.ElderProfileId INTO #R FROM #F f JOIN dbo.CareRequests r ON r.FamilyProfileId=f.Id AND r.Title=CONCAT(N'Cần người chăm sóc người cao tuổi mẫu ',f.n) WHERE r.IsDeleted=0;

    INSERT dbo.CareRequirements (Id,CareRequestId,SkillId,IsRequired,MinProficiencyLevel,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),r.Id,s.Id,1,1,@Now,f.UserId,0
    FROM #R r JOIN #F f ON f.Id=r.FamilyProfileId CROSS JOIN (SELECT TOP (1) Id FROM #Skills ORDER BY n) s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareRequirements cr WHERE cr.CareRequestId=r.Id AND cr.SkillId=s.Id)
    ;

    INSERT dbo.CareScheduleRequirements (Id,CareRequestId,DayOfWeek,TimeSlot,IsRequired,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),r.Id,DATEDIFF(DAY,CONVERT(date,'19000107'),DATEADD(DAY,7+r.n,CONVERT(date,@Now)))%7,0,1,@Now,f.UserId,0
    FROM #R r JOIN #F f ON f.Id=r.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareScheduleRequirements x WHERE x.CareRequestId=r.Id AND x.DayOfWeek=DATEDIFF(DAY,CONVERT(date,'19000107'),DATEADD(DAY,7+r.n,CONVERT(date,@Now)))%7 AND x.TimeSlot=0);

    INSERT dbo.CaregiverSkills (Id,CaregiverProfileId,SkillId,ProficiencyLevel,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),c.Id,s.Id,2,@Now,c.UserId,0
    FROM #C c CROSS JOIN (SELECT TOP (1) Id FROM #Skills ORDER BY n) s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CaregiverSkills x WHERE x.CaregiverProfileId=c.Id AND x.SkillId=s.Id)
    ;

    INSERT dbo.CaregiverAvailabilities (Id,CaregiverProfileId,DayOfWeek,TimeSlot,IsAvailable,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),c.Id,DATEDIFF(DAY,CONVERT(date,'19000107'),DATEADD(DAY,7+c.n,CONVERT(date,@Now)))%7,0,1,@Now,c.UserId,0
    FROM #C c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CaregiverAvailabilities x WHERE x.CaregiverProfileId=c.Id AND x.DayOfWeek=DATEDIFF(DAY,CONVERT(date,'19000107'),DATEADD(DAY,7+c.n,CONVERT(date,@Now)))%7 AND x.TimeSlot=0);

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CaregiverCertificates;
    INSERT dbo.CaregiverCertificates (Id,CaregiverProfileId,Name,IssuingOrganization,IssueDate,ExpiryDate,CertificateUrl,VerificationStatus,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),c.Id,CONCAT(N'Chứng chỉ chăm sóc mẫu ',c.n),N'Cơ sở đào tạo dữ liệu mẫu',DATEADD(YEAR,-1,CONVERT(date,@Now)),DATEADD(YEAR,2,CONVERT(date,@Now)),NULL,0,@Now,c.UserId,0 FROM #C c ORDER BY c.n;

    INSERT dbo.CareApplications (Id,CareRequestId,CaregiverProfileId,Status,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),r.Id,c.Id,1,@Now,c.UserId,0
    FROM #R r JOIN #C c ON c.n=r.n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareApplications x WHERE x.CareRequestId=r.Id AND x.CaregiverProfileId=c.Id)
    ORDER BY r.n,c.n;
    SELECT r.n,a.Id,a.CareRequestId,a.CaregiverProfileId,r.FamilyProfileId INTO #A
    FROM #R r JOIN #C c ON c.n=r.n JOIN dbo.CareApplications a ON a.CareRequestId=r.Id AND a.CaregiverProfileId=c.Id WHERE a.IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.ContactRequests;
    INSERT dbo.ContactRequests (Id,FamilyProfileId,CaregiverProfileId,Message,Status,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),f.Id,c.Id,CONCAT(N'Lời mời trao đổi thử nghiệm ',f.n,N'-',c.n),0,@Now,f.UserId,0
    FROM #F f CROSS JOIN #C c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.ContactRequests x WHERE x.FamilyProfileId=f.Id AND x.CaregiverProfileId=c.Id)
    ORDER BY f.n,c.n;

    -- Accepted pairs can use the sample conversations and direct-hire flow.
    UPDATE cr SET Status=1,RespondedAt=@Now,ResponseMessage=N'Đồng ý trao đổi về lịch chăm sóc mẫu',UpdatedAt=@Now,UpdatedBy=c.UserId
    FROM dbo.ContactRequests cr JOIN #F f ON f.Id=cr.FamilyProfileId JOIN #C c ON c.Id=cr.CaregiverProfileId AND c.n=f.n
    WHERE cr.Status=0 AND cr.IsDeleted=0;
    INSERT dbo.ContactRequests (Id,FamilyProfileId,CaregiverProfileId,Message,Status,ResponseMessage,RespondedAt,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),f.Id,c.Id,CONCAT(N'Lời mời trao đổi thử nghiệm ',f.n,N'-',c.n),1,N'Đồng ý trao đổi về lịch chăm sóc mẫu',@Now,@Now,f.UserId,0
    FROM #F f JOIN #C c ON c.n=f.n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.ContactRequests x WHERE x.FamilyProfileId=f.Id AND x.CaregiverProfileId=c.Id);

    INSERT dbo.BookingRecords (Id,CareApplicationId,FamilyProfileId,CaregiverProfileId,StartDate,EndDate,ContractDuration,Status,FamilyConfirmedAt,CaregiverConfirmedAt,ContractTemplateId,AgreedRate,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),a.Id,a.FamilyProfileId,a.CaregiverProfileId,DATEADD(DAY,7+a.n,CONVERT(date,@Now)),DATEADD(DAY,37+a.n,CONVERT(date,@Now)),30,1,@Now,@Now,(SELECT TOP (1) Id FROM #ContractTemplates ORDER BY n),180000,@Now,f.UserId,0
    FROM #A a JOIN dbo.FamilyProfiles f ON f.Id=a.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.BookingRecords b WHERE b.CareApplicationId=a.Id AND b.StartDate>=CONVERT(date,b.CreatedAt) AND b.IsDeleted=0)
    ORDER BY a.n;
    SELECT a.n,b.Id,b.CareApplicationId,b.FamilyProfileId,b.CaregiverProfileId INTO #B FROM #A a JOIN dbo.BookingRecords b ON b.CareApplicationId=a.Id WHERE b.IsDeleted=0 AND b.StartDate>=CONVERT(date,b.CreatedAt);
    UPDATE b SET FamilyConfirmedAt=COALESCE(b.FamilyConfirmedAt,b.CreatedAt),CaregiverConfirmedAt=COALESCE(b.CaregiverConfirmedAt,b.CreatedAt)
    FROM dbo.BookingRecords b JOIN #B sample ON sample.Id=b.Id;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Consultations;
    INSERT dbo.Consultations (Id,CareApplicationId,FamilyProfileId,CaregiverProfileId,ScheduledAt,MeetingLink,Status,Notes,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),a.Id,a.FamilyProfileId,a.CaregiverProfileId,DATEADD(DAY,a.n,@Now),NULL,0,N'Buổi tư vấn dữ liệu mẫu',@Now,f.UserId,0
    FROM #A a JOIN dbo.FamilyProfiles f ON f.Id=a.FamilyProfileId ORDER BY a.n;

    INSERT dbo.Contracts (Id,BookingRecordId,ContractTemplateId,ContractContent,SignedByFamily,SignedByCaregiver,Status,SignedAt,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),b.Id,(SELECT TOP (1) Id FROM #ContractTemplates ORDER BY n),CONCAT(N'Nội dung hợp đồng chăm sóc thử nghiệm ',b.n),1,1,1,@Now,@Now,f.UserId,0
    FROM #B b JOIN dbo.FamilyProfiles f ON f.Id=b.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Contracts x WHERE x.BookingRecordId=b.Id)
    ORDER BY b.n;
    SELECT b.n,k.Id,k.BookingRecordId INTO #K FROM #B b JOIN dbo.Contracts k ON k.BookingRecordId=b.Id WHERE k.IsDeleted=0;

    INSERT dbo.ContractScheduleSlots (Id,ContractId,DayOfWeek,TimeSlot,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),k.Id,DATEDIFF(DAY,CONVERT(date,'19000107'),b.StartDate)%7,0,@Now,@StaffUser,0
    FROM #K k JOIN dbo.BookingRecords b ON b.Id=k.BookingRecordId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.ContractScheduleSlots x WHERE x.ContractId=k.Id AND x.DayOfWeek=DATEDIFF(DAY,CONVERT(date,'19000107'),b.StartDate)%7 AND x.TimeSlot=0);

    INSERT dbo.CareTaskTemplates (Id,ContractId,ElderProfileId,Title,Description,RepeatPattern,StartDate,EndDate,ScheduledStartTime,ScheduledEndTime,DaysOfWeekMask,TimeZoneId,ReminderOffsetMinutes,IsActive,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),k.Id,e.Id,CONCAT(N'Nhắc uống thuốc mẫu ',k.n),N'Nhiệm vụ chăm sóc trong dữ liệu mẫu',1,b.StartDate,b.StartDate,CONVERT(time,'09:00:00'),CONVERT(time,'09:30:00'),NULL,N'SE Asia Standard Time',15,1,@Now,f.UserId,0
    FROM #K k JOIN dbo.BookingRecords b ON b.Id=k.BookingRecordId JOIN dbo.FamilyProfiles f ON f.Id=b.FamilyProfileId
    CROSS APPLY (SELECT TOP (1) Id FROM dbo.ElderProfiles e WHERE e.FamilyProfileId=b.FamilyProfileId AND e.IsDeleted=0 ORDER BY e.Id) e
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareTaskTemplates t WHERE t.ContractId=k.Id AND t.Title=CONCAT(N'Nhắc uống thuốc mẫu ',k.n) AND t.IsDeleted=0);
    SELECT k.n,t.Id,t.ContractId INTO #TaskTemplates FROM #K k JOIN dbo.CareTaskTemplates t ON t.ContractId=k.Id AND t.Title=CONCAT(N'Nhắc uống thuốc mẫu ',k.n) WHERE t.IsDeleted=0;

    INSERT dbo.CareTaskOccurrences (Id,CareTaskTemplateId,ScheduledStartAtUtc,ScheduledEndAtUtc,Status,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),t.Id,DATEADD(HOUR,2,CONVERT(datetime2,ct.StartDate)),DATEADD(MINUTE,30,DATEADD(HOUR,2,CONVERT(datetime2,ct.StartDate))),0,@Now,@StaffUser,0
    FROM #TaskTemplates t JOIN dbo.CareTaskTemplates ct ON ct.Id=t.Id
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareTaskOccurrences x WHERE x.CareTaskTemplateId=t.Id AND x.IsDeleted=0);
    SELECT t.n,o.Id,o.CareTaskTemplateId INTO #Occurrences FROM #TaskTemplates t JOIN dbo.CareTaskOccurrences o ON o.CareTaskTemplateId=t.Id WHERE o.IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CareTaskEvidences;
    INSERT dbo.CareTaskEvidences (Id,CareTaskOccurrenceId,MediaType,StorageProvider,StorageKey,FileName,MimeType,FileSizeBytes,UploadedAt,UploadedByUserId,IsDeleted)
    SELECT TOP (@Need) NEWID(),o.Id,1,N'AzureBlob',CONCAT(N'seed20/not-uploaded/evidence-',o.n,N'.jpg'),CONCAT(N'evidence-',o.n,N'.jpg'),N'image/jpeg',1024,@Now,c.UserId,0
    FROM #Occurrences o JOIN dbo.CareTaskTemplates t ON t.Id=o.CareTaskTemplateId JOIN dbo.Contracts k ON k.Id=t.ContractId
    JOIN dbo.BookingRecords b ON b.Id=k.BookingRecordId JOIN dbo.CaregiverProfiles c ON c.Id=b.CaregiverProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareTaskEvidences x WHERE x.StorageProvider=N'AzureBlob' AND x.StorageKey=CONCAT(N'seed20/not-uploaded/evidence-',o.n,N'.jpg'))
    ORDER BY o.n;

    INSERT dbo.CareTaskStatusHistories (Id,CareTaskOccurrenceId,PreviousStatus,NewStatus,ActionType,Note,PerformedByUserId,CreatedAt)
    SELECT NEWID(),o.Id,NULL,0,N'Created',N'Lịch sử nhiệm vụ dữ liệu mẫu',@StaffUser,@Now
    FROM #Occurrences o WHERE NOT EXISTS (SELECT 1 FROM dbo.CareTaskStatusHistories h WHERE h.CareTaskOccurrenceId=o.Id AND h.ActionType=N'Created');

    INSERT dbo.Conversations (Id,Type,Title,LastMessageAt,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),1,CONCAT(N'Hội thoại chăm sóc mẫu ',n),@Now,@Now,@StaffUser,0 FROM #N n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Conversations v WHERE v.Title=CONCAT(N'Hội thoại chăm sóc mẫu ',n.n) AND v.IsDeleted=0);
    SELECT n.n,v.Id INTO #Conversations FROM #N n JOIN dbo.Conversations v ON v.Title=CONCAT(N'Hội thoại chăm sóc mẫu ',n.n) WHERE v.IsDeleted=0;

    INSERT dbo.ConversationParticipants (Id,ConversationId,UserId,JoinedAt,IsHidden,IsBlocked,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),v.Id,f.UserId,@Now,0,0,@Now,f.UserId,0
    FROM #Conversations v JOIN #F f ON f.n=v.n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.ConversationParticipants x WHERE x.ConversationId=v.Id AND x.UserId=f.UserId)
    UNION ALL
    SELECT NEWID(),v.Id,c.UserId,@Now,0,0,@Now,c.UserId,0
    FROM #Conversations v JOIN #C c ON c.n=v.n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.ConversationParticipants x WHERE x.ConversationId=v.Id AND x.UserId=c.UserId);

    INSERT dbo.Messages (Id,ConversationId,SenderUserId,Content,MessageType,IsDeleted,CreatedAt)
    SELECT NEWID(),v.Id,f.UserId,CONCAT(N'Chào bạn, mời trao đổi về chăm sóc người cao tuổi mẫu ',v.n),0,0,@Now
    FROM #Conversations v JOIN #F f ON f.n=v.n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Messages m WHERE m.ConversationId=v.Id AND m.SenderUserId=f.UserId AND m.IsDeleted=0);

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.FavoriteCaregivers;
    INSERT dbo.FavoriteCaregivers (Id,FamilyProfileId,CaregiverProfileId,Note,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),f.Id,c.Id,N'Caregiver dữ liệu mẫu',@Now,f.UserId,0
    FROM #F f CROSS JOIN #C c WHERE NOT EXISTS (SELECT 1 FROM dbo.FavoriteCaregivers x WHERE x.FamilyProfileId=f.Id AND x.CaregiverProfileId=c.Id)
    ORDER BY f.n,c.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.FavoriteCareRequests;
    INSERT dbo.FavoriteCareRequests (Id,CaregiverProfileId,CareRequestId,Note,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),c.Id,r.Id,N'Yêu cầu chăm sóc dữ liệu mẫu',@Now,c.UserId,0
    FROM #C c CROSS JOIN #R r WHERE NOT EXISTS (SELECT 1 FROM dbo.FavoriteCareRequests x WHERE x.CaregiverProfileId=c.Id AND x.CareRequestId=r.Id)
    ORDER BY c.n,r.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.VerificationRequests;
    INSERT dbo.VerificationRequests (Id,CaregiverProfileId,Status,CreatedAt,CreatedBy,IsDeleted,RequestType)
    SELECT TOP (@Need) NEWID(),c.Id,1,@Now,c.UserId,0,1 FROM #C c ORDER BY c.n;
    SELECT c.n,v.Id,v.CaregiverProfileId INTO #Verifications FROM #C c JOIN dbo.VerificationRequests v ON v.CaregiverProfileId=c.Id WHERE v.IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.VerificationDocuments;
    INSERT dbo.VerificationDocuments (Id,VerificationRequestId,DocumentType,DocumentUrl,FileName,FileSize,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),v.Id,1,CONCAT(N'https://example.invalid/seed20/verification-',v.n,N'.jpg'),CONCAT(N'verification-',v.n,N'.jpg'),1024,@Now,c.UserId,0
    FROM #Verifications v JOIN dbo.CaregiverProfiles c ON c.Id=v.CaregiverProfileId ORDER BY v.n;

    -- Each subscription needs its own transaction; reserve enough for both targets.
    SELECT @Need = 20-COUNT(*) FROM dbo.UserSubscriptions;
    IF @Need < 20-(SELECT COUNT(*) FROM dbo.Transactions) SET @Need = 20-(SELECT COUNT(*) FROM dbo.Transactions);
    IF @Need < 0 SET @Need = 0;
    INSERT dbo.Transactions (Id,UserId,Amount,PaymentGatewayTransactionId,Status,Description,Type,PaymentProvider,CreatedAt,CompletedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),f.UserId,199000,CONCAT(N'SEED20-TXN-',f.n),2,N'Giao dịch giả lập, không có thanh toán thật',1,1,@Now,@Now,f.UserId,0
    FROM #F f WHERE NOT EXISTS (SELECT 1 FROM dbo.Transactions t WHERE t.PaymentGatewayTransactionId=CONCAT(N'SEED20-TXN-',f.n)) ORDER BY f.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.UserSubscriptions;
    INSERT dbo.UserSubscriptions (Id,UserId,SubscriptionPlanId,StartDate,EndDate,Status,PaymentTransactionId,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),t.UserId,(SELECT TOP (1) Id FROM #Plans ORDER BY n),@Now,DATEADD(DAY,30,@Now),1,t.Id,@Now,t.UserId,0
    FROM dbo.Transactions t
    WHERE t.PaymentGatewayTransactionId LIKE N'SEED20-TXN-%'
      AND NOT EXISTS (SELECT 1 FROM dbo.UserSubscriptions s WHERE s.PaymentTransactionId=t.Id)
    ORDER BY t.PaymentGatewayTransactionId;

    -- A second, historical booking for each pair supports valid post-care reviews.
    INSERT dbo.BookingRecords (Id,CareApplicationId,FamilyProfileId,CaregiverProfileId,StartDate,EndDate,ContractDuration,Status,FamilyConfirmedAt,CaregiverConfirmedAt,ContractTemplateId,AgreedRate,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),a.Id,a.FamilyProfileId,a.CaregiverProfileId,DATEADD(DAY,-45-a.n,CONVERT(date,@Now)),DATEADD(DAY,-15-a.n,CONVERT(date,@Now)),30,1,DATEADD(DAY,-46-a.n,@Now),DATEADD(DAY,-46-a.n,@Now),(SELECT TOP (1) Id FROM #ContractTemplates ORDER BY n),180000,@Now,f.UserId,0
    FROM #A a JOIN #F f ON f.Id=a.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.BookingRecords b WHERE b.CareApplicationId=a.Id AND b.StartDate<CONVERT(date,b.CreatedAt) AND b.IsDeleted=0);
    SELECT a.n,b.Id,b.FamilyProfileId,b.CaregiverProfileId INTO #HistoricalBookings FROM #A a JOIN dbo.BookingRecords b ON b.CareApplicationId=a.Id
    WHERE b.IsDeleted=0 AND b.StartDate<CONVERT(date,b.CreatedAt);
    INSERT dbo.Contracts (Id,BookingRecordId,ContractTemplateId,ContractContent,SignedByFamily,SignedByCaregiver,Status,SignedAt,FamilySignedAt,CaregiverSignedAt,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),b.Id,(SELECT TOP (1) Id FROM #ContractTemplates ORDER BY n),CONCAT(N'Hợp đồng chăm sóc đã kết thúc mẫu ',b.n),1,1,1,DATEADD(DAY,-46-b.n,@Now),DATEADD(DAY,-46-b.n,@Now),DATEADD(DAY,-46-b.n,@Now),@Now,f.UserId,0
    FROM #HistoricalBookings b JOIN #F f ON f.Id=b.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Contracts k WHERE k.BookingRecordId=b.Id AND k.IsDeleted=0);
    DELETE review FROM dbo.Reviews review JOIN #B activeBooking ON activeBooking.Id=review.BookingRecordId
    WHERE review.Comment LIKE N'Đánh giá chăm sóc dữ liệu mẫu %';
    INSERT dbo.Reviews (Id,ReviewerUserId,RevieweeUserId,BookingRecordId,Rating,Comment,IsVisible,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),f.UserId,c.UserId,b.Id,4,CONCAT(N'Đánh giá chăm sóc dữ liệu mẫu ',b.n),1,@Now,f.UserId,0
    FROM #HistoricalBookings b JOIN #F f ON f.Id=b.FamilyProfileId JOIN #C c ON c.Id=b.CaregiverProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Reviews r WHERE r.ReviewerUserId=f.UserId AND r.BookingRecordId=b.Id)
    ORDER BY b.n;
    UPDATE c SET AverageRating=summary.AverageRating,TotalReviews=summary.TotalReviews,UpdatedAt=@Now,UpdatedBy=@StaffUser
    FROM dbo.CaregiverProfiles c JOIN #C sample ON sample.Id=c.Id
    CROSS APPLY (SELECT CAST(AVG(CONVERT(decimal(5,2),r.Rating)) AS decimal(3,2)) AS AverageRating,COUNT(*) AS TotalReviews
                 FROM dbo.Reviews r WHERE r.RevieweeUserId=c.UserId AND r.IsVisible=1 AND r.IsDeleted=0) summary;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Reports;
    INSERT dbo.Reports (Id,ReporterUserId,ReportedEntityId,ReportedEntityType,Reason,Evidence,Status,Severity,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),c.UserId,r.Id,N'CareRequest',CONCAT(N'Báo cáo thử nghiệm về bài đăng ',r.n),NULL,0,0,@Now,c.UserId,0
    FROM #R r JOIN #C c ON c.n=((r.n-1)%20)+1 ORDER BY r.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Blogs;
    INSERT dbo.Blogs (Id,Title,Slug,Summary,Content,AuthorUserId,CategoryId,Status,ViewCount,PublishedAt,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),CONCAT(N'Chăm sóc người cao tuổi: bài mẫu ',n),CONCAT('seed20-blog-',n),N'Bài viết dữ liệu mẫu cho trang blog',CONCAT(N'Nội dung bài viết dữ liệu mẫu số ',n,N' về chăm sóc người cao tuổi.'),@ModeratorUser,(SELECT TOP (1) Id FROM #Categories ORDER BY n),1,0,@Now,@Now,@ModeratorUser,0 FROM #N ORDER BY n;

    INSERT dbo.CustomerSupportRequests (Id,RequesterUserId,AssignedSupportUserId,RelatedEntityId,RelatedEntityType,Category,Subject,Description,Status,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),f.UserId,@StaffUser,NULL,NULL,N'General',CONCAT(N'Yêu cầu hỗ trợ mẫu ',f.n),CONCAT(N'Nội dung yêu cầu hỗ trợ thử nghiệm số ',f.n),0,@Now,f.UserId,0
    FROM #F f WHERE NOT EXISTS (SELECT 1 FROM dbo.CustomerSupportRequests s WHERE s.RequesterUserId=f.UserId AND s.Subject=CONCAT(N'Yêu cầu hỗ trợ mẫu ',f.n) AND s.IsDeleted=0);
    SELECT f.n,s.Id,s.RequesterUserId INTO #Support FROM #F f JOIN dbo.CustomerSupportRequests s ON s.RequesterUserId=f.UserId WHERE s.IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CustomerSupportRequestNotes;
    INSERT dbo.CustomerSupportRequestNotes (Id,CustomerSupportRequestId,AuthorUserId,Content,IsInternal,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),s.Id,@StaffUser,CONCAT(N'Ghi chú hỗ trợ dữ liệu mẫu ',s.n),1,@Now,@StaffUser,0 FROM #Support s ORDER BY s.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Notifications;
    INSERT dbo.Notifications (Id,UserId,Title,Content,Type,IsRead,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),f.UserId,N'Thông báo dữ liệu mẫu',CONCAT(N'Nội dung thông báo số ',f.n),0,1,@Now,@StaffUser,0 FROM #F f ORDER BY f.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.AuditLogs;
    INSERT dbo.AuditLogs (Id,UserId,Action,EntityType,EntityId,CreatedAt,IsDeleted)
    SELECT TOP (@Need) NEWID(),f.UserId,N'SeedSample',N'User',f.UserId,@Now,0 FROM #F f ORDER BY f.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.UserAccountStatusHistories;
    INSERT dbo.UserAccountStatusHistories (Id,UserId,PreviousStatus,NewStatus,Reason,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),u.Id,3,1,N'Lịch sử trạng thái dữ liệu mẫu',@Now,@StaffUser,0 FROM #U u ORDER BY u.n;

    -- Expired/used auth data cannot be used to sign in or confirm an account.
    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.OtpCodes;
    INSERT dbo.OtpCodes (Id,UserId,Email,Code,Purpose,ExpiresAt,IsUsed,AttemptCount,UsedAt,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),u.Id,NULL,CONCAT('9',RIGHT('00000'+CONVERT(varchar(5),u.n),5)),1,DATEADD(DAY,-1,@Now),1,1,DATEADD(DAY,-1,@Now),DATEADD(DAY,-2,@Now),u.Id,0 FROM #U u ORDER BY u.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.RefreshTokens;
    INSERT dbo.RefreshTokens (Id,UserId,Token,JwtId,ExpiresAt,IsRevoked,IsUsed,RevokedAt,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),u.Id,CONCAT(N'seed20-revoked-token-',u.n),CONCAT(N'seed20-jwt-',u.n),DATEADD(DAY,-1,@Now),1,1,DATEADD(DAY,-1,@Now),DATEADD(DAY,-2,@Now),u.Id,0 FROM #U u ORDER BY u.n;

    -- RolePermissions is a real authorization catalog: fill only from existing roles/permissions.
    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.RolePermissions;
    INSERT dbo.RolePermissions (Id,RoleId,PermissionId,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),r.Id,p.Id,@Now,@StaffUser,0
    FROM dbo.Roles r CROSS JOIN dbo.Permissions p
    WHERE r.IsDeleted=0 AND p.IsDeleted=0
      AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions rp WHERE rp.RoleId=r.Id AND rp.PermissionId=p.Id)
    ORDER BY r.Name,p.Code;

    -- Validate the business-table target before committing. Role/Permission catalogs
    -- and the migration backup are intentionally excluded from artificial padding.
    DECLARE @TableName sysname, @Actual int, @Sql nvarchar(max);
    DECLARE table_cursor CURSOR LOCAL FAST_FORWARD FOR
      SELECT t.name FROM sys.tables t WHERE t.schema_id=SCHEMA_ID(N'dbo')
        AND t.name NOT IN (N'sysdiagrams',N'RoleConsolidationUserRoleBackup',N'Roles',N'Permissions',N'UserPushDevices');
    OPEN table_cursor;
    FETCH NEXT FROM table_cursor INTO @TableName;
    WHILE @@FETCH_STATUS=0
    BEGIN
        SET @Sql=N'SELECT @Actual=COUNT(*) FROM dbo.'+QUOTENAME(@TableName);
        EXEC sys.sp_executesql @Sql,N'@Actual int OUTPUT',@Actual OUTPUT;
        IF @Actual<20
        BEGIN
            DECLARE @Error nvarchar(2048)=CONCAT(N'Only ',@Actual,N' rows in ',@TableName,N'; expected at least 20.');
            THROW 51002,@Error,1;
        END;
        FETCH NEXT FROM table_cursor INTO @TableName;
    END;
    CLOSE table_cursor;
    DEALLOCATE table_cursor;

    DROP TABLE #Support,#Verifications,#Conversations,#Occurrences,#TaskTemplates,#K,#B,#HistoricalBookings,#A,#R,#E,#Categories,#ContractTemplates,#Plans,#Skills,#U,#C,#F,#Ids,#N;

    COMMIT TRANSACTION;
    SELECT t.name AS TableName, SUM(p.rows) AS TotalRows
    FROM sys.tables t JOIN sys.partitions p ON p.object_id=t.object_id AND p.index_id IN (0,1)
    WHERE t.schema_id=SCHEMA_ID(N'dbo') GROUP BY t.name ORDER BY t.name;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
