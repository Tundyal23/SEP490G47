/*
  CareNest local SQL Server sample data. Run in SSMS/sqlcmd against the local
  CareNestDB after all scripts in Database/Migrations and Backend/DatabaseScripts.
  The script fills business tables to at least 20 rows. Existing rows are kept.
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
    DECLARE @Need int, @FamilyNeed int, @CaregiverNeed int;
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

    SELECT @FamilyNeed = CASE WHEN COUNT(*) < 20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.FamilyProfiles;
    SELECT @CaregiverNeed = CASE WHEN COUNT(*) < 20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CaregiverProfiles;

    INSERT dbo.Users (Id,Email,PasswordHash,FirstName,LastName,PhoneNumber,DateOfBirth,Gender,Address,City,District,Latitude,Longitude,Status,EmailConfirmed,PhoneConfirmed,AuthProvider,CreatedAt,CreatedBy,IsDeleted,FailedLoginCount)
    SELECT i.FamilyUserId,CONCAT(N'seed20.family.',i.n,N'@carenest.local'),@Hash,N'Gia đình',CONCAT(N'Mẫu ',i.n),CONCAT(N'0988',RIGHT('000000'+CONVERT(varchar(6),i.n),6)),DATEADD(YEAR,-35,CONVERT(date,@Now)),i.n%2,N'Địa chỉ dữ liệu mẫu',N'Thành phố Hồ Chí Minh',N'Phường Sài Gòn',10.7769+CONVERT(decimal(8,5),i.n)/1000,106.7009+CONVERT(decimal(8,5),i.n)/1000,1,1,0,0,@Now,@StaffUser,0,0
    FROM #Ids i WHERE i.n<=@FamilyNeed AND NOT EXISTS (SELECT 1 FROM dbo.Users u WHERE u.Id=i.FamilyUserId);
    INSERT dbo.Users (Id,Email,PasswordHash,FirstName,LastName,PhoneNumber,DateOfBirth,Gender,Address,City,District,Latitude,Longitude,Status,EmailConfirmed,PhoneConfirmed,AuthProvider,CreatedAt,CreatedBy,IsDeleted,FailedLoginCount)
    SELECT i.CaregiverUserId,CONCAT(N'seed20.caregiver.',i.n,N'@carenest.local'),@Hash,N'Chăm sóc',CONCAT(N'Mẫu ',i.n),CONCAT(N'0989',RIGHT('000000'+CONVERT(varchar(6),i.n),6)),DATEADD(YEAR,-30,CONVERT(date,@Now)),i.n%2,N'Địa chỉ dữ liệu mẫu',N'Thành phố Hồ Chí Minh',N'Phường Sài Gòn',10.7869+CONVERT(decimal(8,5),i.n)/1000,106.7109+CONVERT(decimal(8,5),i.n)/1000,1,1,0,0,@Now,@StaffUser,0,0
    FROM #Ids i WHERE i.n<=@CaregiverNeed AND NOT EXISTS (SELECT 1 FROM dbo.Users u WHERE u.Id=i.CaregiverUserId);

    INSERT dbo.UserRoles (Id,UserId,RoleId,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),i.FamilyUserId,@FamilyRole,@Now,@StaffUser,0 FROM #Ids i
    WHERE i.n<=@FamilyNeed AND NOT EXISTS (SELECT 1 FROM dbo.UserRoles ur WHERE ur.UserId=i.FamilyUserId AND ur.RoleId=@FamilyRole);
    INSERT dbo.UserRoles (Id,UserId,RoleId,CreatedAt,CreatedBy,IsDeleted)
    SELECT NEWID(),i.CaregiverUserId,@CaregiverRole,@Now,@StaffUser,0 FROM #Ids i
    WHERE i.n<=@CaregiverNeed AND NOT EXISTS (SELECT 1 FROM dbo.UserRoles ur WHERE ur.UserId=i.CaregiverUserId AND ur.RoleId=@CaregiverRole);

    INSERT dbo.FamilyProfiles (Id,UserId,FamilyDescription,NumberOfElders,CreatedAt,CreatedBy,IsDeleted)
    SELECT i.FamilyProfileId,i.FamilyUserId,CONCAT(N'Gia đình dữ liệu mẫu số ',i.n),1,@Now,i.FamilyUserId,0
    FROM #Ids i WHERE i.n<=@FamilyNeed AND NOT EXISTS (SELECT 1 FROM dbo.FamilyProfiles f WHERE f.UserId=i.FamilyUserId);
    INSERT dbo.CaregiverProfiles (Id,UserId,Bio,YearsOfExperience,EducationLevel,ExpectedRateMin,ExpectedRateMax,RateType,MaxTravelDistance,VerificationStatus,TotalReviews,ProfileCompleteness,CreatedAt,CreatedBy,IsDeleted)
    SELECT i.CaregiverProfileId,i.CaregiverUserId,CONCAT(N'Người chăm sóc dữ liệu mẫu số ',i.n),1+i.n%8,2,100000,250000,1,15,2,0,80,@Now,i.CaregiverUserId,0
    FROM #Ids i WHERE i.n<=@CaregiverNeed AND NOT EXISTS (SELECT 1 FROM dbo.CaregiverProfiles c WHERE c.UserId=i.CaregiverUserId);

    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,UserId INTO #F FROM dbo.FamilyProfiles WHERE IsDeleted=0;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,UserId INTO #C FROM dbo.CaregiverProfiles WHERE IsDeleted=0;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id INTO #U FROM dbo.Users WHERE IsDeleted=0;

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

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.ElderProfiles;
    INSERT dbo.ElderProfiles (Id,FamilyProfileId,SpecialNeeds,Notes,CreatedAt,CreatedBy,IsDeleted,Characteristic,ElderCareLevel)
    SELECT TOP (@Need) NEWID(),f.Id,N'Cần hỗ trợ sinh hoạt hằng ngày',N'Hồ sơ người cao tuổi dữ liệu mẫu',@Now,f.UserId,0,CONCAT(N'Người cao tuổi mẫu ',f.n),CONVERT(tinyint,f.n%3)
    FROM #F f WHERE NOT EXISTS (SELECT 1 FROM dbo.ElderProfiles e WHERE e.FamilyProfileId=f.Id AND e.IsDeleted=0) ORDER BY f.n;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,FamilyProfileId INTO #E FROM dbo.ElderProfiles WHERE IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CareRequests;
    INSERT dbo.CareRequests (Id,FamilyProfileId,ElderProfileId,Title,Description,CareType,RateMin,RateMax,RateType,RateNegotiable,NumberOfElders,Location,City,District,Latitude,Longitude,Status,ModerationStatus,ModeratedBy,ModeratedAt,PublishedAt,ExpiresAt,CreatedAt,CreatedBy,IsDeleted,MinCaregiverAge,MaxCaregiverAge)
    SELECT TOP (@Need) NEWID(),e.FamilyProfileId,e.Id,CONCAT(N'Cần người chăm sóc người cao tuổi mẫu ',e.n),CONCAT(N'Gia đình cần hỗ trợ chăm sóc người cao tuổi trong dữ liệu mẫu số ',e.n,N'.'),1,100000,250000,1,0,1,CONCAT(N'Địa chỉ thử nghiệm số ',e.n),N'Thành phố Hồ Chí Minh',N'Phường Sài Gòn',10.7769+CONVERT(decimal(8,5),e.n)/1000,106.7009+CONVERT(decimal(8,5),e.n)/1000,1,2,@ModeratorUser,@Now,@Now,DATEADD(DAY,30,@Now),@Now,f.UserId,0,20,65
    FROM #E e JOIN dbo.FamilyProfiles f ON f.Id=e.FamilyProfileId ORDER BY e.n;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,FamilyProfileId,ElderProfileId INTO #R FROM dbo.CareRequests WHERE IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CareRequirements;
    INSERT dbo.CareRequirements (Id,CareRequestId,SkillId,IsRequired,MinProficiencyLevel,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),r.Id,s.Id,1,1,@Now,f.UserId,0
    FROM #R r CROSS JOIN #Skills s JOIN dbo.FamilyProfiles f ON f.Id=r.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareRequirements cr WHERE cr.CareRequestId=r.Id AND cr.SkillId=s.Id)
    ORDER BY r.n,s.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CareScheduleRequirements;
    INSERT dbo.CareScheduleRequirements (Id,CareRequestId,DayOfWeek,TimeSlot,IsRequired,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),r.Id,(n.n-1)%7,(n.n-1)%4,1,@Now,f.UserId,0
    FROM #R r CROSS JOIN #N n JOIN dbo.FamilyProfiles f ON f.Id=r.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareScheduleRequirements x WHERE x.CareRequestId=r.Id AND x.DayOfWeek=(n.n-1)%7 AND x.TimeSlot=(n.n-1)%4)
    ORDER BY r.n,n.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CaregiverSkills;
    INSERT dbo.CaregiverSkills (Id,CaregiverProfileId,SkillId,ProficiencyLevel,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),c.Id,s.Id,2,@Now,c.UserId,0
    FROM #C c CROSS JOIN #Skills s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CaregiverSkills x WHERE x.CaregiverProfileId=c.Id AND x.SkillId=s.Id)
    ORDER BY c.n,s.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CaregiverAvailabilities;
    INSERT dbo.CaregiverAvailabilities (Id,CaregiverProfileId,DayOfWeek,TimeSlot,IsAvailable,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),c.Id,(n.n-1)%7,(n.n-1)%4,1,@Now,c.UserId,0
    FROM #C c CROSS JOIN #N n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CaregiverAvailabilities x WHERE x.CaregiverProfileId=c.Id AND x.DayOfWeek=(n.n-1)%7 AND x.TimeSlot=(n.n-1)%4)
    ORDER BY c.n,n.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CaregiverCertificates;
    INSERT dbo.CaregiverCertificates (Id,CaregiverProfileId,Name,IssuingOrganization,IssueDate,ExpiryDate,CertificateUrl,VerificationStatus,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),c.Id,CONCAT(N'Chứng chỉ chăm sóc mẫu ',c.n),N'Cơ sở đào tạo dữ liệu mẫu',DATEADD(YEAR,-1,CONVERT(date,@Now)),DATEADD(YEAR,2,CONVERT(date,@Now)),NULL,0,@Now,c.UserId,0 FROM #C c ORDER BY c.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CareApplications;
    INSERT dbo.CareApplications (Id,CareRequestId,CaregiverProfileId,Status,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),r.Id,c.Id,1,@Now,c.UserId,0
    FROM #R r CROSS JOIN #C c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareApplications x WHERE x.CareRequestId=r.Id AND x.CaregiverProfileId=c.Id)
    ORDER BY r.n,c.n;
    SELECT ROW_NUMBER() OVER (ORDER BY a.Id) AS n,a.Id,a.CareRequestId,a.CaregiverProfileId,r.FamilyProfileId INTO #A
    FROM dbo.CareApplications a JOIN dbo.CareRequests r ON r.Id=a.CareRequestId WHERE a.IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.ContactRequests;
    INSERT dbo.ContactRequests (Id,FamilyProfileId,CaregiverProfileId,Message,Status,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),f.Id,c.Id,CONCAT(N'Lời mời trao đổi thử nghiệm ',f.n,N'-',c.n),0,@Now,f.UserId,0
    FROM #F f CROSS JOIN #C c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.ContactRequests x WHERE x.FamilyProfileId=f.Id AND x.CaregiverProfileId=c.Id)
    ORDER BY f.n,c.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.BookingRecords;
    INSERT dbo.BookingRecords (Id,CareApplicationId,FamilyProfileId,CaregiverProfileId,StartDate,EndDate,ContractDuration,Status,ContractTemplateId,AgreedRate,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),a.Id,a.FamilyProfileId,a.CaregiverProfileId,DATEADD(DAY,7+a.n,CONVERT(date,@Now)),DATEADD(DAY,37+a.n,CONVERT(date,@Now)),30,1,(SELECT TOP (1) Id FROM #ContractTemplates ORDER BY n),180000,@Now,f.UserId,0
    FROM #A a JOIN dbo.FamilyProfiles f ON f.Id=a.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.BookingRecords b WHERE b.CareApplicationId=a.Id)
    ORDER BY a.n;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,CareApplicationId,FamilyProfileId,CaregiverProfileId INTO #B FROM dbo.BookingRecords WHERE IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Consultations;
    INSERT dbo.Consultations (Id,CareApplicationId,FamilyProfileId,CaregiverProfileId,ScheduledAt,MeetingLink,Status,Notes,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),a.Id,a.FamilyProfileId,a.CaregiverProfileId,DATEADD(DAY,a.n,@Now),NULL,0,N'Buổi tư vấn dữ liệu mẫu',@Now,f.UserId,0
    FROM #A a JOIN dbo.FamilyProfiles f ON f.Id=a.FamilyProfileId ORDER BY a.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Contracts;
    INSERT dbo.Contracts (Id,BookingRecordId,ContractTemplateId,ContractContent,SignedByFamily,SignedByCaregiver,Status,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),b.Id,(SELECT TOP (1) Id FROM #ContractTemplates ORDER BY n),CONCAT(N'Nội dung hợp đồng chăm sóc thử nghiệm ',b.n),0,0,0,@Now,f.UserId,0
    FROM #B b JOIN dbo.FamilyProfiles f ON f.Id=b.FamilyProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Contracts x WHERE x.BookingRecordId=b.Id)
    ORDER BY b.n;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,BookingRecordId INTO #K FROM dbo.Contracts WHERE IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.ContractScheduleSlots;
    INSERT dbo.ContractScheduleSlots (Id,ContractId,DayOfWeek,TimeSlot,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),k.Id,(n.n-1)%7,(n.n-1)%4,@Now,@StaffUser,0
    FROM #K k CROSS JOIN #N n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.ContractScheduleSlots x WHERE x.ContractId=k.Id AND x.DayOfWeek=(n.n-1)%7 AND x.TimeSlot=(n.n-1)%4)
    ORDER BY k.n,n.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CareTaskTemplates;
    INSERT dbo.CareTaskTemplates (Id,ContractId,ElderProfileId,Title,Description,RepeatPattern,StartDate,EndDate,ScheduledStartTime,ScheduledEndTime,DaysOfWeekMask,TimeZoneId,ReminderOffsetMinutes,IsActive,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),k.Id,e.Id,CONCAT(N'Nhắc uống thuốc mẫu ',k.n),N'Nhiệm vụ chăm sóc trong dữ liệu mẫu',2,CONVERT(date,@Now),DATEADD(DAY,30,CONVERT(date,@Now)),CONVERT(time,'09:00:00'),CONVERT(time,'09:30:00'),NULL,N'SE Asia Standard Time',15,1,@Now,f.UserId,0
    FROM #K k JOIN dbo.BookingRecords b ON b.Id=k.BookingRecordId JOIN dbo.FamilyProfiles f ON f.Id=b.FamilyProfileId
    CROSS APPLY (SELECT TOP (1) Id FROM dbo.ElderProfiles e WHERE e.FamilyProfileId=b.FamilyProfileId AND e.IsDeleted=0 ORDER BY e.Id) e
    ORDER BY k.n;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,ContractId INTO #TaskTemplates FROM dbo.CareTaskTemplates WHERE IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CareTaskOccurrences;
    INSERT dbo.CareTaskOccurrences (Id,CareTaskTemplateId,ScheduledStartAtUtc,ScheduledEndAtUtc,Status,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),t.Id,DATEADD(DAY,2+n.n,@Now),DATEADD(MINUTE,30,DATEADD(DAY,2+n.n,@Now)),0,@Now,@StaffUser,0
    FROM #TaskTemplates t CROSS JOIN #N n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareTaskOccurrences x WHERE x.CareTaskTemplateId=t.Id AND x.ScheduledStartAtUtc=DATEADD(DAY,2+n.n,@Now))
    ORDER BY t.n,n.n;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,CareTaskTemplateId INTO #Occurrences FROM dbo.CareTaskOccurrences WHERE IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CareTaskEvidences;
    INSERT dbo.CareTaskEvidences (Id,CareTaskOccurrenceId,MediaType,StorageProvider,StorageKey,FileName,MimeType,FileSizeBytes,UploadedAt,UploadedByUserId,IsDeleted)
    SELECT TOP (@Need) NEWID(),o.Id,1,N'AzureBlob',CONCAT(N'seed20/not-uploaded/evidence-',o.n,N'.jpg'),CONCAT(N'evidence-',o.n,N'.jpg'),N'image/jpeg',1024,@Now,c.UserId,0
    FROM #Occurrences o JOIN dbo.CareTaskTemplates t ON t.Id=o.CareTaskTemplateId JOIN dbo.Contracts k ON k.Id=t.ContractId
    JOIN dbo.BookingRecords b ON b.Id=k.BookingRecordId JOIN dbo.CaregiverProfiles c ON c.Id=b.CaregiverProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CareTaskEvidences x WHERE x.StorageProvider=N'AzureBlob' AND x.StorageKey=CONCAT(N'seed20/not-uploaded/evidence-',o.n,N'.jpg'))
    ORDER BY o.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CareTaskStatusHistories;
    INSERT dbo.CareTaskStatusHistories (Id,CareTaskOccurrenceId,PreviousStatus,NewStatus,ActionType,Note,PerformedByUserId,CreatedAt)
    SELECT TOP (@Need) NEWID(),o.Id,NULL,0,N'Created',N'Lịch sử nhiệm vụ dữ liệu mẫu',@StaffUser,@Now FROM #Occurrences o ORDER BY o.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Conversations;
    INSERT dbo.Conversations (Id,Type,Title,LastMessageAt,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),1,CONCAT(N'Hội thoại chăm sóc mẫu ',n),@Now,@Now,@StaffUser,0 FROM #N ORDER BY n;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id INTO #Conversations FROM dbo.Conversations WHERE IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.ConversationParticipants;
    INSERT dbo.ConversationParticipants (Id,ConversationId,UserId,JoinedAt,IsHidden,IsBlocked,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),v.Id,f.UserId,@Now,0,0,@Now,f.UserId,0
    FROM #Conversations v CROSS JOIN #F f
    WHERE NOT EXISTS (SELECT 1 FROM dbo.ConversationParticipants x WHERE x.ConversationId=v.Id AND x.UserId=f.UserId)
    ORDER BY v.n,f.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Messages;
    INSERT dbo.Messages (Id,ConversationId,SenderUserId,Content,MessageType,IsDeleted,CreatedAt)
    SELECT TOP (@Need) NEWID(),p.ConversationId,p.UserId,CONCAT(N'Tin nhắn dữ liệu mẫu ',p.n),0,0,@Now
    FROM (SELECT ROW_NUMBER() OVER (ORDER BY Id) n,ConversationId,UserId FROM dbo.ConversationParticipants WHERE IsDeleted=0) p ORDER BY p.n;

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
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,CaregiverProfileId INTO #Verifications FROM dbo.VerificationRequests WHERE IsDeleted=0;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.VerificationDocuments;
    INSERT dbo.VerificationDocuments (Id,VerificationRequestId,DocumentType,DocumentUrl,FileName,FileSize,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),v.Id,1,CONCAT(N'https://example.invalid/seed20/verification-',v.n,N'.jpg'),CONCAT(N'verification-',v.n,N'.jpg'),1024,@Now,c.UserId,0
    FROM #Verifications v JOIN dbo.CaregiverProfiles c ON c.Id=v.CaregiverProfileId ORDER BY v.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Transactions;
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

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Reviews;
    INSERT dbo.Reviews (Id,ReviewerUserId,RevieweeUserId,BookingRecordId,Rating,Comment,IsVisible,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),f.UserId,c.UserId,b.Id,4,CONCAT(N'Đánh giá chăm sóc dữ liệu mẫu ',b.n),1,@Now,f.UserId,0
    FROM #B b JOIN dbo.FamilyProfiles f ON f.Id=b.FamilyProfileId JOIN dbo.CaregiverProfiles c ON c.Id=b.CaregiverProfileId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Reviews r WHERE r.ReviewerUserId=f.UserId AND r.BookingRecordId=b.Id)
    ORDER BY b.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Reports;
    INSERT dbo.Reports (Id,ReporterUserId,ReportedEntityId,ReportedEntityType,Reason,Evidence,Status,Severity,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),c.UserId,r.Id,N'CareRequest',CONCAT(N'Báo cáo thử nghiệm về bài đăng ',r.n),NULL,0,0,@Now,c.UserId,0
    FROM #R r JOIN #C c ON c.n=((r.n-1)%20)+1 ORDER BY r.n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.Blogs;
    INSERT dbo.Blogs (Id,Title,Slug,Summary,Content,AuthorUserId,CategoryId,Status,ViewCount,PublishedAt,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),CONCAT(N'Chăm sóc người cao tuổi: bài mẫu ',n),CONCAT('seed20-blog-',n),N'Bài viết dữ liệu mẫu cho trang blog',CONCAT(N'Nội dung bài viết dữ liệu mẫu số ',n,N' về chăm sóc người cao tuổi.'),@ModeratorUser,(SELECT TOP (1) Id FROM #Categories ORDER BY n),1,0,@Now,@Now,@ModeratorUser,0 FROM #N ORDER BY n;

    SELECT @Need=CASE WHEN COUNT(*)<20 THEN 20-COUNT(*) ELSE 0 END FROM dbo.CustomerSupportRequests;
    INSERT dbo.CustomerSupportRequests (Id,RequesterUserId,AssignedSupportUserId,RelatedEntityId,RelatedEntityType,Category,Subject,Description,Status,CreatedAt,CreatedBy,IsDeleted)
    SELECT TOP (@Need) NEWID(),f.UserId,@StaffUser,NULL,NULL,N'General',CONCAT(N'Yêu cầu hỗ trợ mẫu ',f.n),CONCAT(N'Nội dung yêu cầu hỗ trợ thử nghiệm số ',f.n),0,@Now,f.UserId,0
    FROM #F f ORDER BY f.n;
    SELECT ROW_NUMBER() OVER (ORDER BY Id) AS n,Id,RequesterUserId INTO #Support FROM dbo.CustomerSupportRequests WHERE IsDeleted=0;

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
        AND t.name NOT IN (N'sysdiagrams',N'RoleConsolidationUserRoleBackup',N'Roles',N'Permissions');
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

    DROP TABLE #Support,#Verifications,#Conversations,#Occurrences,#TaskTemplates,#K,#B,#A,#R,#E,#Categories,#ContractTemplates,#Plans,#Skills,#U,#C,#F,#Ids,#N;

    COMMIT TRANSACTION;
    SELECT t.name AS TableName, SUM(p.rows) AS TotalRows
    FROM sys.tables t JOIN sys.partitions p ON p.object_id=t.object_id AND p.index_id IN (0,1)
    WHERE t.schema_id=SCHEMA_ID(N'dbo') GROUP BY t.name ORDER BY t.name;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;



