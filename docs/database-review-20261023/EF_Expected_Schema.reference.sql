CREATE TABLE [BlogCategories] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Name] nvarchar(100) NOT NULL,
    [Slug] nvarchar(100) NOT NULL,
    [SortOrder] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_BlogCategories] PRIMARY KEY ([Id])
);
GO


CREATE TABLE [ContractTemplates] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Name] nvarchar(200) NOT NULL,
    [Content] nvarchar(max) NOT NULL,
    [Version] nvarchar(50) NOT NULL,
    [IsActive] bit NOT NULL DEFAULT CAST(1 AS bit),
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_ContractTemplates] PRIMARY KEY ([Id])
);
GO


CREATE TABLE [Conversations] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Type] int NOT NULL,
    [Title] nvarchar(200) NULL,
    [LastMessageAt] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Conversations] PRIMARY KEY ([Id])
);
GO


CREATE TABLE [FAQs] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Question] nvarchar(500) NOT NULL,
    [Answer] nvarchar(max) NOT NULL,
    [Category] nvarchar(100) NULL,
    [SortOrder] int NOT NULL,
    [IsActive] bit NOT NULL DEFAULT CAST(1 AS bit),
    [ViewCount] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_FAQs] PRIMARY KEY ([Id])
);
GO


CREATE TABLE [Roles] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Name] nvarchar(50) NOT NULL,
    [Description] nvarchar(256) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Roles] PRIMARY KEY ([Id])
);
GO


CREATE TABLE [Skills] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Name] nvarchar(100) NOT NULL,
    [Category] nvarchar(50) NOT NULL,
    [Description] nvarchar(500) NULL,
    [SortOrder] int NOT NULL,
    [IsActive] bit NOT NULL DEFAULT CAST(1 AS bit),
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Skills] PRIMARY KEY ([Id])
);
GO


CREATE TABLE [SubscriptionPlans] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Name] nvarchar(100) NOT NULL,
    [Description] nvarchar(500) NULL,
    [Price] decimal(18,2) NOT NULL,
    [DurationDays] int NOT NULL,
    [Features] nvarchar(max) NULL,
    [IsActive] bit NOT NULL DEFAULT CAST(1 AS bit),
    [SortOrder] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    [CanUseRecommendation] bit NOT NULL,
    CONSTRAINT [PK_SubscriptionPlans] PRIMARY KEY ([Id])
);
GO


CREATE TABLE [SystemSettings] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Key] nvarchar(100) NOT NULL,
    [Value] nvarchar(max) NOT NULL,
    [Description] nvarchar(500) NULL,
    [DataType] nvarchar(50) NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_SystemSettings] PRIMARY KEY ([Id])
);
GO


CREATE TABLE [Users] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Email] nvarchar(256) NOT NULL,
    [PasswordHash] nvarchar(500) NULL,
    [FirstName] nvarchar(100) NOT NULL,
    [LastName] nvarchar(100) NOT NULL,
    [PhoneNumber] nvarchar(20) NULL,
    [AvatarUrl] nvarchar(500) NULL,
    [DateOfBirth] date NULL,
    [Gender] int NULL,
    [Address] nvarchar(500) NULL,
    [City] nvarchar(100) NULL,
    [District] nvarchar(100) NULL,
    [Ward] nvarchar(100) NULL,
    [Latitude] decimal(9,6) NULL,
    [Longitude] decimal(9,6) NULL,
    [Status] int NOT NULL DEFAULT 3,
    [EmailConfirmed] bit NOT NULL,
    [PhoneConfirmed] bit NOT NULL,
    [AuthProvider] int NOT NULL,
    [GoogleId] nvarchar(100) NULL,
    [LastLoginAt] datetime2 NULL,
    [FailedLoginCount] int NOT NULL DEFAULT 0,
    [LockedUntilUtc] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Users] PRIMARY KEY ([Id])
);
GO


CREATE TABLE [AuditLogs] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [UserId] uniqueidentifier NULL,
    [Action] nvarchar(100) NOT NULL,
    [EntityType] nvarchar(50) NULL,
    [EntityId] uniqueidentifier NULL,
    [OldValue] nvarchar(max) NULL,
    [NewValue] nvarchar(max) NULL,
    [IpAddress] nvarchar(45) NULL,
    [UserAgent] nvarchar(500) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_AuditLogs] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_AuditLogs_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [Blogs] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [Title] nvarchar(300) NOT NULL,
    [Slug] nvarchar(300) NOT NULL,
    [Summary] nvarchar(500) NULL,
    [Content] nvarchar(max) NOT NULL,
    [ThumbnailUrl] nvarchar(500) NULL,
    [AuthorUserId] uniqueidentifier NOT NULL,
    [CategoryId] uniqueidentifier NULL,
    [Status] int NOT NULL,
    [ViewCount] int NOT NULL,
    [PublishedAt] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Blogs] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Blogs_BlogCategories] FOREIGN KEY ([CategoryId]) REFERENCES [BlogCategories] ([Id]),
    CONSTRAINT [FK_Blogs_Users] FOREIGN KEY ([AuthorUserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [CaregiverProfiles] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [UserId] uniqueidentifier NOT NULL,
    [Bio] nvarchar(2000) NULL,
    [YearsOfExperience] int NULL,
    [EducationLevel] int NULL,
    [ExpectedRateMin] decimal(18,2) NULL,
    [ExpectedRateMax] decimal(18,2) NULL,
    [RateType] int NOT NULL,
    [MaxTravelDistance] int NULL,
    [VerificationStatus] int NOT NULL,
    [VerifiedAt] datetime2 NULL,
    [VerifiedBy] uniqueidentifier NULL,
    [AverageRating] decimal(3,2) NULL,
    [TotalReviews] int NOT NULL,
    [ProfileCompleteness] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    [Embedding] nvarchar(max) NULL,
    [EmbeddingUpdatedAt] datetime2 NULL,
    CONSTRAINT [PK_CaregiverProfiles] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CaregiverProfiles_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_CaregiverProfiles_VerifiedBy] FOREIGN KEY ([VerifiedBy]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [ConversationParticipants] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [ConversationId] uniqueidentifier NOT NULL,
    [UserId] uniqueidentifier NOT NULL,
    [JoinedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [IsHidden] bit NOT NULL,
    [IsBlocked] bit NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_ConversationParticipants] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_ConversationParticipants_Conversations] FOREIGN KEY ([ConversationId]) REFERENCES [Conversations] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_ConversationParticipants_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [CustomerSupportRequests] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [RequesterUserId] uniqueidentifier NOT NULL,
    [AssignedSupportUserId] uniqueidentifier NULL,
    [RelatedEntityId] uniqueidentifier NULL,
    [RelatedEntityType] nvarchar(100) NULL,
    [Category] nvarchar(100) NOT NULL,
    [Subject] nvarchar(400) NOT NULL,
    [Description] nvarchar(max) NOT NULL,
    [Status] int NOT NULL DEFAULT 0,
    [Resolution] nvarchar(max) NULL,
    [ResolvedAt] datetime2 NULL,
    [ClosedAt] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((sysutcdatetime())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CustomerSupportRequests] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CustomerSupportRequests_AssignedSupport] FOREIGN KEY ([AssignedSupportUserId]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_CustomerSupportRequests_Requester] FOREIGN KEY ([RequesterUserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [FamilyProfiles] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [UserId] uniqueidentifier NOT NULL,
    [FamilyDescription] nvarchar(1000) NULL,
    [NumberOfElders] int NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_FamilyProfiles] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_FamilyProfiles_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [Messages] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [ConversationId] uniqueidentifier NOT NULL,
    [SenderUserId] uniqueidentifier NOT NULL,
    [Content] nvarchar(max) NOT NULL,
    [MessageType] int NOT NULL,
    [AttachmentUrl] nvarchar(500) NULL,
    [ReadAt] datetime2 NULL,
    [IsDeleted] bit NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [UpdatedAt] datetime2 NULL,
    CONSTRAINT [PK_Messages] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Messages_Conversations] FOREIGN KEY ([ConversationId]) REFERENCES [Conversations] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_Messages_Users] FOREIGN KEY ([SenderUserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [Notifications] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [UserId] uniqueidentifier NOT NULL,
    [Title] nvarchar(200) NOT NULL,
    [Content] nvarchar(1000) NOT NULL,
    [Type] int NOT NULL,
    [IsRead] bit NOT NULL,
    [RelatedEntityId] uniqueidentifier NULL,
    [RelatedEntityType] nvarchar(50) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [ReadAt] datetime2 NULL,
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Notifications] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Notifications_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [OtpCodes] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [UserId] uniqueidentifier NULL,
    [Email] nvarchar(256) NULL,
    [PhoneNumber] nvarchar(20) NULL,
    [Code] nvarchar(10) NOT NULL,
    [Purpose] int NOT NULL,
    [ExpiresAt] datetime2 NOT NULL,
    [IsUsed] bit NOT NULL,
    [AttemptCount] int NOT NULL,
    [UsedAt] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_OtpCodes] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_OtpCodes_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [RefreshTokens] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [UserId] uniqueidentifier NOT NULL,
    [Token] nvarchar(500) NOT NULL,
    [JwtId] nvarchar(256) NOT NULL,
    [ExpiresAt] datetime2 NOT NULL,
    [IsRevoked] bit NOT NULL,
    [IsUsed] bit NOT NULL,
    [ReplacedByToken] nvarchar(500) NULL,
    [RevokedAt] datetime2 NULL,
    [CreatedByIp] nvarchar(45) NULL,
    [RevokedByIp] nvarchar(45) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_RefreshTokens] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_RefreshTokens_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [Reports] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [ReporterUserId] uniqueidentifier NOT NULL,
    [ReportedEntityId] uniqueidentifier NOT NULL,
    [ReportedEntityType] nvarchar(50) NOT NULL,
    [Reason] nvarchar(500) NOT NULL,
    [Evidence] nvarchar(max) NULL,
    [Status] int NOT NULL,
    [Severity] int NOT NULL,
    [HandledBy] uniqueidentifier NULL,
    [HandledAt] datetime2 NULL,
    [Resolution] nvarchar(1000) NULL,
    [ActionTaken] nvarchar(200) NULL,
    [EscalatedBy] uniqueidentifier NULL,
    [EscalatedAt] datetime2 NULL,
    [EscalationReason] nvarchar(1000) NULL,
    [ModeratorRecommendation] nvarchar(1000) NULL,
    [ManagerDecision] nvarchar(50) NULL,
    [ManagerDecisionNote] nvarchar(1000) NULL,
    [ManagerDecidedBy] uniqueidentifier NULL,
    [ManagerDecidedAt] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Reports] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Reports_EscalatedBy] FOREIGN KEY ([EscalatedBy]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_Reports_HandledBy] FOREIGN KEY ([HandledBy]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_Reports_ManagerDecidedBy] FOREIGN KEY ([ManagerDecidedBy]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_Reports_Reporter] FOREIGN KEY ([ReporterUserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [Transactions] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [UserId] uniqueidentifier NOT NULL,
    [Amount] decimal(18,2) NOT NULL,
    [PaymentGatewayTransactionId] nvarchar(200) NULL,
    [Status] int NOT NULL,
    [PaymentProvider] int NOT NULL DEFAULT 0,
    [Description] nvarchar(500) NULL,
    [Type] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CompletedAt] datetime2 NULL,
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_Transactions] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Transactions_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [UserRoles] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [UserId] uniqueidentifier NOT NULL,
    [RoleId] uniqueidentifier NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_UserRoles] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_UserRoles_Roles] FOREIGN KEY ([RoleId]) REFERENCES [Roles] ([Id]),
    CONSTRAINT [FK_UserRoles_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [CaregiverAvailabilities] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [DayOfWeek] int NOT NULL,
    [IsAvailable] bit NOT NULL DEFAULT CAST(1 AS bit),
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    [TimeSlot] int NOT NULL,
    CONSTRAINT [PK_CaregiverAvailabilities] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CaregiverAvailabilities_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [CaregiverCertificates] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [Name] nvarchar(200) NOT NULL,
    [IssuingOrganization] nvarchar(200) NULL,
    [IssueDate] date NULL,
    [ExpiryDate] date NULL,
    [CertificateUrl] nvarchar(500) NULL,
    [VerificationStatus] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CaregiverCertificates] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CaregiverCertificates_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [CaregiverSkills] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [SkillId] uniqueidentifier NOT NULL,
    [ProficiencyLevel] int NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CaregiverSkills] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CaregiverSkills_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_CaregiverSkills_Skills] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id])
);
GO


CREATE TABLE [CustomerSupportRequestNotes] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CustomerSupportRequestId] uniqueidentifier NOT NULL,
    [AuthorUserId] uniqueidentifier NOT NULL,
    [Content] nvarchar(max) NOT NULL,
    [IsInternal] bit NOT NULL DEFAULT CAST(1 AS bit),
    [CreatedAt] datetime2 NOT NULL DEFAULT ((sysutcdatetime())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CustomerSupportRequestNotes] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CustomerSupportRequestNotes_Author] FOREIGN KEY ([AuthorUserId]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_CustomerSupportRequestNotes_Request] FOREIGN KEY ([CustomerSupportRequestId]) REFERENCES [CustomerSupportRequests] ([Id])
);
GO


CREATE TABLE [ContactRequests] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [FamilyProfileId] uniqueidentifier NOT NULL,
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [Message] nvarchar(1000) NULL,
    [Status] int NOT NULL,
    [ResponseMessage] nvarchar(1000) NULL,
    [RespondedAt] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_ContactRequests] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_ContactRequests_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id]),
    CONSTRAINT [FK_ContactRequests_FamilyProfiles] FOREIGN KEY ([FamilyProfileId]) REFERENCES [FamilyProfiles] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [ElderProfiles] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [FamilyProfileId] uniqueidentifier NOT NULL,
    [SpecialNeeds] nvarchar(1000) NULL,
    [Notes] nvarchar(1000) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    [Characteristic] nvarchar(1000) NULL,
    [ElderCareLevel] tinyint NULL,
    CONSTRAINT [PK_ElderProfiles] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_ElderProfiles_FamilyProfiles] FOREIGN KEY ([FamilyProfileId]) REFERENCES [FamilyProfiles] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [FavoriteCaregivers] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [FamilyProfileId] uniqueidentifier NOT NULL,
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [Note] nvarchar(500) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_FavoriteCaregivers] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_FavoriteCaregivers_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id]),
    CONSTRAINT [FK_FavoriteCaregivers_FamilyProfiles] FOREIGN KEY ([FamilyProfileId]) REFERENCES [FamilyProfiles] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [UserSubscriptions] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [UserId] uniqueidentifier NOT NULL,
    [SubscriptionPlanId] uniqueidentifier NOT NULL,
    [StartDate] datetime2 NOT NULL,
    [EndDate] datetime2 NOT NULL,
    [Status] int NOT NULL,
    [PaymentTransactionId] uniqueidentifier NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CancelledAt] datetime2 NULL,
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_UserSubscriptions] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_UserSubscriptions_SubscriptionPlans] FOREIGN KEY ([SubscriptionPlanId]) REFERENCES [SubscriptionPlans] ([Id]),
    CONSTRAINT [FK_UserSubscriptions_Transactions] FOREIGN KEY ([PaymentTransactionId]) REFERENCES [Transactions] ([Id]),
    CONSTRAINT [FK_UserSubscriptions_Users] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [VerificationRequests] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [Status] int NOT NULL,
    [ReviewedBy] uniqueidentifier NULL,
    [ReviewedAt] datetime2 NULL,
    [RejectionReason] nvarchar(1000) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    [RequestType] int NOT NULL DEFAULT 1,
    [CaregiverCertificateId] uniqueidentifier NULL,
    CONSTRAINT [PK_VerificationRequests] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_VerificationRequests_CaregiverCertificates] FOREIGN KEY ([CaregiverCertificateId]) REFERENCES [CaregiverCertificates] ([Id]),
    CONSTRAINT [FK_VerificationRequests_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_VerificationRequests_Users] FOREIGN KEY ([ReviewedBy]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [CareRequests] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [FamilyProfileId] uniqueidentifier NOT NULL,
    [Title] nvarchar(200) NOT NULL,
    [Description] nvarchar(max) NOT NULL,
    [CareType] int NOT NULL,
    [RateMin] decimal(18,2) NULL,
    [RateMax] decimal(18,2) NULL,
    [RateType] int NOT NULL,
    [RateNegotiable] bit NOT NULL,
    [NumberOfElders] int NULL,
    [Location] nvarchar(500) NULL,
    [City] nvarchar(100) NULL,
    [District] nvarchar(100) NULL,
    [Latitude] decimal(9,6) NULL,
    [Longitude] decimal(9,6) NULL,
    [Status] int NOT NULL,
    [ModerationStatus] int NOT NULL,
    [ModerationNote] nvarchar(500) NULL,
    [ModeratedBy] uniqueidentifier NULL,
    [ModeratedAt] datetime2 NULL,
    [ExpiresAt] datetime2 NULL,
    [PublishedAt] datetime2 NULL,
    [ClosedAt] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    [MinCaregiverAge] int NULL,
    [MaxCaregiverAge] int NULL,
    [ElderProfileId] uniqueidentifier NULL,
    [Embedding] nvarchar(max) NULL,
    [EmbeddingUpdatedAt] datetime2 NULL,
    CONSTRAINT [PK_CareRequests] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CareRequests_ElderProfiles] FOREIGN KEY ([ElderProfileId]) REFERENCES [ElderProfiles] ([Id]),
    CONSTRAINT [FK_CareRequests_FamilyProfiles] FOREIGN KEY ([FamilyProfileId]) REFERENCES [FamilyProfiles] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_CareRequests_ModeratedBy] FOREIGN KEY ([ModeratedBy]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [VerificationDocuments] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [VerificationRequestId] uniqueidentifier NOT NULL,
    [DocumentType] int NOT NULL,
    [DocumentUrl] nvarchar(500) NOT NULL,
    [FileName] nvarchar(200) NOT NULL,
    [FileSize] int NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    [ExpiryDate] datetime2 NULL,
    CONSTRAINT [PK_VerificationDocuments] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_VerificationDocuments_VerificationRequests] FOREIGN KEY ([VerificationRequestId]) REFERENCES [VerificationRequests] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [CareApplications] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CareRequestId] uniqueidentifier NOT NULL,
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [Status] int NOT NULL,
    [RejectionReason] nvarchar(500) NULL,
    [ReviewedAt] datetime2 NULL,
    [WithdrawnAt] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CareApplications] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CareApplications_CareRequests] FOREIGN KEY ([CareRequestId]) REFERENCES [CareRequests] ([Id]),
    CONSTRAINT [FK_CareApplications_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id])
);
GO


CREATE TABLE [CareRequirements] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CareRequestId] uniqueidentifier NOT NULL,
    [SkillId] uniqueidentifier NOT NULL,
    [IsRequired] bit NOT NULL DEFAULT CAST(1 AS bit),
    [MinProficiencyLevel] int NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CareRequirements] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CareRequirements_CareRequests] FOREIGN KEY ([CareRequestId]) REFERENCES [CareRequests] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_CareRequirements_Skills] FOREIGN KEY ([SkillId]) REFERENCES [Skills] ([Id])
);
GO


CREATE TABLE [CareScheduleRequirements] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CareRequestId] uniqueidentifier NOT NULL,
    [DayOfWeek] int NOT NULL,
    [TimeSlot] int NOT NULL,
    [IsRequired] bit NOT NULL DEFAULT CAST(1 AS bit),
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CareScheduleRequirements] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CareScheduleRequirements_CareRequests] FOREIGN KEY ([CareRequestId]) REFERENCES [CareRequests] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [FavoriteCareRequests] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [CareRequestId] uniqueidentifier NOT NULL,
    [Note] nvarchar(500) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_FavoriteCareRequests] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_FavoriteCareRequests_CareRequests] FOREIGN KEY ([CareRequestId]) REFERENCES [CareRequests] ([Id]),
    CONSTRAINT [FK_FavoriteCareRequests_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id]) ON DELETE CASCADE
);
GO


CREATE TABLE [BookingRecords] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CareApplicationId] uniqueidentifier NOT NULL,
    [FamilyProfileId] uniqueidentifier NOT NULL,
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [StartDate] date NOT NULL,
    [EndDate] date NULL,
    [ContractDuration] int NULL,
    [Status] int NOT NULL,
    [FamilyConfirmedAt] datetime2 NULL,
    [CaregiverConfirmedAt] datetime2 NULL,
    [ContractTemplateId] uniqueidentifier NULL,
    [AgreedRate] decimal(18,2) NULL,
    [CaregiverDeclinedAt] datetime2 NULL,
    [CaregiverDeclineReason] nvarchar(500) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_BookingRecords] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_BookingRecords_CareApplications] FOREIGN KEY ([CareApplicationId]) REFERENCES [CareApplications] ([Id]),
    CONSTRAINT [FK_BookingRecords_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id]),
    CONSTRAINT [FK_BookingRecords_ContractTemplates] FOREIGN KEY ([ContractTemplateId]) REFERENCES [ContractTemplates] ([Id]),
    CONSTRAINT [FK_BookingRecords_FamilyProfiles] FOREIGN KEY ([FamilyProfileId]) REFERENCES [FamilyProfiles] ([Id])
);
GO


CREATE TABLE [Consultations] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CareApplicationId] uniqueidentifier NOT NULL,
    [FamilyProfileId] uniqueidentifier NOT NULL,
    [CaregiverProfileId] uniqueidentifier NOT NULL,
    [ScheduledAt] datetime2 NOT NULL,
    [MeetingLink] nvarchar(500) NULL,
    [Status] int NOT NULL,
    [Notes] nvarchar(1000) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Consultations] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Consultations_CareApplications] FOREIGN KEY ([CareApplicationId]) REFERENCES [CareApplications] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_Consultations_CaregiverProfiles] FOREIGN KEY ([CaregiverProfileId]) REFERENCES [CaregiverProfiles] ([Id]),
    CONSTRAINT [FK_Consultations_FamilyProfiles] FOREIGN KEY ([FamilyProfileId]) REFERENCES [FamilyProfiles] ([Id])
);
GO


CREATE TABLE [Contracts] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [BookingRecordId] uniqueidentifier NOT NULL,
    [ContractTemplateId] uniqueidentifier NULL,
    [ContractContent] nvarchar(4000) NOT NULL,
    [SignedByFamily] bit NOT NULL,
    [SignedByCaregiver] bit NOT NULL,
    [SignedAt] datetime2 NULL,
    [FamilySignedAt] datetime2 NULL,
    [CaregiverSignedAt] datetime2 NULL,
    [PdfUrl] nvarchar(500) NULL,
    [Status] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Contracts] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Contracts_BookingRecords] FOREIGN KEY ([BookingRecordId]) REFERENCES [BookingRecords] ([Id]),
    CONSTRAINT [FK_Contracts_ContractTemplates] FOREIGN KEY ([ContractTemplateId]) REFERENCES [ContractTemplates] ([Id])
);
GO


CREATE TABLE [Reviews] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [ReviewerUserId] uniqueidentifier NOT NULL,
    [RevieweeUserId] uniqueidentifier NOT NULL,
    [BookingRecordId] uniqueidentifier NOT NULL,
    [Rating] int NOT NULL,
    [Comment] nvarchar(2000) NULL,
    [IsVisible] bit NOT NULL DEFAULT CAST(1 AS bit),
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_Reviews] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Reviews_BookingRecords] FOREIGN KEY ([BookingRecordId]) REFERENCES [BookingRecords] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_Reviews_Reviewee] FOREIGN KEY ([RevieweeUserId]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_Reviews_Reviewer] FOREIGN KEY ([ReviewerUserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [CareTaskTemplates] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [ContractId] uniqueidentifier NOT NULL,
    [ElderProfileId] uniqueidentifier NOT NULL,
    [Title] nvarchar(400) NOT NULL,
    [Description] nvarchar(2000) NULL,
    [RepeatPattern] tinyint NOT NULL,
    [StartDate] date NOT NULL,
    [EndDate] date NULL,
    [ScheduledStartTime] time NOT NULL,
    [ScheduledEndTime] time NULL,
    [DaysOfWeekMask] tinyint NULL,
    [TimeZoneId] nvarchar(200) NOT NULL DEFAULT N'SE Asia Standard Time',
    [ReminderOffsetMinutes] int NOT NULL,
    [IsActive] bit NOT NULL DEFAULT CAST(1 AS bit),
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CareTaskTemplates] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CareTaskTemplates_Contracts] FOREIGN KEY ([ContractId]) REFERENCES [Contracts] ([Id]),
    CONSTRAINT [FK_CareTaskTemplates_CreatedBy] FOREIGN KEY ([CreatedBy]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_CareTaskTemplates_ElderProfiles] FOREIGN KEY ([ElderProfileId]) REFERENCES [ElderProfiles] ([Id]),
    CONSTRAINT [FK_CareTaskTemplates_UpdatedBy] FOREIGN KEY ([UpdatedBy]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [ContractScheduleSlots] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [ContractId] uniqueidentifier NOT NULL,
    [DayOfWeek] int NOT NULL,
    [TimeSlot] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL DEFAULT CAST(0 AS bit),
    CONSTRAINT [PK_ContractScheduleSlots] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_ContractScheduleSlots_Contracts] FOREIGN KEY ([ContractId]) REFERENCES [Contracts] ([Id]),
    CONSTRAINT [FK_ContractScheduleSlots_CreatedBy] FOREIGN KEY ([CreatedBy]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_ContractScheduleSlots_UpdatedBy] FOREIGN KEY ([UpdatedBy]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [CareTaskOccurrences] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CareTaskTemplateId] uniqueidentifier NOT NULL,
    [ScheduledStartAtUtc] datetime2 NOT NULL,
    [ScheduledEndAtUtc] datetime2 NULL,
    [Status] tinyint NOT NULL,
    [ReminderSentAt] datetime2 NULL,
    [CompletedAt] datetime2 NULL,
    [CompletedByUserId] uniqueidentifier NULL,
    [CompletionNote] nvarchar(2000) NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [CreatedBy] uniqueidentifier NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] uniqueidentifier NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CareTaskOccurrences] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CareTaskOccurrences_CareTaskTemplates] FOREIGN KEY ([CareTaskTemplateId]) REFERENCES [CareTaskTemplates] ([Id]),
    CONSTRAINT [FK_CareTaskOccurrences_CompletedBy] FOREIGN KEY ([CompletedByUserId]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_CareTaskOccurrences_CreatedBy] FOREIGN KEY ([CreatedBy]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_CareTaskOccurrences_UpdatedBy] FOREIGN KEY ([UpdatedBy]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [CareTaskEvidences] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CareTaskOccurrenceId] uniqueidentifier NOT NULL,
    [MediaType] tinyint NOT NULL,
    [StorageProvider] nvarchar(100) NOT NULL DEFAULT N'AzureBlob',
    [StorageKey] nvarchar(1000) NOT NULL,
    [FileName] nvarchar(510) NOT NULL,
    [MimeType] nvarchar(200) NOT NULL,
    [FileSizeBytes] bigint NOT NULL,
    [DurationSeconds] int NULL,
    [UploadedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    [UploadedByUserId] uniqueidentifier NOT NULL,
    [IsDeleted] bit NOT NULL,
    CONSTRAINT [PK_CareTaskEvidences] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CareTaskEvidences_CareTaskOccurrences] FOREIGN KEY ([CareTaskOccurrenceId]) REFERENCES [CareTaskOccurrences] ([Id]),
    CONSTRAINT [FK_CareTaskEvidences_UploadedBy] FOREIGN KEY ([UploadedByUserId]) REFERENCES [Users] ([Id])
);
GO


CREATE TABLE [CareTaskStatusHistories] (
    [Id] uniqueidentifier NOT NULL DEFAULT ((newid())),
    [CareTaskOccurrenceId] uniqueidentifier NOT NULL,
    [PreviousStatus] tinyint NULL,
    [NewStatus] tinyint NOT NULL,
    [ActionType] nvarchar(100) NOT NULL,
    [Note] nvarchar(2000) NULL,
    [PerformedByUserId] uniqueidentifier NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT ((getutcdate())),
    CONSTRAINT [PK_CareTaskStatusHistories] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_CareTaskStatusHistories_CareTaskOccurrences] FOREIGN KEY ([CareTaskOccurrenceId]) REFERENCES [CareTaskOccurrences] ([Id]),
    CONSTRAINT [FK_CareTaskStatusHistories_PerformedBy] FOREIGN KEY ([PerformedByUserId]) REFERENCES [Users] ([Id])
);
GO


CREATE INDEX [IX_AuditLogs_Action_CreatedAt] ON [AuditLogs] ([Action], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_AuditLogs_EntityType_EntityId_CreatedAt] ON [AuditLogs] ([EntityType], [EntityId], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_AuditLogs_UserId_CreatedAt] ON [AuditLogs] ([UserId], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_BlogCategories_Slug] ON [BlogCategories] ([Slug]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Blogs_AuthorUserId] ON [Blogs] ([AuthorUserId]);
GO


CREATE INDEX [IX_Blogs_CategoryId] ON [Blogs] ([CategoryId]);
GO


CREATE INDEX [IX_Blogs_Status_PublishedAt] ON [Blogs] ([Status], [PublishedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_Blogs_Slug] ON [Blogs] ([Slug]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_BookingRecords_CareApplicationId] ON [BookingRecords] ([CareApplicationId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_BookingRecords_CaregiverProfileId] ON [BookingRecords] ([CaregiverProfileId]);
GO


CREATE INDEX [IX_BookingRecords_ContractTemplateId] ON [BookingRecords] ([ContractTemplateId]);
GO


CREATE INDEX [IX_BookingRecords_FamilyProfileId] ON [BookingRecords] ([FamilyProfileId]);
GO


CREATE INDEX [IX_BookingRecords_Status] ON [BookingRecords] ([Status]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareApplications_CaregiverProfileId] ON [CareApplications] ([CaregiverProfileId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareApplications_CareRequestId] ON [CareApplications] ([CareRequestId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareApplications_Status] ON [CareApplications] ([Status]) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_CareApplications_CareRequestId_CaregiverProfileId] ON [CareApplications] ([CareRequestId], [CaregiverProfileId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverAvailabilities_Lookup] ON [CaregiverAvailabilities] ([CaregiverProfileId], [DayOfWeek], [TimeSlot]) WHERE ([IsDeleted]=(0) AND [IsAvailable]=(1));
GO


CREATE UNIQUE INDEX [UQ_CaregiverAvailabilities_CaregiverProfileId_DayOfWeek_TimeSlot] ON [CaregiverAvailabilities] ([CaregiverProfileId], [DayOfWeek], [TimeSlot]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverCertificates_CaregiverProfileId] ON [CaregiverCertificates] ([CaregiverProfileId]);
GO


CREATE INDEX [IX_CaregiverProfiles_AverageRating] ON [CaregiverProfiles] ([AverageRating] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverProfiles_ExpectedRate] ON [CaregiverProfiles] ([ExpectedRateMin], [ExpectedRateMax]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverProfiles_Rate] ON [CaregiverProfiles] ([ExpectedRateMin], [ExpectedRateMax]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverProfiles_UserId] ON [CaregiverProfiles] ([UserId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverProfiles_VerificationFilter] ON [CaregiverProfiles] ([VerificationStatus], [IsDeleted]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverProfiles_VerificationStatus] ON [CaregiverProfiles] ([VerificationStatus]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverProfiles_VerifiedBy] ON [CaregiverProfiles] ([VerifiedBy]);
GO


CREATE UNIQUE INDEX [UQ_CaregiverProfiles_UserId] ON [CaregiverProfiles] ([UserId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverSkills_Profile] ON [CaregiverSkills] ([CaregiverProfileId], [IsDeleted]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CaregiverSkills_SkillId] ON [CaregiverSkills] ([SkillId]);
GO


CREATE UNIQUE INDEX [UQ_CaregiverSkills_CaregiverProfileId_SkillId] ON [CaregiverSkills] ([CaregiverProfileId], [SkillId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareRequests_Coordinates] ON [CareRequests] ([Latitude], [Longitude]) WHERE ([IsDeleted]=(0) AND [Status]=(1));
GO


CREATE INDEX [IX_CareRequests_ElderProfileId] ON [CareRequests] ([ElderProfileId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareRequests_FamilyProfileId] ON [CareRequests] ([FamilyProfileId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareRequests_Location] ON [CareRequests] ([City], [District]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareRequests_ModeratedBy] ON [CareRequests] ([ModeratedBy]);
GO


CREATE INDEX [IX_CareRequests_Rate] ON [CareRequests] ([RateMin], [RateMax]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareRequests_Search] ON [CareRequests] ([City], [District], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareRequests_Status] ON [CareRequests] ([Status], [ModerationStatus]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareRequests_StatusFilter] ON [CareRequests] ([Status], [ModerationStatus], [IsDeleted]) WHERE ([IsDeleted]=(0) AND [Status]=(1));
GO


CREATE INDEX [IX_CareRequirements_CareRequest] ON [CareRequirements] ([CareRequestId], [IsDeleted]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareRequirements_SkillId] ON [CareRequirements] ([SkillId]);
GO


CREATE UNIQUE INDEX [UQ_CareRequirements_CareRequestId_SkillId] ON [CareRequirements] ([CareRequestId], [SkillId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareScheduleRequirements_Lookup] ON [CareScheduleRequirements] ([CareRequestId], [DayOfWeek], [TimeSlot]) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_CareScheduleRequirements] ON [CareScheduleRequirements] ([CareRequestId], [DayOfWeek], [TimeSlot]);
GO


CREATE INDEX [IX_CareTaskEvidences_OccurrenceId] ON [CareTaskEvidences] ([CareTaskOccurrenceId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareTaskEvidences_UploadedByUserId] ON [CareTaskEvidences] ([UploadedByUserId]);
GO


CREATE INDEX [IX_CareTaskOccurrences_CompletedByUserId] ON [CareTaskOccurrences] ([CompletedByUserId]);
GO


CREATE INDEX [IX_CareTaskOccurrences_CreatedBy] ON [CareTaskOccurrences] ([CreatedBy]);
GO


CREATE INDEX [IX_CareTaskOccurrences_Status_ScheduledStart] ON [CareTaskOccurrences] ([Status], [ScheduledStartAtUtc]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareTaskOccurrences_UpdatedBy] ON [CareTaskOccurrences] ([UpdatedBy]);
GO


CREATE UNIQUE INDEX [UQ_CareTaskOccurrences_Template_ScheduledStart] ON [CareTaskOccurrences] ([CareTaskTemplateId], [ScheduledStartAtUtc]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareTaskStatusHistories_Occurrence_CreatedAt] ON [CareTaskStatusHistories] ([CareTaskOccurrenceId], [CreatedAt]);
GO


CREATE INDEX [IX_CareTaskStatusHistories_PerformedByUserId] ON [CareTaskStatusHistories] ([PerformedByUserId]);
GO


CREATE INDEX [IX_CareTaskTemplates_ContractId] ON [CareTaskTemplates] ([ContractId]);
GO


CREATE INDEX [IX_CareTaskTemplates_ContractId_IsActive] ON [CareTaskTemplates] ([ContractId], [IsActive]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CareTaskTemplates_CreatedBy] ON [CareTaskTemplates] ([CreatedBy]);
GO


CREATE INDEX [IX_CareTaskTemplates_ElderProfileId] ON [CareTaskTemplates] ([ElderProfileId]);
GO


CREATE INDEX [IX_CareTaskTemplates_UpdatedBy] ON [CareTaskTemplates] ([UpdatedBy]);
GO


CREATE INDEX [IX_Consultations_CareApplicationId] ON [Consultations] ([CareApplicationId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Consultations_CaregiverProfileId] ON [Consultations] ([CaregiverProfileId]);
GO


CREATE INDEX [IX_Consultations_FamilyProfileId] ON [Consultations] ([FamilyProfileId]);
GO


CREATE INDEX [IX_ContactRequests_CaregiverProfileId] ON [ContactRequests] ([CaregiverProfileId]);
GO


CREATE UNIQUE INDEX [UQ_ContactRequests_FamilyProfileId_CaregiverProfileId] ON [ContactRequests] ([FamilyProfileId], [CaregiverProfileId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Contracts_BookingRecordId] ON [Contracts] ([BookingRecordId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Contracts_ContractTemplateId] ON [Contracts] ([ContractTemplateId]);
GO


CREATE INDEX [IX_ContractScheduleSlots_ContractId] ON [ContractScheduleSlots] ([ContractId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_ContractScheduleSlots_CreatedBy] ON [ContractScheduleSlots] ([CreatedBy]);
GO


CREATE INDEX [IX_ContractScheduleSlots_UpdatedBy] ON [ContractScheduleSlots] ([UpdatedBy]);
GO


CREATE UNIQUE INDEX [UQ_ContractScheduleSlots] ON [ContractScheduleSlots] ([ContractId], [DayOfWeek], [TimeSlot]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_ConversationParticipants_UserId] ON [ConversationParticipants] ([UserId]);
GO


CREATE UNIQUE INDEX [UQ_ConversationParticipants_ConversationId_UserId] ON [ConversationParticipants] ([ConversationId], [UserId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Conversations_LastMessageAt] ON [Conversations] ([LastMessageAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CustomerSupportRequestNotes_AuthorUserId] ON [CustomerSupportRequestNotes] ([AuthorUserId]);
GO


CREATE INDEX [IX_CustomerSupportRequestNotes_RequestId_CreatedAt] ON [CustomerSupportRequestNotes] ([CustomerSupportRequestId], [CreatedAt]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CustomerSupportRequests_AssignedSupportUserId] ON [CustomerSupportRequests] ([AssignedSupportUserId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CustomerSupportRequests_RequesterUserId] ON [CustomerSupportRequests] ([RequesterUserId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_CustomerSupportRequests_Status_CreatedAt] ON [CustomerSupportRequests] ([Status], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_ElderProfiles_FamilyProfileId] ON [ElderProfiles] ([FamilyProfileId]) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_FamilyProfiles_UserId] ON [FamilyProfiles] ([UserId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_FAQs_Category_IsActive] ON [FAQs] ([Category], [IsActive]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_FavoriteCaregivers_CaregiverProfileId] ON [FavoriteCaregivers] ([CaregiverProfileId]);
GO


CREATE UNIQUE INDEX [UQ_FavoriteCaregivers_FamilyProfileId_CaregiverProfileId] ON [FavoriteCaregivers] ([FamilyProfileId], [CaregiverProfileId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_FavoriteCareRequests_CareRequestId] ON [FavoriteCareRequests] ([CareRequestId]);
GO


CREATE UNIQUE INDEX [UQ_FavoriteCareRequests_CaregiverProfileId_CareRequestId] ON [FavoriteCareRequests] ([CaregiverProfileId], [CareRequestId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Messages_ConversationId_CreatedAt] ON [Messages] ([ConversationId], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Messages_SenderUserId] ON [Messages] ([SenderUserId]);
GO


CREATE INDEX [IX_Notifications_UserId_IsRead] ON [Notifications] ([UserId], [IsRead], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_OtpCodes_UserId] ON [OtpCodes] ([UserId]);
GO


CREATE INDEX [IX_RefreshTokens_UserId] ON [RefreshTokens] ([UserId]);
GO


CREATE UNIQUE INDEX [UQ_RefreshTokens_Token] ON [RefreshTokens] ([Token]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Reports_Entity] ON [Reports] ([ReportedEntityType], [ReportedEntityId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Reports_EscalatedBy] ON [Reports] ([EscalatedBy]);
GO


CREATE INDEX [IX_Reports_HandledBy] ON [Reports] ([HandledBy]);
GO


CREATE INDEX [IX_Reports_ManagerDecidedBy] ON [Reports] ([ManagerDecidedBy]);
GO


CREATE INDEX [IX_Reports_ReporterUserId] ON [Reports] ([ReporterUserId]);
GO


CREATE INDEX [IX_Reports_Status_CreatedAt] ON [Reports] ([Status], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Reports_Status_Severity_CreatedAt] ON [Reports] ([Status], [Severity], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Reviews_BookingRecordId] ON [Reviews] ([BookingRecordId]);
GO


CREATE INDEX [IX_Reviews_RevieweeUserId] ON [Reviews] ([RevieweeUserId], [Rating]) WHERE ([IsDeleted]=(0) AND [IsVisible]=(1));
GO


CREATE UNIQUE INDEX [UQ_Reviews_ReviewerUserId_BookingRecordId] ON [Reviews] ([ReviewerUserId], [BookingRecordId]) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_Roles_Name] ON [Roles] ([Name]) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_Skills_Name] ON [Skills] ([Name]) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_SystemSettings_Key] ON [SystemSettings] ([Key]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Transactions_FinanceReport] ON [Transactions] ([PaymentProvider], [Status], [CompletedAt]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Transactions_Status] ON [Transactions] ([Status]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Transactions_UserId_CreatedAt] ON [Transactions] ([UserId], [CreatedAt] DESC) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UX_Transactions_PaymentGatewayTransactionId] ON [Transactions] ([PaymentGatewayTransactionId]) WHERE ([PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted]=(0));
GO


CREATE INDEX [IX_UserRoles_RoleId] ON [UserRoles] ([RoleId]);
GO


CREATE UNIQUE INDEX [UQ_UserRoles_UserId_RoleId] ON [UserRoles] ([UserId], [RoleId]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Users_Coordinates] ON [Users] ([Latitude], [Longitude]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_Users_Location] ON [Users] ([City], [District]);
GO


CREATE INDEX [IX_Users_Status] ON [Users] ([Status]) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_Users_Email] ON [Users] ([Email]) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UQ_Users_PhoneNumber] ON [Users] ([PhoneNumber]) WHERE ([PhoneNumber] IS NOT NULL AND [IsDeleted]=(0));
GO


CREATE INDEX [IX_UserSubscriptions_EndDate] ON [UserSubscriptions] ([EndDate]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_UserSubscriptions_SubscriptionPlanId] ON [UserSubscriptions] ([SubscriptionPlanId]);
GO


CREATE INDEX [IX_UserSubscriptions_UserId_Status] ON [UserSubscriptions] ([UserId], [Status]) WHERE ([IsDeleted]=(0));
GO


CREATE UNIQUE INDEX [UX_UserSubscriptions_PaymentTransactionId] ON [UserSubscriptions] ([PaymentTransactionId]) WHERE ([PaymentTransactionId] IS NOT NULL AND [IsDeleted]=(0));
GO


CREATE INDEX [IX_VerificationDocuments_VerificationRequestId] ON [VerificationDocuments] ([VerificationRequestId]);
GO


CREATE INDEX [IX_VerificationRequests_CaregiverCertificateId_Status] ON [VerificationRequests] ([CaregiverCertificateId], [Status]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_VerificationRequests_CaregiverProfileId_Status] ON [VerificationRequests] ([CaregiverProfileId], [Status]) WHERE ([IsDeleted]=(0));
GO


CREATE INDEX [IX_VerificationRequests_ReviewedBy] ON [VerificationRequests] ([ReviewedBy]);
GO


