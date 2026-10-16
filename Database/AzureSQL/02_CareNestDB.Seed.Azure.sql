/* Run this script while connected to the CareNestDB Azure SQL Database. */

SET XACT_ABORT ON;
GO

BEGIN TRY
    BEGIN TRANSACTION;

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
        VALUES (@FamilyRoleId, N'Family', N'Phu huynh tim nguoi cham tre', @Now, NULL, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE Name = N'Caregiver' AND IsDeleted = 0)
        INSERT INTO dbo.Roles (Id, Name, Description, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@CaregiverRoleId, N'Caregiver', N'Bao mau/nguoi giu tre', @Now, NULL, NULL, NULL, 0);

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
        @CaregiverUser3Id uniqueidentifier = '20000000-0000-0000-0000-000000000203';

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

    SELECT @ManagerUserId = Id FROM dbo.Users WHERE Email = N'manager@carenest.local' AND IsDeleted = 0;
    SELECT @AdminUserId = Id FROM dbo.Users WHERE Email = N'admin@carenest.local' AND IsDeleted = 0;
    SELECT @FinanceStaffUserId = Id FROM dbo.Users WHERE Email = N'finance@carenest.local' AND IsDeleted = 0;
    SELECT @ModeratorUserId = Id FROM dbo.Users WHERE Email = N'moderator@carenest.local' AND IsDeleted = 0;
    SELECT @FamilyUser1Id = Id FROM dbo.Users WHERE Email = N'family.hoang@carenest.local' AND IsDeleted = 0;
    SELECT @FamilyUser2Id = Id FROM dbo.Users WHERE Email = N'family.linh@carenest.local' AND IsDeleted = 0;
    SELECT @CaregiverUser1Id = Id FROM dbo.Users WHERE Email = N'caregiver.mai@carenest.local' AND IsDeleted = 0;
    SELECT @CaregiverUser2Id = Id FROM dbo.Users WHERE Email = N'caregiver.thao@carenest.local' AND IsDeleted = 0;
    SELECT @CaregiverUser3Id = Id FROM dbo.Users WHERE Email = N'caregiver.hanh@carenest.local' AND IsDeleted = 0;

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
        (@CaregiverUser3Id, @CaregiverRoleId)
    ) AS v(UserId, RoleId)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.UserRoles ur WHERE ur.UserId = v.UserId AND ur.RoleId = v.RoleId AND ur.IsDeleted = 0);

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
        @Job2Id uniqueidentifier = '60000000-0000-0000-0000-000000000102';

    IF NOT EXISTS (SELECT 1 FROM dbo.CareRequests WHERE Id = @Job1Id)
        INSERT INTO dbo.CareRequests (Id, FamilyProfileId, Title, Description, CareType, RateMin, RateMax, RateType, RateNegotiable, NumberOfElders, Location, City, District, Latitude, Longitude, Status, ModerationStatus, ModerationNote, ModeratedBy, ModeratedAt, ExpiresAt, PublishedAt, ClosedAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, MinCaregiverAge, MaxCaregiverAge, ElderProfileId, Embedding, EmbeddingUpdatedAt)
        VALUES (@Job1Id, @FamilyProfile1Id, N'Tim nguoi cham soc nguoi cao tuoi ban ngay', N'Can nguoi ho tro tu thu 2 den thu 6, uu tien co kinh nghiem cham soc tai nha, biet nhac thuoc va ho tro di lai.', 1, 9000000, 12000000, 2, 1, 1, N'Vinhomes Central Park, Binh Thanh', N'TP HCM', N'Binh Thanh', 10.794600, 106.721900, 1, 2, N'Da duyet seed data', @ModeratorUserId, DATEADD(day, -2, @Now), DATEADD(day, 30, @Now), DATEADD(day, -2, @Now), NULL, DATEADD(day, -3, @Now), @FamilyUser1Id, NULL, NULL, 0, 24, 50, @Child1Id, NULL, NULL);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareRequests WHERE Id = @Job2Id)
        INSERT INTO dbo.CareRequests (Id, FamilyProfileId, Title, Description, CareType, RateMin, RateMax, RateType, RateNegotiable, NumberOfElders, Location, City, District, Latitude, Longitude, Status, ModerationStatus, ModerationNote, ModeratedBy, ModeratedAt, ExpiresAt, PublishedAt, ClosedAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted, MinCaregiverAge, MaxCaregiverAge, ElderProfileId, Embedding, EmbeddingUpdatedAt)
        VALUES (@Job2Id, @FamilyProfile2Id, N'Tim nguoi ho tro ong noi buoi chieu tai Quan 7', N'Can nguoi ho tro ong noi tu 14h den 19h, uu tien biet giao tiep nhe nhang va theo doi sinh hoat ca nhan.', 2, 70000, 100000, 1, 1, 1, N'Phu My Hung, Quan 7', N'TP HCM', N'Quan 7', 10.729000, 106.721000, 1, 2, N'Da duyet seed data', @ModeratorUserId, DATEADD(day, -1, @Now), DATEADD(day, 25, @Now), DATEADD(day, -1, @Now), NULL, DATEADD(day, -2, @Now), @FamilyUser2Id, NULL, NULL, 0, 22, 55, @Child2Id, NULL, NULL);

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
        VALUES (@Application1Id, @Job1Id, @CaregiverProfile1Id, 2, NULL, DATEADD(day, -1, @Now), NULL, DATEADD(day, -2, @Now), @CaregiverUser1Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareApplications WHERE CareRequestId = @Job1Id AND CaregiverProfileId = @CaregiverProfile3Id AND IsDeleted = 0)
        INSERT INTO dbo.CareApplications (Id, CareRequestId, CaregiverProfileId, Status, RejectionReason, ReviewedAt, WithdrawnAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Application2Id, @Job1Id, @CaregiverProfile3Id, 1, NULL, NULL, NULL, DATEADD(day, -1, @Now), @CaregiverUser3Id, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.CareApplications WHERE CareRequestId = @Job2Id AND CaregiverProfileId = @CaregiverProfile2Id AND IsDeleted = 0)
        INSERT INTO dbo.CareApplications (Id, CareRequestId, CaregiverProfileId, Status, RejectionReason, ReviewedAt, WithdrawnAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Application3Id, @Job2Id, @CaregiverProfile2Id, 1, NULL, NULL, NULL, DATEADD(hour, -10, @Now), @CaregiverUser2Id, NULL, NULL, 0);

    SELECT @Application1Id = Id FROM dbo.CareApplications WHERE CareRequestId = @Job1Id AND CaregiverProfileId = @CaregiverProfile1Id AND IsDeleted = 0;

    DECLARE @TemplateId uniqueidentifier = '80000000-0000-0000-0000-000000000001';
    IF NOT EXISTS (SELECT 1 FROM dbo.ContractTemplates WHERE Id = @TemplateId)
        INSERT INTO dbo.ContractTemplates (Id, Name, Content, Version, IsActive, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@TemplateId, N'Mau hop dong cham soc nguoi cao tuoi co ban', N'Hop dong giua gia dinh {{FamilyName}} va nguoi cham soc {{CaregiverName}}, thoi gian {{StartDate}} den {{EndDate}}, muc luong {{Rate}}.', N'1.0', 1, @Now, @ModeratorUserId, NULL, NULL, 0);

    DECLARE @Booking1Id uniqueidentifier = '81000000-0000-0000-0000-000000000001';
    IF NOT EXISTS (SELECT 1 FROM dbo.BookingRecords WHERE CareApplicationId = @Application1Id AND IsDeleted = 0)
        INSERT INTO dbo.BookingRecords (Id, CareApplicationId, FamilyProfileId, CaregiverProfileId, StartDate, EndDate, ContractDuration, Status, FamilyConfirmedAt, CaregiverConfirmedAt, ContractTemplateId, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (@Booking1Id, @Application1Id, @FamilyProfile1Id, @CaregiverProfile1Id, DATEADD(day, 3, CAST(@Now AS date)), DATEADD(month, 3, CAST(@Now AS date)), 90, 1, DATEADD(hour, -20, @Now), DATEADD(hour, -18, @Now), @TemplateId, DATEADD(day, -1, @Now), @FamilyUser1Id, NULL, NULL, 0);

    SELECT @Booking1Id = Id FROM dbo.BookingRecords WHERE CareApplicationId = @Application1Id AND IsDeleted = 0;

    IF NOT EXISTS (SELECT 1 FROM dbo.Contracts WHERE BookingRecordId = @Booking1Id AND IsDeleted = 0)
        INSERT INTO dbo.Contracts (Id, BookingRecordId, ContractTemplateId, ContractContent, SignedByFamily, SignedByCaregiver, SignedAt, PdfUrl, Status, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES ('82000000-0000-0000-0000-000000000001', @Booking1Id, @TemplateId, N'Hop dong cham soc nguoi cao tuoi cho gia dinh Hoang Nguyen va nguoi cham soc Mai Pham.', 1, 1, DATEADD(hour, -12, @Now), NULL, 1, DATEADD(day, -1, @Now), @FamilyUser1Id, NULL, NULL, 0);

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

    IF NOT EXISTS (SELECT 1 FROM dbo.BlogCategories WHERE Slug = N'kinh-nghiem-cham-tre' AND IsDeleted = 0)
        INSERT INTO dbo.BlogCategories (Id, Name, Slug, SortOrder, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES ('87000000-0000-0000-0000-000000000001', N'Kinh nghiem cham soc nguoi cao tuoi', N'kinh-nghiem-cham-soc-nguoi-cao-tuoi', 1, @Now, @ModeratorUserId, NULL, NULL, 0);

    DECLARE @BlogCategoryId uniqueidentifier;
    SELECT @BlogCategoryId = Id FROM dbo.BlogCategories WHERE Slug = N'kinh-nghiem-cham-tre' AND IsDeleted = 0;

    IF NOT EXISTS (SELECT 1 FROM dbo.Blogs WHERE Slug = N'cach-chon-bao-mau-phu-hop' AND IsDeleted = 0)
        INSERT INTO dbo.Blogs (Id, Title, Slug, Summary, Content, ThumbnailUrl, AuthorUserId, CategoryId, Status, ViewCount, PublishedAt, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES ('87000000-0000-0000-0000-000000000101', N'Cach chon nguoi cham soc phu hop cho gia dinh', N'cach-chon-nguoi-cham-soc-phu-hop', N'Mot so tieu chi co ban khi phong van va thu viec nguoi cham soc.', N'Noi dung mau: gia dinh nen xem kinh nghiem, chung chi, thai do giao tiep va muc do phu hop voi nguoi cao tuoi.', NULL, @ModeratorUserId, @BlogCategoryId, 1, 120, DATEADD(day, -1, @Now), @Now, @ModeratorUserId, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.FAQs WHERE Question = N'Lam sao de lien he nguoi cham soc?' AND IsDeleted = 0)
        INSERT INTO dbo.FAQs (Id, Question, Answer, Category, SortOrder, IsActive, ViewCount, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), N'Lam sao de lien he nguoi cham soc?', N'Gia dinh can dang nhap, hoan thien ho so va gui yeu cau lien he den nguoi cham soc mong muon.', N'Family', 1, 1, 0, @Now, @ModeratorUserId, NULL, NULL, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.SystemSettings WHERE [Key] = N'SeedDataVersion' AND IsDeleted = 0)
        INSERT INTO dbo.SystemSettings (Id, [Key], [Value], Description, DataType, CreatedAt, CreatedBy, UpdatedAt, UpdatedBy, IsDeleted)
        VALUES (NEWID(), N'SeedDataVersion', N'2026-05-28', N'Danh dau bo du lieu mau cho CareNest.', N'String', @Now, @ManagerUserId, NULL, NULL, 0);

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO


