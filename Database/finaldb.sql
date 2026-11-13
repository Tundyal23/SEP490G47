/* Create CareNestDB on a new local SQL Server, then install its schema.
   Run this file once on an empty database before CareNest_SeedComplete_Local.sql. */
USE [master]
GO
IF DB_ID(N'CareNestDB') IS NULL
    CREATE DATABASE [CareNestDB]
GO
USE [CareNestDB]
GO
/****** Object:  Table [dbo].[AuditLogs]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[AuditLogs](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NULL,
	[Action] [nvarchar](100) NOT NULL,
	[EntityType] [nvarchar](50) NULL,
	[EntityId] [uniqueidentifier] NULL,
	[OldValue] [nvarchar](max) NULL,
	[NewValue] [nvarchar](max) NULL,
	[IpAddress] [nvarchar](45) NULL,
	[UserAgent] [nvarchar](500) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_AuditLogs] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[BlogCategories]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[BlogCategories](
	[Id] [uniqueidentifier] NOT NULL,
	[Name] [nvarchar](100) NOT NULL,
	[Slug] [nvarchar](100) NOT NULL,
	[SortOrder] [int] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_BlogCategories] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Blogs]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Blogs](
	[Id] [uniqueidentifier] NOT NULL,
	[Title] [nvarchar](300) NOT NULL,
	[Slug] [nvarchar](300) NOT NULL,
	[Summary] [nvarchar](500) NULL,
	[Content] [nvarchar](max) NOT NULL,
	[ThumbnailUrl] [nvarchar](500) NULL,
	[AuthorUserId] [uniqueidentifier] NOT NULL,
	[CategoryId] [uniqueidentifier] NULL,
	[Status] [int] NOT NULL,
	[ViewCount] [int] NOT NULL,
	[PublishedAt] [datetime2](7) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_Blogs] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[BookingRecords]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[BookingRecords](
	[Id] [uniqueidentifier] NOT NULL,
	[CareApplicationId] [uniqueidentifier] NOT NULL,
	[FamilyProfileId] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[StartDate] [date] NOT NULL,
	[EndDate] [date] NULL,
	[ContractDuration] [int] NULL,
	[Status] [int] NOT NULL,
	[FamilyConfirmedAt] [datetime2](7) NULL,
	[CaregiverConfirmedAt] [datetime2](7) NULL,
	[ContractTemplateId] [uniqueidentifier] NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[AgreedRate] [decimal](18, 2) NULL,
	[CaregiverDeclinedAt] [datetime2](7) NULL,
	[CaregiverDeclineReason] [nvarchar](500) NULL,
 CONSTRAINT [PK_BookingRecords] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareApplications]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CareApplications](
	[Id] [uniqueidentifier] NOT NULL,
	[CareRequestId] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[Status] [int] NOT NULL,
	[RejectionReason] [nvarchar](500) NULL,
	[ReviewedAt] [datetime2](7) NULL,
	[WithdrawnAt] [datetime2](7) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CareApplications] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CaregiverAvailabilities]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CaregiverAvailabilities](
	[Id] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[DayOfWeek] [int] NOT NULL,
	[IsAvailable] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[TimeSlot] [int] NOT NULL,
 CONSTRAINT [PK_CaregiverAvailabilities] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CaregiverCertificates]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CaregiverCertificates](
	[Id] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[Name] [nvarchar](200) NOT NULL,
	[IssuingOrganization] [nvarchar](200) NULL,
	[IssueDate] [date] NULL,
	[ExpiryDate] [date] NULL,
	[CertificateUrl] [nvarchar](500) NULL,
	[VerificationStatus] [int] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CaregiverCertificates] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CaregiverProfiles]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CaregiverProfiles](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[Bio] [nvarchar](2000) NULL,
	[YearsOfExperience] [int] NULL,
	[EducationLevel] [int] NULL,
	[ExpectedRateMin] [decimal](18, 2) NULL,
	[ExpectedRateMax] [decimal](18, 2) NULL,
	[RateType] [int] NOT NULL,
	[MaxTravelDistance] [int] NULL,
	[VerificationStatus] [int] NOT NULL,
	[VerifiedAt] [datetime2](7) NULL,
	[VerifiedBy] [uniqueidentifier] NULL,
	[AverageRating] [decimal](3, 2) NULL,
	[TotalReviews] [int] NOT NULL,
	[ProfileCompleteness] [int] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[Embedding] [nvarchar](max) NULL,
	[EmbeddingUpdatedAt] [datetime2](7) NULL,
 CONSTRAINT [PK_CaregiverProfiles] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CaregiverSkills]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CaregiverSkills](
	[Id] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[SkillId] [uniqueidentifier] NOT NULL,
	[ProficiencyLevel] [int] NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CaregiverSkills] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareRequests]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CareRequests](
	[Id] [uniqueidentifier] NOT NULL,
	[FamilyProfileId] [uniqueidentifier] NOT NULL,
	[Title] [nvarchar](200) NOT NULL,
	[Description] [nvarchar](max) NOT NULL,
	[CareType] [int] NOT NULL,
	[RateMin] [decimal](18, 2) NULL,
	[RateMax] [decimal](18, 2) NULL,
	[RateType] [int] NOT NULL,
	[RateNegotiable] [bit] NOT NULL,
	[NumberOfElders] [int] NULL,
	[Location] [nvarchar](500) NULL,
	[City] [nvarchar](100) NULL,
	[District] [nvarchar](100) NULL,
	[Latitude] [decimal](9, 6) NULL,
	[Longitude] [decimal](9, 6) NULL,
	[Status] [int] NOT NULL,
	[ModerationStatus] [int] NOT NULL,
	[ModerationNote] [nvarchar](500) NULL,
	[ModeratedBy] [uniqueidentifier] NULL,
	[ModeratedAt] [datetime2](7) NULL,
	[ExpiresAt] [datetime2](7) NULL,
	[PublishedAt] [datetime2](7) NULL,
	[ClosedAt] [datetime2](7) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[MinCaregiverAge] [int] NULL,
	[MaxCaregiverAge] [int] NULL,
	[ElderProfileId] [uniqueidentifier] NULL,
	[Embedding] [nvarchar](max) NULL,
	[EmbeddingUpdatedAt] [datetime2](7) NULL,
 CONSTRAINT [PK_CareRequests] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareRequirements]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CareRequirements](
	[Id] [uniqueidentifier] NOT NULL,
	[CareRequestId] [uniqueidentifier] NOT NULL,
	[SkillId] [uniqueidentifier] NOT NULL,
	[IsRequired] [bit] NOT NULL,
	[MinProficiencyLevel] [int] NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CareRequirements] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareScheduleRequirements]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CareScheduleRequirements](
	[Id] [uniqueidentifier] NOT NULL,
	[CareRequestId] [uniqueidentifier] NOT NULL,
	[DayOfWeek] [int] NOT NULL,
	[TimeSlot] [int] NOT NULL,
	[IsRequired] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CareScheduleRequirements] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareTaskEvidences]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CareTaskEvidences](
	[Id] [uniqueidentifier] NOT NULL,
	[CareTaskOccurrenceId] [uniqueidentifier] NOT NULL,
	[MediaType] [tinyint] NOT NULL,
	[StorageProvider] [nvarchar](50) NOT NULL,
	[StorageKey] [nvarchar](500) NOT NULL,
	[FileName] [nvarchar](255) NOT NULL,
	[MimeType] [nvarchar](100) NOT NULL,
	[FileSizeBytes] [bigint] NOT NULL,
	[DurationSeconds] [int] NULL,
	[UploadedAt] [datetime2](7) NOT NULL,
	[UploadedByUserId] [uniqueidentifier] NOT NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CareTaskEvidences] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareTaskOccurrences]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CareTaskOccurrences](
	[Id] [uniqueidentifier] NOT NULL,
	[CareTaskTemplateId] [uniqueidentifier] NOT NULL,
	[ScheduledStartAtUtc] [datetime2](7) NOT NULL,
	[ScheduledEndAtUtc] [datetime2](7) NULL,
	[Status] [tinyint] NOT NULL,
	[ReminderSentAt] [datetime2](7) NULL,
	[CompletedAt] [datetime2](7) NULL,
	[CompletedByUserId] [uniqueidentifier] NULL,
	[CompletionNote] [nvarchar](1000) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CareTaskOccurrences] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareTaskStatusHistories]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CareTaskStatusHistories](
	[Id] [uniqueidentifier] NOT NULL,
	[CareTaskOccurrenceId] [uniqueidentifier] NOT NULL,
	[PreviousStatus] [tinyint] NULL,
	[NewStatus] [tinyint] NOT NULL,
	[ActionType] [nvarchar](50) NOT NULL,
	[Note] [nvarchar](1000) NULL,
	[PerformedByUserId] [uniqueidentifier] NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
 CONSTRAINT [PK_CareTaskStatusHistories] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareTaskTemplates]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CareTaskTemplates](
	[Id] [uniqueidentifier] NOT NULL,
	[ContractId] [uniqueidentifier] NOT NULL,
	[ElderProfileId] [uniqueidentifier] NOT NULL,
	[Title] [nvarchar](200) NOT NULL,
	[Description] [nvarchar](1000) NULL,
	[RepeatPattern] [tinyint] NOT NULL,
	[StartDate] [date] NOT NULL,
	[EndDate] [date] NULL,
	[ScheduledStartTime] [time](0) NOT NULL,
	[ScheduledEndTime] [time](0) NULL,
	[DaysOfWeekMask] [tinyint] NULL,
	[TimeZoneId] [nvarchar](100) NOT NULL,
	[ReminderOffsetMinutes] [int] NOT NULL,
	[IsActive] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CareTaskTemplates] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Consultations]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Consultations](
	[Id] [uniqueidentifier] NOT NULL,
	[CareApplicationId] [uniqueidentifier] NOT NULL,
	[FamilyProfileId] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[ScheduledAt] [datetime2](7) NOT NULL,
	[MeetingLink] [nvarchar](500) NULL,
	[Status] [int] NOT NULL,
	[Notes] [nvarchar](1000) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_Consultations] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ContactRequests]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[ContactRequests](
	[Id] [uniqueidentifier] NOT NULL,
	[FamilyProfileId] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[Message] [nvarchar](1000) NULL,
	[Status] [int] NOT NULL,
	[ResponseMessage] [nvarchar](1000) NULL,
	[RespondedAt] [datetime2](7) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_ContactRequests] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Contracts]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Contracts](
	[Id] [uniqueidentifier] NOT NULL,
	[BookingRecordId] [uniqueidentifier] NOT NULL,
	[ContractTemplateId] [uniqueidentifier] NULL,
	[ContractContent] [nvarchar](max) NOT NULL,
	[SignedByFamily] [bit] NOT NULL,
	[SignedByCaregiver] [bit] NOT NULL,
	[SignedAt] [datetime2](7) NULL,
	[PdfUrl] [nvarchar](500) NULL,
	[Status] [int] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[FamilySignedAt] [datetime2](7) NULL,
	[CaregiverSignedAt] [datetime2](7) NULL,
 CONSTRAINT [PK_Contracts] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ContractScheduleSlots]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[ContractScheduleSlots](
	[Id] [uniqueidentifier] NOT NULL,
	[ContractId] [uniqueidentifier] NOT NULL,
	[DayOfWeek] [int] NOT NULL,
	[TimeSlot] [int] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_ContractScheduleSlots] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ContractTemplates]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[ContractTemplates](
	[Id] [uniqueidentifier] NOT NULL,
	[Name] [nvarchar](200) NOT NULL,
	[Content] [nvarchar](max) NOT NULL,
	[Version] [nvarchar](50) NOT NULL,
	[IsActive] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_ContractTemplates] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ConversationParticipants]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[ConversationParticipants](
	[Id] [uniqueidentifier] NOT NULL,
	[ConversationId] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[JoinedAt] [datetime2](7) NOT NULL,
	[IsHidden] [bit] NOT NULL,
	[IsBlocked] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_ConversationParticipants] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Conversations]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Conversations](
	[Id] [uniqueidentifier] NOT NULL,
	[Type] [int] NOT NULL,
	[Title] [nvarchar](200) NULL,
	[LastMessageAt] [datetime2](7) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_Conversations] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CustomerSupportRequestNotes]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CustomerSupportRequestNotes](
	[Id] [uniqueidentifier] NOT NULL,
	[CustomerSupportRequestId] [uniqueidentifier] NOT NULL,
	[AuthorUserId] [uniqueidentifier] NOT NULL,
	[Content] [nvarchar](max) NOT NULL,
	[IsInternal] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CustomerSupportRequestNotes] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CustomerSupportRequests]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[CustomerSupportRequests](
	[Id] [uniqueidentifier] NOT NULL,
	[RequesterUserId] [uniqueidentifier] NOT NULL,
	[AssignedSupportUserId] [uniqueidentifier] NULL,
	[RelatedEntityId] [uniqueidentifier] NULL,
	[RelatedEntityType] [nvarchar](50) NULL,
	[Category] [nvarchar](50) NOT NULL,
	[Subject] [nvarchar](200) NOT NULL,
	[Description] [nvarchar](max) NOT NULL,
	[Status] [int] NOT NULL,
	[Resolution] [nvarchar](max) NULL,
	[ResolvedAt] [datetime2](7) NULL,
	[ClosedAt] [datetime2](7) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_CustomerSupportRequests] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ElderProfiles]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[ElderProfiles](
	[Id] [uniqueidentifier] NOT NULL,
	[FamilyProfileId] [uniqueidentifier] NOT NULL,
	[SpecialNeeds] [nvarchar](1000) NULL,
	[Notes] [nvarchar](1000) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[Characteristic] [nvarchar](1000) NULL,
	[ElderCareLevel] [tinyint] NULL,
 CONSTRAINT [PK_ElderProfiles] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[FamilyProfiles]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[FamilyProfiles](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[FamilyDescription] [nvarchar](1000) NULL,
	[NumberOfElders] [int] NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_FamilyProfiles] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[FAQs]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[FAQs](
	[Id] [uniqueidentifier] NOT NULL,
	[Question] [nvarchar](500) NOT NULL,
	[Answer] [nvarchar](max) NOT NULL,
	[Category] [nvarchar](100) NULL,
	[SortOrder] [int] NOT NULL,
	[IsActive] [bit] NOT NULL,
	[ViewCount] [int] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_FAQs] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[FavoriteCaregivers]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[FavoriteCaregivers](
	[Id] [uniqueidentifier] NOT NULL,
	[FamilyProfileId] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[Note] [nvarchar](500) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_FavoriteCaregivers] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[FavoriteCareRequests]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[FavoriteCareRequests](
	[Id] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[CareRequestId] [uniqueidentifier] NOT NULL,
	[Note] [nvarchar](500) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_FavoriteCareRequests] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Messages]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Messages](
	[Id] [uniqueidentifier] NOT NULL,
	[ConversationId] [uniqueidentifier] NOT NULL,
	[SenderUserId] [uniqueidentifier] NOT NULL,
	[Content] [nvarchar](max) NOT NULL,
	[MessageType] [int] NOT NULL,
	[AttachmentUrl] [nvarchar](500) NULL,
	[ReadAt] [datetime2](7) NULL,
	[IsDeleted] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[RelatedEntityId] [uniqueidentifier] NULL,
	[RelatedEntityType] [nvarchar](50) NULL,
 CONSTRAINT [PK_Messages] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Notifications]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Notifications](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[Title] [nvarchar](200) NOT NULL,
	[Content] [nvarchar](1000) NOT NULL,
	[Type] [int] NOT NULL,
	[IsRead] [bit] NOT NULL,
	[RelatedEntityId] [uniqueidentifier] NULL,
	[RelatedEntityType] [nvarchar](50) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[ReadAt] [datetime2](7) NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_Notifications] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[OtpCodes]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[OtpCodes](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NULL,
	[Email] [nvarchar](256) NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[Code] [nvarchar](10) NOT NULL,
	[Purpose] [int] NOT NULL,
	[ExpiresAt] [datetime2](7) NOT NULL,
	[IsUsed] [bit] NOT NULL,
	[AttemptCount] [int] NOT NULL,
	[UsedAt] [datetime2](7) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_OtpCodes] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Permissions]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Permissions](
	[Id] [uniqueidentifier] NOT NULL,
	[Code] [nvarchar](100) NOT NULL,
	[Name] [nvarchar](150) NOT NULL,
	[Description] [nvarchar](500) NULL,
	[Module] [nvarchar](100) NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_Permissions] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_Permissions_Code] UNIQUE NONCLUSTERED
(
	[Code] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[RefreshTokens]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[RefreshTokens](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[Token] [nvarchar](500) NOT NULL,
	[JwtId] [nvarchar](256) NOT NULL,
	[ExpiresAt] [datetime2](7) NOT NULL,
	[IsRevoked] [bit] NOT NULL,
	[IsUsed] [bit] NOT NULL,
	[ReplacedByToken] [nvarchar](500) NULL,
	[RevokedAt] [datetime2](7) NULL,
	[CreatedByIp] [nvarchar](45) NULL,
	[RevokedByIp] [nvarchar](45) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_RefreshTokens] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Reports]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Reports](
	[Id] [uniqueidentifier] NOT NULL,
	[ReporterUserId] [uniqueidentifier] NOT NULL,
	[ReportedEntityId] [uniqueidentifier] NOT NULL,
	[ReportedEntityType] [nvarchar](50) NOT NULL,
	[Reason] [nvarchar](500) NOT NULL,
	[Evidence] [nvarchar](max) NULL,
	[Status] [int] NOT NULL,
	[HandledBy] [uniqueidentifier] NULL,
	[HandledAt] [datetime2](7) NULL,
	[Resolution] [nvarchar](1000) NULL,
	[ActionTaken] [nvarchar](200) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[Severity] [int] NOT NULL,
	[EscalatedBy] [uniqueidentifier] NULL,
	[EscalatedAt] [datetime2](7) NULL,
	[EscalationReason] [nvarchar](1000) NULL,
	[ModeratorRecommendation] [nvarchar](1000) NULL,
	[ManagerDecision] [nvarchar](50) NULL,
	[ManagerDecisionNote] [nvarchar](1000) NULL,
	[ManagerDecidedBy] [uniqueidentifier] NULL,
	[ManagerDecidedAt] [datetime2](7) NULL,
 CONSTRAINT [PK_Reports] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Reviews]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Reviews](
	[Id] [uniqueidentifier] NOT NULL,
	[ReviewerUserId] [uniqueidentifier] NOT NULL,
	[RevieweeUserId] [uniqueidentifier] NOT NULL,
	[BookingRecordId] [uniqueidentifier] NOT NULL,
	[Rating] [int] NOT NULL,
	[Comment] [nvarchar](2000) NULL,
	[IsVisible] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_Reviews] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[RoleConsolidationUserRoleBackup]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[RoleConsolidationUserRoleBackup](
	[UserRoleId] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[OldRoleId] [uniqueidentifier] NOT NULL,
	[OldRoleName] [nvarchar](50) NOT NULL,
	[PreviousUserStatus] [int] NOT NULL,
	[PreviousUserIsDeleted] [bit] NOT NULL,
	[MigrationAction] [nvarchar](50) NOT NULL,
	[MigratedAtUtc] [datetime2](7) NOT NULL,
 CONSTRAINT [PK_RoleConsolidationUserRoleBackup] PRIMARY KEY CLUSTERED
(
	[UserRoleId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[RolePermissions]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[RolePermissions](
	[Id] [uniqueidentifier] NOT NULL,
	[RoleId] [uniqueidentifier] NOT NULL,
	[PermissionId] [uniqueidentifier] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_RolePermissions] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_RolePermissions_RoleId_PermissionId] UNIQUE NONCLUSTERED
(
	[RoleId] ASC,
	[PermissionId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Roles]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Roles](
	[Id] [uniqueidentifier] NOT NULL,
	[Name] [nvarchar](50) NOT NULL,
	[Description] [nvarchar](256) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_Roles] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Skills]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Skills](
	[Id] [uniqueidentifier] NOT NULL,
	[Name] [nvarchar](100) NOT NULL,
	[Category] [nvarchar](50) NOT NULL,
	[Description] [nvarchar](500) NULL,
	[SortOrder] [int] NOT NULL,
	[IsActive] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_Skills] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[SubscriptionPlans]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[SubscriptionPlans](
	[Id] [uniqueidentifier] NOT NULL,
	[Name] [nvarchar](100) NOT NULL,
	[Description] [nvarchar](500) NULL,
	[Price] [decimal](18, 2) NOT NULL,
	[DurationDays] [int] NOT NULL,
	[Features] [nvarchar](max) NULL,
	[IsActive] [bit] NOT NULL,
	[SortOrder] [int] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[CanUseRecommendation] [bit] NOT NULL,
 CONSTRAINT [PK_SubscriptionPlans] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[SystemSettings]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[SystemSettings](
	[Id] [uniqueidentifier] NOT NULL,
	[Key] [nvarchar](100) NOT NULL,
	[Value] [nvarchar](max) NOT NULL,
	[Description] [nvarchar](500) NULL,
	[DataType] [nvarchar](50) NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_SystemSettings] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Transactions]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Transactions](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[Amount] [decimal](18, 2) NOT NULL,
	[PaymentGatewayTransactionId] [nvarchar](200) NULL,
	[Status] [int] NOT NULL,
	[Description] [nvarchar](500) NULL,
	[Type] [int] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CompletedAt] [datetime2](7) NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[PaymentProvider] [int] NOT NULL,
	[RowVersion] [timestamp] NOT NULL,
 CONSTRAINT [PK_Transactions] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[UserAccountStatusHistories]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[UserAccountStatusHistories](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[PreviousStatus] [int] NOT NULL,
	[NewStatus] [int] NOT NULL,
	[Reason] [nvarchar](1000) NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NOT NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_UserAccountStatusHistories] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[UserPushDevices]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[UserPushDevices](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[Token] [nvarchar](max) NOT NULL,
	[Platform] [nvarchar](30) NOT NULL,
	[IsActive] [bit] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[LastSeenAt] [datetime2](7) NOT NULL,
	[DeactivatedAt] [datetime2](7) NULL,
	[IsDeleted] [bit] NOT NULL,
	[TokenHash] [char](64) NOT NULL,
 CONSTRAINT [PK_UserPushDevices] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[UserRoles]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[UserRoles](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[RoleId] [uniqueidentifier] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_UserRoles] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Users]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Users](
	[Id] [uniqueidentifier] NOT NULL,
	[Email] [nvarchar](256) NOT NULL,
	[PasswordHash] [nvarchar](500) NULL,
	[FirstName] [nvarchar](100) NOT NULL,
	[LastName] [nvarchar](100) NOT NULL,
	[PhoneNumber] [nvarchar](20) NULL,
	[AvatarUrl] [nvarchar](500) NULL,
	[DateOfBirth] [date] NULL,
	[Gender] [int] NULL,
	[Address] [nvarchar](500) NULL,
	[City] [nvarchar](100) NULL,
	[District] [nvarchar](100) NULL,
	[Ward] [nvarchar](100) NULL,
	[Latitude] [decimal](9, 6) NULL,
	[Longitude] [decimal](9, 6) NULL,
	[Status] [int] NOT NULL,
	[EmailConfirmed] [bit] NOT NULL,
	[PhoneConfirmed] [bit] NOT NULL,
	[AuthProvider] [int] NOT NULL,
	[GoogleId] [nvarchar](100) NULL,
	[LastLoginAt] [datetime2](7) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[FailedLoginCount] [int] NOT NULL,
	[LockedUntilUtc] [datetime2](7) NULL,
 CONSTRAINT [PK_Users] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[UserSubscriptions]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[UserSubscriptions](
	[Id] [uniqueidentifier] NOT NULL,
	[UserId] [uniqueidentifier] NOT NULL,
	[SubscriptionPlanId] [uniqueidentifier] NOT NULL,
	[StartDate] [datetime2](7) NOT NULL,
	[EndDate] [datetime2](7) NOT NULL,
	[Status] [int] NOT NULL,
	[PaymentTransactionId] [uniqueidentifier] NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CancelledAt] [datetime2](7) NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_UserSubscriptions] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[VerificationDocuments]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[VerificationDocuments](
	[Id] [uniqueidentifier] NOT NULL,
	[VerificationRequestId] [uniqueidentifier] NOT NULL,
	[DocumentType] [int] NOT NULL,
	[DocumentUrl] [nvarchar](500) NOT NULL,
	[FileName] [nvarchar](200) NOT NULL,
	[FileSize] [int] NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[ExpiryDate] [datetime2](7) NULL,
 CONSTRAINT [PK_VerificationDocuments] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[VerificationRequests]    Script Date: 13/11/2026 10:44:41 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[VerificationRequests](
	[Id] [uniqueidentifier] NOT NULL,
	[CaregiverProfileId] [uniqueidentifier] NOT NULL,
	[Status] [int] NOT NULL,
	[ReviewedBy] [uniqueidentifier] NULL,
	[ReviewedAt] [datetime2](7) NULL,
	[RejectionReason] [nvarchar](1000) NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
	[RequestType] [int] NOT NULL,
	[CaregiverCertificateId] [uniqueidentifier] NULL,
 CONSTRAINT [PK_VerificationRequests] PRIMARY KEY CLUSTERED
(
	[Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
ALTER TABLE [dbo].[AuditLogs] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[AuditLogs] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[BlogCategories] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[BlogCategories] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Blogs] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Blogs] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[BookingRecords] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[BookingRecords] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CareApplications] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[CareApplications] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CaregiverAvailabilities] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[CaregiverAvailabilities] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsAvailable]
GO
ALTER TABLE [dbo].[CaregiverAvailabilities] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CaregiverCertificates] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[CaregiverCertificates] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CaregiverProfiles] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[CaregiverProfiles] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CaregiverSkills] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[CaregiverSkills] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CareRequests] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[CareRequests] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CareRequirements] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[CareRequirements] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsRequired]
GO
ALTER TABLE [dbo].[CareRequirements] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CareScheduleRequirements] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[CareScheduleRequirements] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsRequired]
GO
ALTER TABLE [dbo].[CareScheduleRequirements] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CareTaskEvidences] ADD  CONSTRAINT [DF_CareTaskEvidences_StorageProvider]  DEFAULT (N'AzureBlob') FOR [StorageProvider]
GO
ALTER TABLE [dbo].[CareTaskEvidences] ADD  CONSTRAINT [DF_CareTaskEvidences_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[CareTaskOccurrences] ADD  CONSTRAINT [DF_CareTaskOccurrences_Status]  DEFAULT ((0)) FOR [Status]
GO
ALTER TABLE [dbo].[CareTaskOccurrences] ADD  CONSTRAINT [DF_CareTaskOccurrences_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[CareTaskTemplates] ADD  CONSTRAINT [DF_CareTaskTemplates_TimeZoneId]  DEFAULT (N'SE Asia Standard Time') FOR [TimeZoneId]
GO
ALTER TABLE [dbo].[CareTaskTemplates] ADD  CONSTRAINT [DF_CareTaskTemplates_ReminderOffsetMinutes]  DEFAULT ((0)) FOR [ReminderOffsetMinutes]
GO
ALTER TABLE [dbo].[CareTaskTemplates] ADD  CONSTRAINT [DF_CareTaskTemplates_IsActive]  DEFAULT ((1)) FOR [IsActive]
GO
ALTER TABLE [dbo].[CareTaskTemplates] ADD  CONSTRAINT [DF_CareTaskTemplates_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[Consultations] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Consultations] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[ContactRequests] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[ContactRequests] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Contracts] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Contracts] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[ContractScheduleSlots] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[ContractScheduleSlots] ADD  CONSTRAINT [DF_ContractScheduleSlots_CreatedAt]  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[ContractScheduleSlots] ADD  CONSTRAINT [DF_ContractScheduleSlots_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[ContractTemplates] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[ContractTemplates] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsActive]
GO
ALTER TABLE [dbo].[ContractTemplates] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[ConversationParticipants] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[ConversationParticipants] ADD  DEFAULT (getutcdate()) FOR [JoinedAt]
GO
ALTER TABLE [dbo].[ConversationParticipants] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Conversations] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Conversations] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CustomerSupportRequestNotes] ADD  CONSTRAINT [DF_CustomerSupportRequestNotes_IsInternal]  DEFAULT ((1)) FOR [IsInternal]
GO
ALTER TABLE [dbo].[CustomerSupportRequestNotes] ADD  CONSTRAINT [DF_CustomerSupportRequestNotes_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CustomerSupportRequestNotes] ADD  CONSTRAINT [DF_CustomerSupportRequestNotes_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[CustomerSupportRequests] ADD  CONSTRAINT [DF_CustomerSupportRequests_Status]  DEFAULT ((0)) FOR [Status]
GO
ALTER TABLE [dbo].[CustomerSupportRequests] ADD  CONSTRAINT [DF_CustomerSupportRequests_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CustomerSupportRequests] ADD  CONSTRAINT [DF_CustomerSupportRequests_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[ElderProfiles] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[ElderProfiles] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[FamilyProfiles] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[FamilyProfiles] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[FAQs] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[FAQs] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsActive]
GO
ALTER TABLE [dbo].[FAQs] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[FavoriteCaregivers] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[FavoriteCaregivers] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[FavoriteCareRequests] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[FavoriteCareRequests] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Messages] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Messages] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Notifications] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Notifications] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[OtpCodes] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[OtpCodes] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Permissions] ADD  CONSTRAINT [DF_Permissions_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Permissions] ADD  CONSTRAINT [DF_Permissions_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[RefreshTokens] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[RefreshTokens] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Reports] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Reports] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Reports] ADD  CONSTRAINT [DF_Reports_Severity]  DEFAULT ((0)) FOR [Severity]
GO
ALTER TABLE [dbo].[Reviews] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Reviews] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsVisible]
GO
ALTER TABLE [dbo].[Reviews] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[RolePermissions] ADD  CONSTRAINT [DF_RolePermissions_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[RolePermissions] ADD  CONSTRAINT [DF_RolePermissions_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[Roles] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Roles] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Skills] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Skills] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsActive]
GO
ALTER TABLE [dbo].[Skills] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[SubscriptionPlans] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[SubscriptionPlans] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsActive]
GO
ALTER TABLE [dbo].[SubscriptionPlans] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[SubscriptionPlans] ADD  DEFAULT ((0)) FOR [CanUseRecommendation]
GO
ALTER TABLE [dbo].[SystemSettings] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[SystemSettings] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Transactions] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Transactions] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Transactions] ADD  CONSTRAINT [DF_Transactions_PaymentProvider]  DEFAULT ((0)) FOR [PaymentProvider]
GO
ALTER TABLE [dbo].[UserAccountStatusHistories] ADD  CONSTRAINT [DF_UserAccountStatusHistories_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[UserAccountStatusHistories] ADD  CONSTRAINT [DF_UserAccountStatusHistories_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[UserPushDevices] ADD  CONSTRAINT [DF_UserPushDevices_Id]  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[UserPushDevices] ADD  CONSTRAINT [DF_UserPushDevices_CreatedAt]  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[UserPushDevices] ADD  CONSTRAINT [DF_UserPushDevices_LastSeenAt]  DEFAULT (getutcdate()) FOR [LastSeenAt]
GO
ALTER TABLE [dbo].[UserRoles] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[UserRoles] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Users] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Users] ADD  DEFAULT ((3)) FOR [Status]
GO
ALTER TABLE [dbo].[Users] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Users] ADD  CONSTRAINT [DF_Users_FailedLoginCount]  DEFAULT ((0)) FOR [FailedLoginCount]
GO
ALTER TABLE [dbo].[UserSubscriptions] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[UserSubscriptions] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[VerificationDocuments] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[VerificationDocuments] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[VerificationRequests] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[VerificationRequests] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[VerificationRequests] ADD  CONSTRAINT [DF_VerificationRequests_RequestType]  DEFAULT ((1)) FOR [RequestType]
GO
ALTER TABLE [dbo].[AuditLogs]  WITH CHECK ADD  CONSTRAINT [FK_AuditLogs_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[AuditLogs] CHECK CONSTRAINT [FK_AuditLogs_Users]
GO
ALTER TABLE [dbo].[Blogs]  WITH CHECK ADD  CONSTRAINT [FK_Blogs_BlogCategories] FOREIGN KEY([CategoryId])
REFERENCES [dbo].[BlogCategories] ([Id])
GO
ALTER TABLE [dbo].[Blogs] CHECK CONSTRAINT [FK_Blogs_BlogCategories]
GO
ALTER TABLE [dbo].[Blogs]  WITH CHECK ADD  CONSTRAINT [FK_Blogs_Users] FOREIGN KEY([AuthorUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[Blogs] CHECK CONSTRAINT [FK_Blogs_Users]
GO
ALTER TABLE [dbo].[BookingRecords]  WITH CHECK ADD  CONSTRAINT [FK_BookingRecords_CareApplications] FOREIGN KEY([CareApplicationId])
REFERENCES [dbo].[CareApplications] ([Id])
GO
ALTER TABLE [dbo].[BookingRecords] CHECK CONSTRAINT [FK_BookingRecords_CareApplications]
GO
ALTER TABLE [dbo].[BookingRecords]  WITH CHECK ADD  CONSTRAINT [FK_BookingRecords_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
GO
ALTER TABLE [dbo].[BookingRecords] CHECK CONSTRAINT [FK_BookingRecords_CaregiverProfiles]
GO
ALTER TABLE [dbo].[BookingRecords]  WITH CHECK ADD  CONSTRAINT [FK_BookingRecords_ContractTemplates] FOREIGN KEY([ContractTemplateId])
REFERENCES [dbo].[ContractTemplates] ([Id])
GO
ALTER TABLE [dbo].[BookingRecords] CHECK CONSTRAINT [FK_BookingRecords_ContractTemplates]
GO
ALTER TABLE [dbo].[BookingRecords]  WITH CHECK ADD  CONSTRAINT [FK_BookingRecords_FamilyProfiles] FOREIGN KEY([FamilyProfileId])
REFERENCES [dbo].[FamilyProfiles] ([Id])
GO
ALTER TABLE [dbo].[BookingRecords] CHECK CONSTRAINT [FK_BookingRecords_FamilyProfiles]
GO
ALTER TABLE [dbo].[CareApplications]  WITH CHECK ADD  CONSTRAINT [FK_CareApplications_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
GO
ALTER TABLE [dbo].[CareApplications] CHECK CONSTRAINT [FK_CareApplications_CaregiverProfiles]
GO
ALTER TABLE [dbo].[CareApplications]  WITH CHECK ADD  CONSTRAINT [FK_CareApplications_CareRequests] FOREIGN KEY([CareRequestId])
REFERENCES [dbo].[CareRequests] ([Id])
GO
ALTER TABLE [dbo].[CareApplications] CHECK CONSTRAINT [FK_CareApplications_CareRequests]
GO
ALTER TABLE [dbo].[CaregiverAvailabilities]  WITH CHECK ADD  CONSTRAINT [FK_CaregiverAvailabilities_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[CaregiverAvailabilities] CHECK CONSTRAINT [FK_CaregiverAvailabilities_CaregiverProfiles]
GO
ALTER TABLE [dbo].[CaregiverCertificates]  WITH CHECK ADD  CONSTRAINT [FK_CaregiverCertificates_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[CaregiverCertificates] CHECK CONSTRAINT [FK_CaregiverCertificates_CaregiverProfiles]
GO
ALTER TABLE [dbo].[CaregiverProfiles]  WITH CHECK ADD  CONSTRAINT [FK_CaregiverProfiles_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[CaregiverProfiles] CHECK CONSTRAINT [FK_CaregiverProfiles_Users]
GO
ALTER TABLE [dbo].[CaregiverProfiles]  WITH CHECK ADD  CONSTRAINT [FK_CaregiverProfiles_VerifiedBy] FOREIGN KEY([VerifiedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CaregiverProfiles] CHECK CONSTRAINT [FK_CaregiverProfiles_VerifiedBy]
GO
ALTER TABLE [dbo].[CaregiverSkills]  WITH CHECK ADD  CONSTRAINT [FK_CaregiverSkills_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[CaregiverSkills] CHECK CONSTRAINT [FK_CaregiverSkills_CaregiverProfiles]
GO
ALTER TABLE [dbo].[CaregiverSkills]  WITH CHECK ADD  CONSTRAINT [FK_CaregiverSkills_Skills] FOREIGN KEY([SkillId])
REFERENCES [dbo].[Skills] ([Id])
GO
ALTER TABLE [dbo].[CaregiverSkills] CHECK CONSTRAINT [FK_CaregiverSkills_Skills]
GO
ALTER TABLE [dbo].[CareRequests]  WITH CHECK ADD  CONSTRAINT [FK_CareRequests_ElderProfiles] FOREIGN KEY([ElderProfileId])
REFERENCES [dbo].[ElderProfiles] ([Id])
GO
ALTER TABLE [dbo].[CareRequests] CHECK CONSTRAINT [FK_CareRequests_ElderProfiles]
GO
ALTER TABLE [dbo].[CareRequests]  WITH CHECK ADD  CONSTRAINT [FK_CareRequests_FamilyProfiles] FOREIGN KEY([FamilyProfileId])
REFERENCES [dbo].[FamilyProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[CareRequests] CHECK CONSTRAINT [FK_CareRequests_FamilyProfiles]
GO
ALTER TABLE [dbo].[CareRequests]  WITH CHECK ADD  CONSTRAINT [FK_CareRequests_ModeratedBy] FOREIGN KEY([ModeratedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CareRequests] CHECK CONSTRAINT [FK_CareRequests_ModeratedBy]
GO
ALTER TABLE [dbo].[CareRequirements]  WITH CHECK ADD  CONSTRAINT [FK_CareRequirements_CareRequests] FOREIGN KEY([CareRequestId])
REFERENCES [dbo].[CareRequests] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[CareRequirements] CHECK CONSTRAINT [FK_CareRequirements_CareRequests]
GO
ALTER TABLE [dbo].[CareRequirements]  WITH CHECK ADD  CONSTRAINT [FK_CareRequirements_Skills] FOREIGN KEY([SkillId])
REFERENCES [dbo].[Skills] ([Id])
GO
ALTER TABLE [dbo].[CareRequirements] CHECK CONSTRAINT [FK_CareRequirements_Skills]
GO
ALTER TABLE [dbo].[CareScheduleRequirements]  WITH CHECK ADD  CONSTRAINT [FK_CareScheduleRequirements_CareRequests] FOREIGN KEY([CareRequestId])
REFERENCES [dbo].[CareRequests] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[CareScheduleRequirements] CHECK CONSTRAINT [FK_CareScheduleRequirements_CareRequests]
GO
ALTER TABLE [dbo].[CareTaskEvidences]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskEvidences_CareTaskOccurrences] FOREIGN KEY([CareTaskOccurrenceId])
REFERENCES [dbo].[CareTaskOccurrences] ([Id])
GO
ALTER TABLE [dbo].[CareTaskEvidences] CHECK CONSTRAINT [FK_CareTaskEvidences_CareTaskOccurrences]
GO
ALTER TABLE [dbo].[CareTaskEvidences]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskEvidences_UploadedBy] FOREIGN KEY([UploadedByUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CareTaskEvidences] CHECK CONSTRAINT [FK_CareTaskEvidences_UploadedBy]
GO
ALTER TABLE [dbo].[CareTaskOccurrences]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskOccurrences_CareTaskTemplates] FOREIGN KEY([CareTaskTemplateId])
REFERENCES [dbo].[CareTaskTemplates] ([Id])
GO
ALTER TABLE [dbo].[CareTaskOccurrences] CHECK CONSTRAINT [FK_CareTaskOccurrences_CareTaskTemplates]
GO
ALTER TABLE [dbo].[CareTaskOccurrences]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskOccurrences_CompletedBy] FOREIGN KEY([CompletedByUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CareTaskOccurrences] CHECK CONSTRAINT [FK_CareTaskOccurrences_CompletedBy]
GO
ALTER TABLE [dbo].[CareTaskOccurrences]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskOccurrences_CreatedBy] FOREIGN KEY([CreatedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CareTaskOccurrences] CHECK CONSTRAINT [FK_CareTaskOccurrences_CreatedBy]
GO
ALTER TABLE [dbo].[CareTaskOccurrences]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskOccurrences_UpdatedBy] FOREIGN KEY([UpdatedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CareTaskOccurrences] CHECK CONSTRAINT [FK_CareTaskOccurrences_UpdatedBy]
GO
ALTER TABLE [dbo].[CareTaskStatusHistories]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskStatusHistories_CareTaskOccurrences] FOREIGN KEY([CareTaskOccurrenceId])
REFERENCES [dbo].[CareTaskOccurrences] ([Id])
GO
ALTER TABLE [dbo].[CareTaskStatusHistories] CHECK CONSTRAINT [FK_CareTaskStatusHistories_CareTaskOccurrences]
GO
ALTER TABLE [dbo].[CareTaskStatusHistories]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskStatusHistories_PerformedBy] FOREIGN KEY([PerformedByUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CareTaskStatusHistories] CHECK CONSTRAINT [FK_CareTaskStatusHistories_PerformedBy]
GO
ALTER TABLE [dbo].[CareTaskTemplates]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskTemplates_Contracts] FOREIGN KEY([ContractId])
REFERENCES [dbo].[Contracts] ([Id])
GO
ALTER TABLE [dbo].[CareTaskTemplates] CHECK CONSTRAINT [FK_CareTaskTemplates_Contracts]
GO
ALTER TABLE [dbo].[CareTaskTemplates]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskTemplates_CreatedBy] FOREIGN KEY([CreatedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CareTaskTemplates] CHECK CONSTRAINT [FK_CareTaskTemplates_CreatedBy]
GO
ALTER TABLE [dbo].[CareTaskTemplates]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskTemplates_ElderProfiles] FOREIGN KEY([ElderProfileId])
REFERENCES [dbo].[ElderProfiles] ([Id])
GO
ALTER TABLE [dbo].[CareTaskTemplates] CHECK CONSTRAINT [FK_CareTaskTemplates_ElderProfiles]
GO
ALTER TABLE [dbo].[CareTaskTemplates]  WITH CHECK ADD  CONSTRAINT [FK_CareTaskTemplates_UpdatedBy] FOREIGN KEY([UpdatedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CareTaskTemplates] CHECK CONSTRAINT [FK_CareTaskTemplates_UpdatedBy]
GO
ALTER TABLE [dbo].[Consultations]  WITH CHECK ADD  CONSTRAINT [FK_Consultations_CareApplications] FOREIGN KEY([CareApplicationId])
REFERENCES [dbo].[CareApplications] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[Consultations] CHECK CONSTRAINT [FK_Consultations_CareApplications]
GO
ALTER TABLE [dbo].[Consultations]  WITH CHECK ADD  CONSTRAINT [FK_Consultations_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
GO
ALTER TABLE [dbo].[Consultations] CHECK CONSTRAINT [FK_Consultations_CaregiverProfiles]
GO
ALTER TABLE [dbo].[Consultations]  WITH CHECK ADD  CONSTRAINT [FK_Consultations_FamilyProfiles] FOREIGN KEY([FamilyProfileId])
REFERENCES [dbo].[FamilyProfiles] ([Id])
GO
ALTER TABLE [dbo].[Consultations] CHECK CONSTRAINT [FK_Consultations_FamilyProfiles]
GO
ALTER TABLE [dbo].[ContactRequests]  WITH CHECK ADD  CONSTRAINT [FK_ContactRequests_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
GO
ALTER TABLE [dbo].[ContactRequests] CHECK CONSTRAINT [FK_ContactRequests_CaregiverProfiles]
GO
ALTER TABLE [dbo].[ContactRequests]  WITH CHECK ADD  CONSTRAINT [FK_ContactRequests_FamilyProfiles] FOREIGN KEY([FamilyProfileId])
REFERENCES [dbo].[FamilyProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[ContactRequests] CHECK CONSTRAINT [FK_ContactRequests_FamilyProfiles]
GO
ALTER TABLE [dbo].[Contracts]  WITH CHECK ADD  CONSTRAINT [FK_Contracts_BookingRecords] FOREIGN KEY([BookingRecordId])
REFERENCES [dbo].[BookingRecords] ([Id])
GO
ALTER TABLE [dbo].[Contracts] CHECK CONSTRAINT [FK_Contracts_BookingRecords]
GO
ALTER TABLE [dbo].[Contracts]  WITH CHECK ADD  CONSTRAINT [FK_Contracts_ContractTemplates] FOREIGN KEY([ContractTemplateId])
REFERENCES [dbo].[ContractTemplates] ([Id])
GO
ALTER TABLE [dbo].[Contracts] CHECK CONSTRAINT [FK_Contracts_ContractTemplates]
GO
ALTER TABLE [dbo].[ContractScheduleSlots]  WITH CHECK ADD  CONSTRAINT [FK_ContractScheduleSlots_Contracts] FOREIGN KEY([ContractId])
REFERENCES [dbo].[Contracts] ([Id])
GO
ALTER TABLE [dbo].[ContractScheduleSlots] CHECK CONSTRAINT [FK_ContractScheduleSlots_Contracts]
GO
ALTER TABLE [dbo].[ContractScheduleSlots]  WITH CHECK ADD  CONSTRAINT [FK_ContractScheduleSlots_CreatedBy] FOREIGN KEY([CreatedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[ContractScheduleSlots] CHECK CONSTRAINT [FK_ContractScheduleSlots_CreatedBy]
GO
ALTER TABLE [dbo].[ContractScheduleSlots]  WITH CHECK ADD  CONSTRAINT [FK_ContractScheduleSlots_UpdatedBy] FOREIGN KEY([UpdatedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[ContractScheduleSlots] CHECK CONSTRAINT [FK_ContractScheduleSlots_UpdatedBy]
GO
ALTER TABLE [dbo].[ConversationParticipants]  WITH CHECK ADD  CONSTRAINT [FK_ConversationParticipants_Conversations] FOREIGN KEY([ConversationId])
REFERENCES [dbo].[Conversations] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[ConversationParticipants] CHECK CONSTRAINT [FK_ConversationParticipants_Conversations]
GO
ALTER TABLE [dbo].[ConversationParticipants]  WITH CHECK ADD  CONSTRAINT [FK_ConversationParticipants_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[ConversationParticipants] CHECK CONSTRAINT [FK_ConversationParticipants_Users]
GO
ALTER TABLE [dbo].[CustomerSupportRequestNotes]  WITH CHECK ADD  CONSTRAINT [FK_CustomerSupportRequestNotes_Author] FOREIGN KEY([AuthorUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CustomerSupportRequestNotes] CHECK CONSTRAINT [FK_CustomerSupportRequestNotes_Author]
GO
ALTER TABLE [dbo].[CustomerSupportRequestNotes]  WITH CHECK ADD  CONSTRAINT [FK_CustomerSupportRequestNotes_Request] FOREIGN KEY([CustomerSupportRequestId])
REFERENCES [dbo].[CustomerSupportRequests] ([Id])
GO
ALTER TABLE [dbo].[CustomerSupportRequestNotes] CHECK CONSTRAINT [FK_CustomerSupportRequestNotes_Request]
GO
ALTER TABLE [dbo].[CustomerSupportRequests]  WITH CHECK ADD  CONSTRAINT [FK_CustomerSupportRequests_AssignedSupport] FOREIGN KEY([AssignedSupportUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CustomerSupportRequests] CHECK CONSTRAINT [FK_CustomerSupportRequests_AssignedSupport]
GO
ALTER TABLE [dbo].[CustomerSupportRequests]  WITH CHECK ADD  CONSTRAINT [FK_CustomerSupportRequests_Requester] FOREIGN KEY([RequesterUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CustomerSupportRequests] CHECK CONSTRAINT [FK_CustomerSupportRequests_Requester]
GO
ALTER TABLE [dbo].[ElderProfiles]  WITH CHECK ADD  CONSTRAINT [FK_ElderProfiles_FamilyProfiles] FOREIGN KEY([FamilyProfileId])
REFERENCES [dbo].[FamilyProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[ElderProfiles] CHECK CONSTRAINT [FK_ElderProfiles_FamilyProfiles]
GO
ALTER TABLE [dbo].[FamilyProfiles]  WITH CHECK ADD  CONSTRAINT [FK_FamilyProfiles_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[FamilyProfiles] CHECK CONSTRAINT [FK_FamilyProfiles_Users]
GO
ALTER TABLE [dbo].[FavoriteCaregivers]  WITH CHECK ADD  CONSTRAINT [FK_FavoriteCaregivers_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
GO
ALTER TABLE [dbo].[FavoriteCaregivers] CHECK CONSTRAINT [FK_FavoriteCaregivers_CaregiverProfiles]
GO
ALTER TABLE [dbo].[FavoriteCaregivers]  WITH CHECK ADD  CONSTRAINT [FK_FavoriteCaregivers_FamilyProfiles] FOREIGN KEY([FamilyProfileId])
REFERENCES [dbo].[FamilyProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[FavoriteCaregivers] CHECK CONSTRAINT [FK_FavoriteCaregivers_FamilyProfiles]
GO
ALTER TABLE [dbo].[FavoriteCareRequests]  WITH CHECK ADD  CONSTRAINT [FK_FavoriteCareRequests_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[FavoriteCareRequests] CHECK CONSTRAINT [FK_FavoriteCareRequests_CaregiverProfiles]
GO
ALTER TABLE [dbo].[FavoriteCareRequests]  WITH CHECK ADD  CONSTRAINT [FK_FavoriteCareRequests_CareRequests] FOREIGN KEY([CareRequestId])
REFERENCES [dbo].[CareRequests] ([Id])
GO
ALTER TABLE [dbo].[FavoriteCareRequests] CHECK CONSTRAINT [FK_FavoriteCareRequests_CareRequests]
GO
ALTER TABLE [dbo].[Messages]  WITH CHECK ADD  CONSTRAINT [FK_Messages_Conversations] FOREIGN KEY([ConversationId])
REFERENCES [dbo].[Conversations] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[Messages] CHECK CONSTRAINT [FK_Messages_Conversations]
GO
ALTER TABLE [dbo].[Messages]  WITH CHECK ADD  CONSTRAINT [FK_Messages_Users] FOREIGN KEY([SenderUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[Messages] CHECK CONSTRAINT [FK_Messages_Users]
GO
ALTER TABLE [dbo].[Notifications]  WITH CHECK ADD  CONSTRAINT [FK_Notifications_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[Notifications] CHECK CONSTRAINT [FK_Notifications_Users]
GO
ALTER TABLE [dbo].[OtpCodes]  WITH CHECK ADD  CONSTRAINT [FK_OtpCodes_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[OtpCodes] CHECK CONSTRAINT [FK_OtpCodes_Users]
GO
ALTER TABLE [dbo].[RefreshTokens]  WITH CHECK ADD  CONSTRAINT [FK_RefreshTokens_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[RefreshTokens] CHECK CONSTRAINT [FK_RefreshTokens_Users]
GO
ALTER TABLE [dbo].[Reports]  WITH CHECK ADD  CONSTRAINT [FK_Reports_EscalatedBy] FOREIGN KEY([EscalatedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[Reports] CHECK CONSTRAINT [FK_Reports_EscalatedBy]
GO
ALTER TABLE [dbo].[Reports]  WITH CHECK ADD  CONSTRAINT [FK_Reports_HandledBy] FOREIGN KEY([HandledBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[Reports] CHECK CONSTRAINT [FK_Reports_HandledBy]
GO
ALTER TABLE [dbo].[Reports]  WITH CHECK ADD  CONSTRAINT [FK_Reports_ManagerDecidedBy] FOREIGN KEY([ManagerDecidedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[Reports] CHECK CONSTRAINT [FK_Reports_ManagerDecidedBy]
GO
ALTER TABLE [dbo].[Reports]  WITH CHECK ADD  CONSTRAINT [FK_Reports_Reporter] FOREIGN KEY([ReporterUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[Reports] CHECK CONSTRAINT [FK_Reports_Reporter]
GO
ALTER TABLE [dbo].[Reviews]  WITH CHECK ADD  CONSTRAINT [FK_Reviews_BookingRecords] FOREIGN KEY([BookingRecordId])
REFERENCES [dbo].[BookingRecords] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[Reviews] CHECK CONSTRAINT [FK_Reviews_BookingRecords]
GO
ALTER TABLE [dbo].[Reviews]  WITH CHECK ADD  CONSTRAINT [FK_Reviews_Reviewee] FOREIGN KEY([RevieweeUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[Reviews] CHECK CONSTRAINT [FK_Reviews_Reviewee]
GO
ALTER TABLE [dbo].[Reviews]  WITH CHECK ADD  CONSTRAINT [FK_Reviews_Reviewer] FOREIGN KEY([ReviewerUserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[Reviews] CHECK CONSTRAINT [FK_Reviews_Reviewer]
GO
ALTER TABLE [dbo].[RolePermissions]  WITH CHECK ADD  CONSTRAINT [FK_RolePermissions_Permissions] FOREIGN KEY([PermissionId])
REFERENCES [dbo].[Permissions] ([Id])
GO
ALTER TABLE [dbo].[RolePermissions] CHECK CONSTRAINT [FK_RolePermissions_Permissions]
GO
ALTER TABLE [dbo].[RolePermissions]  WITH CHECK ADD  CONSTRAINT [FK_RolePermissions_Roles] FOREIGN KEY([RoleId])
REFERENCES [dbo].[Roles] ([Id])
GO
ALTER TABLE [dbo].[RolePermissions] CHECK CONSTRAINT [FK_RolePermissions_Roles]
GO
ALTER TABLE [dbo].[Transactions]  WITH CHECK ADD  CONSTRAINT [FK_Transactions_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[Transactions] CHECK CONSTRAINT [FK_Transactions_Users]
GO
ALTER TABLE [dbo].[UserAccountStatusHistories]  WITH CHECK ADD  CONSTRAINT [FK_UserAccountStatusHistories_ChangedBy] FOREIGN KEY([CreatedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[UserAccountStatusHistories] CHECK CONSTRAINT [FK_UserAccountStatusHistories_ChangedBy]
GO
ALTER TABLE [dbo].[UserAccountStatusHistories]  WITH CHECK ADD  CONSTRAINT [FK_UserAccountStatusHistories_User] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[UserAccountStatusHistories] CHECK CONSTRAINT [FK_UserAccountStatusHistories_User]
GO
ALTER TABLE [dbo].[UserPushDevices]  WITH CHECK ADD  CONSTRAINT [FK_UserPushDevices_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[UserPushDevices] CHECK CONSTRAINT [FK_UserPushDevices_Users]
GO
ALTER TABLE [dbo].[UserRoles]  WITH CHECK ADD  CONSTRAINT [FK_UserRoles_Roles] FOREIGN KEY([RoleId])
REFERENCES [dbo].[Roles] ([Id])
GO
ALTER TABLE [dbo].[UserRoles] CHECK CONSTRAINT [FK_UserRoles_Roles]
GO
ALTER TABLE [dbo].[UserRoles]  WITH CHECK ADD  CONSTRAINT [FK_UserRoles_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[UserRoles] CHECK CONSTRAINT [FK_UserRoles_Users]
GO
ALTER TABLE [dbo].[UserSubscriptions]  WITH CHECK ADD  CONSTRAINT [FK_UserSubscriptions_SubscriptionPlans] FOREIGN KEY([SubscriptionPlanId])
REFERENCES [dbo].[SubscriptionPlans] ([Id])
GO
ALTER TABLE [dbo].[UserSubscriptions] CHECK CONSTRAINT [FK_UserSubscriptions_SubscriptionPlans]
GO
ALTER TABLE [dbo].[UserSubscriptions]  WITH CHECK ADD  CONSTRAINT [FK_UserSubscriptions_Transactions] FOREIGN KEY([PaymentTransactionId])
REFERENCES [dbo].[Transactions] ([Id])
GO
ALTER TABLE [dbo].[UserSubscriptions] CHECK CONSTRAINT [FK_UserSubscriptions_Transactions]
GO
ALTER TABLE [dbo].[UserSubscriptions]  WITH CHECK ADD  CONSTRAINT [FK_UserSubscriptions_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[UserSubscriptions] CHECK CONSTRAINT [FK_UserSubscriptions_Users]
GO
ALTER TABLE [dbo].[VerificationDocuments]  WITH CHECK ADD  CONSTRAINT [FK_VerificationDocuments_VerificationRequests] FOREIGN KEY([VerificationRequestId])
REFERENCES [dbo].[VerificationRequests] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[VerificationDocuments] CHECK CONSTRAINT [FK_VerificationDocuments_VerificationRequests]
GO
ALTER TABLE [dbo].[VerificationRequests]  WITH CHECK ADD  CONSTRAINT [FK_VerificationRequests_CaregiverCertificates] FOREIGN KEY([CaregiverCertificateId])
REFERENCES [dbo].[CaregiverCertificates] ([Id])
GO
ALTER TABLE [dbo].[VerificationRequests] CHECK CONSTRAINT [FK_VerificationRequests_CaregiverCertificates]
GO
ALTER TABLE [dbo].[VerificationRequests]  WITH CHECK ADD  CONSTRAINT [FK_VerificationRequests_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[VerificationRequests] CHECK CONSTRAINT [FK_VerificationRequests_CaregiverProfiles]
GO
ALTER TABLE [dbo].[VerificationRequests]  WITH CHECK ADD  CONSTRAINT [FK_VerificationRequests_Users] FOREIGN KEY([ReviewedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[VerificationRequests] CHECK CONSTRAINT [FK_VerificationRequests_Users]
GO
ALTER TABLE [dbo].[BookingRecords]  WITH CHECK ADD  CONSTRAINT [CK_BookingRecords_Status] CHECK  (([Status]=(2) OR [Status]=(1) OR [Status]=(0)))
GO
ALTER TABLE [dbo].[BookingRecords] CHECK CONSTRAINT [CK_BookingRecords_Status]
GO
ALTER TABLE [dbo].[CareTaskEvidences]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskEvidences_Duration] CHECK  (([DurationSeconds] IS NULL OR [DurationSeconds]>=(0)))
GO
ALTER TABLE [dbo].[CareTaskEvidences] CHECK CONSTRAINT [CK_CareTaskEvidences_Duration]
GO
ALTER TABLE [dbo].[CareTaskEvidences]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskEvidences_FileSize] CHECK  (([FileSizeBytes]>(0)))
GO
ALTER TABLE [dbo].[CareTaskEvidences] CHECK CONSTRAINT [CK_CareTaskEvidences_FileSize]
GO
ALTER TABLE [dbo].[CareTaskEvidences]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskEvidences_MediaType] CHECK  (([MediaType]=(2) OR [MediaType]=(1)))
GO
ALTER TABLE [dbo].[CareTaskEvidences] CHECK CONSTRAINT [CK_CareTaskEvidences_MediaType]
GO
ALTER TABLE [dbo].[CareTaskOccurrences]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskOccurrences_Status] CHECK  (([Status]=(4) OR [Status]=(3) OR [Status]=(2) OR [Status]=(1) OR [Status]=(0)))
GO
ALTER TABLE [dbo].[CareTaskOccurrences] CHECK CONSTRAINT [CK_CareTaskOccurrences_Status]
GO
ALTER TABLE [dbo].[CareTaskOccurrences]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskOccurrences_TimeRange] CHECK  (([ScheduledEndAtUtc] IS NULL OR [ScheduledEndAtUtc]>[ScheduledStartAtUtc]))
GO
ALTER TABLE [dbo].[CareTaskOccurrences] CHECK CONSTRAINT [CK_CareTaskOccurrences_TimeRange]
GO
ALTER TABLE [dbo].[CareTaskStatusHistories]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskStatusHistories_NewStatus] CHECK  (([NewStatus]=(4) OR [NewStatus]=(3) OR [NewStatus]=(2) OR [NewStatus]=(1) OR [NewStatus]=(0)))
GO
ALTER TABLE [dbo].[CareTaskStatusHistories] CHECK CONSTRAINT [CK_CareTaskStatusHistories_NewStatus]
GO
ALTER TABLE [dbo].[CareTaskStatusHistories]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskStatusHistories_PreviousStatus] CHECK  (([PreviousStatus] IS NULL OR ([PreviousStatus]=(4) OR [PreviousStatus]=(3) OR [PreviousStatus]=(2) OR [PreviousStatus]=(1) OR [PreviousStatus]=(0))))
GO
ALTER TABLE [dbo].[CareTaskStatusHistories] CHECK CONSTRAINT [CK_CareTaskStatusHistories_PreviousStatus]
GO
ALTER TABLE [dbo].[CareTaskTemplates]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskTemplates_DateRange] CHECK  (([EndDate] IS NULL OR [EndDate]>=[StartDate]))
GO
ALTER TABLE [dbo].[CareTaskTemplates] CHECK CONSTRAINT [CK_CareTaskTemplates_DateRange]
GO
ALTER TABLE [dbo].[CareTaskTemplates]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskTemplates_DaysOfWeekMask] CHECK  (([DaysOfWeekMask] IS NULL OR [DaysOfWeekMask]>=(1) AND [DaysOfWeekMask]<=(127)))
GO
ALTER TABLE [dbo].[CareTaskTemplates] CHECK CONSTRAINT [CK_CareTaskTemplates_DaysOfWeekMask]
GO
ALTER TABLE [dbo].[CareTaskTemplates]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskTemplates_ReminderOffset] CHECK  (([ReminderOffsetMinutes]>=(0) AND [ReminderOffsetMinutes]<=(1440)))
GO
ALTER TABLE [dbo].[CareTaskTemplates] CHECK CONSTRAINT [CK_CareTaskTemplates_ReminderOffset]
GO
ALTER TABLE [dbo].[CareTaskTemplates]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskTemplates_RepeatPattern] CHECK  (([RepeatPattern]=(2) OR [RepeatPattern]=(1) OR [RepeatPattern]=(0)))
GO
ALTER TABLE [dbo].[CareTaskTemplates] CHECK CONSTRAINT [CK_CareTaskTemplates_RepeatPattern]
GO
ALTER TABLE [dbo].[CareTaskTemplates]  WITH CHECK ADD  CONSTRAINT [CK_CareTaskTemplates_TimeRange] CHECK  (([ScheduledEndTime] IS NULL OR [ScheduledEndTime]>[ScheduledStartTime]))
GO
ALTER TABLE [dbo].[CareTaskTemplates] CHECK CONSTRAINT [CK_CareTaskTemplates_TimeRange]
GO
ALTER TABLE [dbo].[Contracts]  WITH CHECK ADD  CONSTRAINT [CK_Contracts_Status] CHECK  (([Status]=(2) OR [Status]=(1) OR [Status]=(0)))
GO
ALTER TABLE [dbo].[Contracts] CHECK CONSTRAINT [CK_Contracts_Status]
GO
ALTER TABLE [dbo].[ContractScheduleSlots]  WITH CHECK ADD  CONSTRAINT [CK_ContractScheduleSlots_DayOfWeek] CHECK  (([DayOfWeek]>=(0) AND [DayOfWeek]<=(6)))
GO
ALTER TABLE [dbo].[ContractScheduleSlots] CHECK CONSTRAINT [CK_ContractScheduleSlots_DayOfWeek]
GO
ALTER TABLE [dbo].[ContractScheduleSlots]  WITH CHECK ADD  CONSTRAINT [CK_ContractScheduleSlots_TimeSlot] CHECK  (([TimeSlot]>=(0) AND [TimeSlot]<=(3)))
GO
ALTER TABLE [dbo].[ContractScheduleSlots] CHECK CONSTRAINT [CK_ContractScheduleSlots_TimeSlot]
GO
ALTER TABLE [dbo].[CustomerSupportRequests]  WITH CHECK ADD  CONSTRAINT [CK_CustomerSupportRequests_Status] CHECK  (([Status]=(3) OR [Status]=(2) OR [Status]=(1) OR [Status]=(0)))
GO
ALTER TABLE [dbo].[CustomerSupportRequests] CHECK CONSTRAINT [CK_CustomerSupportRequests_Status]
GO
ALTER TABLE [dbo].[Reports]  WITH CHECK ADD  CONSTRAINT [CK_Reports_Severity] CHECK  (([Severity]=(2) OR [Severity]=(1) OR [Severity]=(0)))
GO
ALTER TABLE [dbo].[Reports] CHECK CONSTRAINT [CK_Reports_Severity]
GO
