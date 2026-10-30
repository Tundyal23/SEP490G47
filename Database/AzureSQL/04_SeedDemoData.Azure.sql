/*
    CareNest realistic demo-data seed for Azure SQL.

    Prerequisite: run 03_UpgradeExistingAzureSchema_20261023.sql successfully first.
    This script is for development/demo environments only. It creates predictable
    test accounts, all using the password Password123!. Do not run in production.

    In SSMS: connect to CareNestDB, select Query > SQLCMD Mode, then press F5.
*/

:setvar CareNestRoot "C:\SEP490\CareNest"

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF DB_NAME() <> N'CareNestDB'
    THROW 52000, 'Connect this script to the Azure database named CareNestDB before running it.', 1;
GO

IF OBJECT_ID(N'dbo.CustomerSupportRequests', N'U') IS NULL
   OR OBJECT_ID(N'dbo.CareTaskTemplates', N'U') IS NULL
   OR COL_LENGTH(N'dbo.Transactions', N'RowVersion') IS NULL
    THROW 52001, 'Run 03_UpgradeExistingAzureSchema_20261023.sql before loading demo data.', 1;
GO

/*
   This seed uses fixed emails, phone numbers, and business identifiers. Refuse to
   overwrite an environment that still contains accounts, including soft-deleted ones.
*/
IF EXISTS (SELECT 1 FROM dbo.Users)
    THROW 52004, 'The Users table is not empty. Run the reset script first, then run 03 and retry this demo seed.', 1;
GO

/*
   Existing reviewed seed: manager, admin, finance, moderator, two families,
   three caregivers, elder-care profiles, care requests, contracts, payments,
   subscriptions, conversations, verification, reviews, blog, FAQ and skills.
*/
:r $(CareNestRoot)\Database\AzureSQL\02_CareNestDB.Seed.Azure.sql
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @Now datetime2(7) = SYSUTCDATETIME();
    DECLARE @PasswordHash nvarchar(500) = N'$2a$11$Pw5TgFQc8OYpTuoVaxGaYeZcYrlXm52on5oRzg/jy4sTI6lD/jAOK';
    DECLARE @CustomerSupportRoleId uniqueidentifier;
    DECLARE @CustomerSupportUserId uniqueidentifier;
    DECLARE @FamilyUserId uniqueidentifier;
    DECLARE @CaregiverUserId uniqueidentifier;
    DECLARE @ContractId uniqueidentifier;
    DECLARE @ElderProfileId uniqueidentifier;
    DECLARE @BasicPlanId uniqueidentifier;
    DECLARE @FamilyTwoUserId uniqueidentifier;

    /* Ensure the final application role has both a role and a test account. */
    IF EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'CustomerSupport')
        UPDATE dbo.Roles
        SET IsDeleted = 0,
            Description = N'Nhan vien ho tro nguoi dung CareNest.',
            UpdatedAt = @Now
        WHERE Name = N'CustomerSupport';
    ELSE
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, IsDeleted)
        VALUES (NEWID(), N'CustomerSupport', N'Nhan vien ho tro nguoi dung CareNest.', @Now, 0);

    SELECT @CustomerSupportRoleId = Id
    FROM dbo.Roles
    WHERE Name = N'CustomerSupport' AND IsDeleted = 0;

    IF EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'support@carenest.local')
        UPDATE dbo.Users
        SET PasswordHash = @PasswordHash,
            FirstName = N'Lan',
            LastName = N'Ho Tro',
            PhoneNumber = N'0900000007',
            Status = 1,
            EmailConfirmed = 1,
            PhoneConfirmed = 1,
            FailedLoginCount = 0,
            LockedUntilUtc = NULL,
            IsDeleted = 0,
            UpdatedAt = @Now
        WHERE Email = N'support@carenest.local';
    ELSE
        INSERT INTO dbo.Users
        (
            Id, Email, PasswordHash, FirstName, LastName, PhoneNumber,
            DateOfBirth, Gender, Address, City, District, Ward,
            Latitude, Longitude, Status, EmailConfirmed, PhoneConfirmed,
            AuthProvider, CreatedAt, IsDeleted, FailedLoginCount
        )
        VALUES
        (
            '20000000-0000-0000-0000-000000000007',
            N'support@carenest.local', @PasswordHash, N'Lan', N'Ho Tro', N'0900000007',
            '1994-08-20', 2, N'Quan 3, TP HCM', N'TP HCM', N'Quan 3', N'Vo Thi Sau',
            10.786100, 106.686700, 1, 1, 1, 0, @Now, 0, 0
        );

    SELECT @CustomerSupportUserId = Id
    FROM dbo.Users
    WHERE Email = N'support@carenest.local' AND IsDeleted = 0;

    UPDATE dbo.UserRoles
    SET IsDeleted = 0,
        UpdatedAt = @Now
    WHERE UserId = @CustomerSupportUserId
      AND RoleId = @CustomerSupportRoleId
      AND IsDeleted = 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.UserRoles
        WHERE UserId = @CustomerSupportUserId
          AND RoleId = @CustomerSupportRoleId
          AND IsDeleted = 0
    )
        INSERT INTO dbo.UserRoles (Id, UserId, RoleId, CreatedAt, CreatedBy, IsDeleted)
        VALUES (NEWID(), @CustomerSupportUserId, @CustomerSupportRoleId, @Now, @CustomerSupportUserId, 0);

    SELECT @FamilyUserId = Id
    FROM dbo.Users
    WHERE Email = N'family.hoang@carenest.local' AND IsDeleted = 0;

    SELECT @FamilyTwoUserId = Id
    FROM dbo.Users
    WHERE Email = N'family.linh@carenest.local' AND IsDeleted = 0;

    SELECT @CaregiverUserId = Id
    FROM dbo.Users
    WHERE Email = N'caregiver.mai@carenest.local' AND IsDeleted = 0;

    SELECT @ContractId = Id
    FROM dbo.Contracts
    WHERE Id = '82000000-0000-0000-0000-000000000001' AND IsDeleted = 0;

    SELECT @ElderProfileId = Id
    FROM dbo.ElderProfiles
    WHERE Id = '50000000-0000-0000-0000-000000000101' AND IsDeleted = 0;

    SELECT @BasicPlanId = Id
    FROM dbo.SubscriptionPlans
    WHERE Name = N'Basic' AND IsDeleted = 0;

    IF @FamilyUserId IS NULL OR @FamilyTwoUserId IS NULL OR @CaregiverUserId IS NULL
       OR @ContractId IS NULL OR @ElderProfileId IS NULL OR @BasicPlanId IS NULL
        THROW 52002, 'The base seed did not create all expected demo records.', 1;

    /* Customer Support queue: one in progress case and one resolved case. */
    IF NOT EXISTS (SELECT 1 FROM dbo.CustomerSupportRequests WHERE Id = '91000000-0000-0000-0000-000000000001')
        INSERT INTO dbo.CustomerSupportRequests
        (
            Id, RequesterUserId, AssignedSupportUserId, RelatedEntityId, RelatedEntityType,
            Category, Subject, Description, Status, Resolution, ResolvedAt, ClosedAt,
            CreatedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            '91000000-0000-0000-0000-000000000001', @FamilyUserId, @CustomerSupportUserId,
            @ContractId, N'Contract', N'Payment', N'Can ho tro kiem tra thanh toan goi Premium',
            N'Gia dinh da thanh toan va can xac nhan goi dich vu da duoc kich hoat.',
            1, NULL, NULL, NULL, DATEADD(hour, -3, @Now), @FamilyUserId, 0
        );

    IF NOT EXISTS (SELECT 1 FROM dbo.CustomerSupportRequests WHERE Id = '91000000-0000-0000-0000-000000000002')
        INSERT INTO dbo.CustomerSupportRequests
        (
            Id, RequesterUserId, AssignedSupportUserId, RelatedEntityId, RelatedEntityType,
            Category, Subject, Description, Status, Resolution, ResolvedAt, ClosedAt,
            CreatedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            '91000000-0000-0000-0000-000000000002', @FamilyTwoUserId, @CustomerSupportUserId,
            NULL, NULL, N'Account', N'Cap nhat so dien thoai trong ho so',
            N'Nguoi dung can ho tro cap nhat thong tin lien lac sau khi dang ky.',
            2, N'Da huong dan nguoi dung cap nhat trong trang ho so ca nhan.',
            DATEADD(day, -1, @Now), NULL, DATEADD(day, -2, @Now), @FamilyTwoUserId, 0
        );

    IF NOT EXISTS (SELECT 1 FROM dbo.CustomerSupportRequestNotes WHERE CustomerSupportRequestId = '91000000-0000-0000-0000-000000000001')
        INSERT INTO dbo.CustomerSupportRequestNotes
        (
            Id, CustomerSupportRequestId, AuthorUserId, Content, IsInternal,
            CreatedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            NEWID(), '91000000-0000-0000-0000-000000000001', @CustomerSupportUserId,
            N'Da doi chieu giao dich demo va chuyen yeu cau sang trang thai dang xu ly.',
            1, DATEADD(hour, -2, @Now), @CustomerSupportUserId, 0
        );

    /* A realistic medication and wellbeing care-task schedule for an active contract. */
    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskTemplates WHERE Id = '92000000-0000-0000-0000-000000000001')
        INSERT INTO dbo.CareTaskTemplates
        (
            Id, ContractId, ElderProfileId, Title, Description, RepeatPattern,
            StartDate, EndDate, ScheduledStartTime, ScheduledEndTime, DaysOfWeekMask,
            TimeZoneId, ReminderOffsetMinutes, IsActive, CreatedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            '92000000-0000-0000-0000-000000000001', @ContractId, @ElderProfileId,
            N'Nhac uong thuoc buoi sang', N'Ho tro nhac dung thuoc huyet ap sau bua sang.', 1,
            DATEADD(day, -7, CAST(@Now AS date)), DATEADD(month, 3, CAST(@Now AS date)),
            '08:00', '08:15', NULL, N'SE Asia Standard Time', 30, 1, @Now, @FamilyUserId, 0
        );

    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskTemplates WHERE Id = '92000000-0000-0000-0000-000000000002')
        INSERT INTO dbo.CareTaskTemplates
        (
            Id, ContractId, ElderProfileId, Title, Description, RepeatPattern,
            StartDate, EndDate, ScheduledStartTime, ScheduledEndTime, DaysOfWeekMask,
            TimeZoneId, ReminderOffsetMinutes, IsActive, CreatedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            '92000000-0000-0000-0000-000000000002', @ContractId, @ElderProfileId,
            N'Di bo nhe va theo doi suc khoe', N'Di bo nhe trong khuon vien va ghi nhan tinh trang suc khoe.', 2,
            DATEADD(day, -7, CAST(@Now AS date)), DATEADD(month, 3, CAST(@Now AS date)),
            '16:30', '17:00', 42, N'SE Asia Standard Time', 45, 1, @Now, @FamilyUserId, 0
        );

    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskOccurrences WHERE Id = '93000000-0000-0000-0000-000000000001')
        INSERT INTO dbo.CareTaskOccurrences
        (
            Id, CareTaskTemplateId, ScheduledStartAtUtc, ScheduledEndAtUtc, Status,
            CompletedAt, CompletedByUserId, CompletionNote, CreatedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            '93000000-0000-0000-0000-000000000001', '92000000-0000-0000-0000-000000000001',
            DATEADD(day, -1, DATEADD(hour, 1, CAST(CAST(@Now AS date) AS datetime2))),
            DATEADD(day, -1, DATEADD(hour, 1, DATEADD(minute, 15, CAST(CAST(@Now AS date) AS datetime2)))),
            1, DATEADD(day, -1, DATEADD(hour, 1, DATEADD(minute, 12, CAST(CAST(@Now AS date) AS datetime2)))),
            @CaregiverUserId, N'Da nhac uong thuoc va ghi nhan tinh trang on dinh.', @Now, @CaregiverUserId, 0
        );

    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskOccurrences WHERE Id = '93000000-0000-0000-0000-000000000002')
        INSERT INTO dbo.CareTaskOccurrences
        (
            Id, CareTaskTemplateId, ScheduledStartAtUtc, ScheduledEndAtUtc, Status,
            CreatedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            '93000000-0000-0000-0000-000000000002', '92000000-0000-0000-0000-000000000001',
            DATEADD(day, 1, DATEADD(hour, 1, CAST(CAST(@Now AS date) AS datetime2))),
            DATEADD(day, 1, DATEADD(hour, 1, DATEADD(minute, 15, CAST(CAST(@Now AS date) AS datetime2)))),
            0, @Now, @CaregiverUserId, 0
        );

    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskOccurrences WHERE Id = '93000000-0000-0000-0000-000000000003')
        INSERT INTO dbo.CareTaskOccurrences
        (
            Id, CareTaskTemplateId, ScheduledStartAtUtc, ScheduledEndAtUtc, Status,
            CreatedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            '93000000-0000-0000-0000-000000000003', '92000000-0000-0000-0000-000000000002',
            DATEADD(day, 2, DATEADD(hour, 9, CAST(CAST(@Now AS date) AS datetime2))),
            DATEADD(day, 2, DATEADD(hour, 9, DATEADD(minute, 30, CAST(CAST(@Now AS date) AS datetime2)))),
            0, @Now, @CaregiverUserId, 0
        );

    IF NOT EXISTS (SELECT 1 FROM dbo.CareTaskStatusHistories WHERE CareTaskOccurrenceId = '93000000-0000-0000-0000-000000000001')
        INSERT INTO dbo.CareTaskStatusHistories
        (
            Id, CareTaskOccurrenceId, PreviousStatus, NewStatus, ActionType,
            Note, PerformedByUserId, CreatedAt
        )
        VALUES
        (
            NEWID(), '93000000-0000-0000-0000-000000000001', 0, 1, N'Completed',
            N'Nguoi cham soc da hoan thanh nhiem vu theo lich.', @CaregiverUserId,
            DATEADD(day, -1, @Now)
        );

    /* A second completed transaction and Basic subscription make finance views testable. */
    IF NOT EXISTS (SELECT 1 FROM dbo.Transactions WHERE Id = '86000000-0000-0000-0000-000000000002')
        INSERT INTO dbo.Transactions
        (
            Id, UserId, Amount, PaymentGatewayTransactionId, Status, PaymentProvider,
            Description, Type, CreatedAt, CompletedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            '86000000-0000-0000-0000-000000000002', @FamilyTwoUserId, 99000,
            N'SEED-TXN-0002', 2, 1, N'Thanh toan goi Basic demo', 1,
            DATEADD(day, -2, @Now), DATEADD(day, -2, @Now), @FamilyTwoUserId, 0
        );

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.UserSubscriptions
        WHERE PaymentTransactionId = '86000000-0000-0000-0000-000000000002'
          AND IsDeleted = 0
    )
        INSERT INTO dbo.UserSubscriptions
        (
            Id, UserId, SubscriptionPlanId, StartDate, EndDate, Status,
            PaymentTransactionId, CreatedAt, CreatedBy, IsDeleted
        )
        VALUES
        (
            NEWID(), @FamilyTwoUserId, @BasicPlanId,
            DATEADD(day, -2, @Now), DATEADD(day, 28, @Now), 1,
            '86000000-0000-0000-0000-000000000002', DATEADD(day, -2, @Now),
            @FamilyTwoUserId, 0
        );

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO

/* Post-run validation and a compact list of every demo login. */
IF EXISTS
(
    SELECT expected.Name
    FROM (VALUES
        (N'Manager'), (N'Admin'), (N'FinanceStaff'), (N'Moderator'),
        (N'CustomerSupport'), (N'Family'), (N'Caregiver')
    ) AS expected(Name)
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Roles AS role
        JOIN dbo.UserRoles AS userRole ON userRole.RoleId = role.Id AND userRole.IsDeleted = 0
        JOIN dbo.Users AS [user] ON [user].Id = userRole.UserId AND [user].IsDeleted = 0
        WHERE role.Name = expected.Name AND role.IsDeleted = 0
    )
)
    THROW 52003, 'At least one CareNest role does not have an active demo account.', 1;

SELECT
    role.Name AS [Role],
    [user].Email,
    CONCAT([user].FirstName, N' ', [user].LastName) AS DisplayName
FROM dbo.Users AS [user]
JOIN dbo.UserRoles AS userRole ON userRole.UserId = [user].Id AND userRole.IsDeleted = 0
JOIN dbo.Roles AS role ON role.Id = userRole.RoleId AND role.IsDeleted = 0
WHERE [user].Email LIKE N'%@carenest.local'
ORDER BY role.Name, [user].Email;

SELECT
    (SELECT COUNT(*) FROM dbo.Users WHERE IsDeleted = 0) AS ActiveUsers,
    (SELECT COUNT(*) FROM dbo.CaregiverProfiles WHERE IsDeleted = 0) AS CaregiverProfiles,
    (SELECT COUNT(*) FROM dbo.FamilyProfiles WHERE IsDeleted = 0) AS FamilyProfiles,
    (SELECT COUNT(*) FROM dbo.CareRequests WHERE IsDeleted = 0) AS CareRequests,
    (SELECT COUNT(*) FROM dbo.Contracts WHERE IsDeleted = 0) AS Contracts,
    (SELECT COUNT(*) FROM dbo.Transactions WHERE IsDeleted = 0) AS Transactions,
    (SELECT COUNT(*) FROM dbo.UserSubscriptions WHERE IsDeleted = 0) AS UserSubscriptions,
    (SELECT COUNT(*) FROM dbo.Messages WHERE IsDeleted = 0) AS Messages,
    N'CareNest demo data loaded successfully.' AS Result;
GO
