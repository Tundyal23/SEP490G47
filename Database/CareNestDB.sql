/****** Object:  Database [CareNestDB]    Local SQL Server script generated from the existing local project database baseline ******/
IF DB_ID(N'CareNestDB') IS NULL
BEGIN
    CREATE DATABASE [CareNestDB];
END
GO
USE [CareNestDB]
GO
ALTER DATABASE [CareNestDB] SET COMPATIBILITY_LEVEL = 150
GO
ALTER DATABASE [CareNestDB] SET ANSI_NULL_DEFAULT OFF
GO
ALTER DATABASE [CareNestDB] SET ANSI_NULLS OFF
GO
ALTER DATABASE [CareNestDB] SET ANSI_PADDING OFF
GO
ALTER DATABASE [CareNestDB] SET ANSI_WARNINGS OFF
GO
ALTER DATABASE [CareNestDB] SET ARITHABORT OFF
GO
ALTER DATABASE [CareNestDB] SET AUTO_SHRINK OFF
GO
ALTER DATABASE [CareNestDB] SET AUTO_UPDATE_STATISTICS ON
GO
ALTER DATABASE [CareNestDB] SET CURSOR_CLOSE_ON_COMMIT OFF
GO
ALTER DATABASE [CareNestDB] SET CONCAT_NULL_YIELDS_NULL OFF
GO
ALTER DATABASE [CareNestDB] SET NUMERIC_ROUNDABORT OFF
GO
ALTER DATABASE [CareNestDB] SET QUOTED_IDENTIFIER OFF
GO
ALTER DATABASE [CareNestDB] SET RECURSIVE_TRIGGERS OFF
GO
ALTER DATABASE [CareNestDB] SET AUTO_UPDATE_STATISTICS_ASYNC OFF
GO
ALTER DATABASE [CareNestDB] SET ALLOW_SNAPSHOT_ISOLATION ON
GO
ALTER DATABASE [CareNestDB] SET PARAMETERIZATION SIMPLE
GO
ALTER DATABASE [CareNestDB] SET READ_COMMITTED_SNAPSHOT ON
GO
ALTER DATABASE [CareNestDB] SET MULTI_USER
GO
/****** Object:  Table [dbo].[AuditLogs]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[BlogCategories]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Blogs]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ElderProfiles]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ContactRequests]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Contracts]    Script Date: 4/23/2026 1:14:41 PM ******/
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
 CONSTRAINT [PK_Contracts] PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ContractTemplates]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ConversationParticipants]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Conversations]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[FAQs]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[FavoriteCareRequests]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[FavoriteCaregivers]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[BookingRecords]    Script Date: 4/23/2026 1:14:41 PM ******/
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
 CONSTRAINT [PK_BookingRecords] PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Consultations]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareApplications]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareRequests]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareRequirements]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CareScheduleRequirements]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Messages]    Script Date: 4/23/2026 1:14:41 PM ******/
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
 CONSTRAINT [PK_Messages] PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CaregiverAvailabilities]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CaregiverCertificates]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CaregiverProfiles]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[CaregiverSkills]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Notifications]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[OtpCodes]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[FamilyProfiles]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[RefreshTokens]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Reports]    Script Date: 4/23/2026 1:14:41 PM ******/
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
 CONSTRAINT [PK_Reports] PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Reviews]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Roles]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Skills]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[SubscriptionPlans]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[SystemSettings]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Transactions]    Script Date: 4/23/2026 1:14:41 PM ******/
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
	[PaymentProvider] [int] NOT NULL CONSTRAINT [DF_Transactions_PaymentProvider] DEFAULT ((0)),
	[Description] [nvarchar](500) NULL,
	[Type] [int] NOT NULL,
	[CreatedAt] [datetime2](7) NOT NULL,
	[CompletedAt] [datetime2](7) NULL,
	[CreatedBy] [uniqueidentifier] NULL,
	[UpdatedAt] [datetime2](7) NULL,
	[UpdatedBy] [uniqueidentifier] NULL,
	[IsDeleted] [bit] NOT NULL,
 CONSTRAINT [PK_Transactions] PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[UserRoles]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Users]    Script Date: 4/23/2026 1:14:41 PM ******/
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
 CONSTRAINT [PK_Users] PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[UserSubscriptions]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[VerificationDocuments]    Script Date: 4/23/2026 1:14:41 PM ******/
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
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[VerificationRequests]    Script Date: 4/23/2026 1:14:41 PM ******/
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
 CONSTRAINT [PK_VerificationRequests] PRIMARY KEY CLUSTERED 
(
	[Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [IX_AuditLogs_Action_CreatedAt]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_AuditLogs_Action_CreatedAt] ON [dbo].[AuditLogs]
(
	[Action] ASC,
	[CreatedAt] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_AuditLogs_UserId_CreatedAt]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_AuditLogs_UserId_CreatedAt] ON [dbo].[AuditLogs]
(
	[UserId] ASC,
	[CreatedAt] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ_BlogCategories_Slug]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_BlogCategories_Slug] ON [dbo].[BlogCategories]
(
	[Slug] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Blogs_AuthorUserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Blogs_AuthorUserId] ON [dbo].[Blogs]
(
	[AuthorUserId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Blogs_CategoryId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Blogs_CategoryId] ON [dbo].[Blogs]
(
	[CategoryId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Blogs_Status_PublishedAt]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Blogs_Status_PublishedAt] ON [dbo].[Blogs]
(
	[Status] ASC,
	[PublishedAt] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ_Blogs_Slug]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_Blogs_Slug] ON [dbo].[Blogs]
(
	[Slug] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_ElderProfiles_FamilyProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_ElderProfiles_FamilyProfileId] ON [dbo].[ElderProfiles]
(
	[FamilyProfileId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_ContactRequests_CaregiverProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_ContactRequests_CaregiverProfileId] ON [dbo].[ContactRequests]
(
	[CaregiverProfileId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_ContactRequests_FamilyProfileId_CaregiverProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_ContactRequests_FamilyProfileId_CaregiverProfileId] ON [dbo].[ContactRequests]
(
	[FamilyProfileId] ASC,
	[CaregiverProfileId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Contracts_ContractTemplateId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Contracts_ContractTemplateId] ON [dbo].[Contracts]
(
	[ContractTemplateId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Contracts_BookingRecordId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Contracts_BookingRecordId] ON [dbo].[Contracts]
(
	[BookingRecordId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_ConversationParticipants_UserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_ConversationParticipants_UserId] ON [dbo].[ConversationParticipants]
(
	[UserId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_ConversationParticipants_ConversationId_UserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_ConversationParticipants_ConversationId_UserId] ON [dbo].[ConversationParticipants]
(
	[ConversationId] ASC,
	[UserId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Conversations_LastMessageAt]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Conversations_LastMessageAt] ON [dbo].[Conversations]
(
	[LastMessageAt] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [IX_FAQs_Category_IsActive]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_FAQs_Category_IsActive] ON [dbo].[FAQs]
(
	[Category] ASC,
	[IsActive] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_FavoriteCareRequests_CareRequestId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_FavoriteCareRequests_CareRequestId] ON [dbo].[FavoriteCareRequests]
(
	[CareRequestId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_FavoriteCareRequests_CaregiverProfileId_CareRequestId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_FavoriteCareRequests_CaregiverProfileId_CareRequestId] ON [dbo].[FavoriteCareRequests]
(
	[CaregiverProfileId] ASC,
	[CareRequestId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_FavoriteCaregivers_CaregiverProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_FavoriteCaregivers_CaregiverProfileId] ON [dbo].[FavoriteCaregivers]
(
	[CaregiverProfileId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_FavoriteCaregivers_FamilyProfileId_CaregiverProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_FavoriteCaregivers_FamilyProfileId_CaregiverProfileId] ON [dbo].[FavoriteCaregivers]
(
	[FamilyProfileId] ASC,
	[CaregiverProfileId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_BookingRecords_ContractTemplateId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_BookingRecords_ContractTemplateId] ON [dbo].[BookingRecords]
(
	[ContractTemplateId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_BookingRecords_CareApplicationId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_BookingRecords_CareApplicationId] ON [dbo].[BookingRecords]
(
	[CareApplicationId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_BookingRecords_CaregiverProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_BookingRecords_CaregiverProfileId] ON [dbo].[BookingRecords]
(
	[CaregiverProfileId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_BookingRecords_FamilyProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_BookingRecords_FamilyProfileId] ON [dbo].[BookingRecords]
(
	[FamilyProfileId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_BookingRecords_Status]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_BookingRecords_Status] ON [dbo].[BookingRecords]
(
	[Status] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Consultations_CareApplicationId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Consultations_CareApplicationId] ON [dbo].[Consultations]
(
	[CareApplicationId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Consultations_CaregiverProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Consultations_CaregiverProfileId] ON [dbo].[Consultations]
(
	[CaregiverProfileId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Consultations_FamilyProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Consultations_FamilyProfileId] ON [dbo].[Consultations]
(
	[FamilyProfileId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareApplications_CareRequestId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareApplications_CareRequestId] ON [dbo].[CareApplications]
(
	[CareRequestId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareApplications_CaregiverProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareApplications_CaregiverProfileId] ON [dbo].[CareApplications]
(
	[CaregiverProfileId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareApplications_Status]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareApplications_Status] ON [dbo].[CareApplications]
(
	[Status] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_CareApplications_CareRequestId_CaregiverProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_CareApplications_CareRequestId_CaregiverProfileId] ON [dbo].[CareApplications]
(
	[CareRequestId] ASC,
	[CaregiverProfileId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareRequests_ElderProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequests_ElderProfileId] ON [dbo].[CareRequests]
(
	[ElderProfileId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareRequests_Coordinates]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequests_Coordinates] ON [dbo].[CareRequests]
(
	[Latitude] ASC,
	[Longitude] ASC
)
WHERE ([IsDeleted]=(0) AND [Status]=(1))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [IX_CareRequests_Location]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequests_Location] ON [dbo].[CareRequests]
(
	[City] ASC,
	[District] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareRequests_ModeratedBy]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequests_ModeratedBy] ON [dbo].[CareRequests]
(
	[ModeratedBy] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareRequests_FamilyProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequests_FamilyProfileId] ON [dbo].[CareRequests]
(
	[FamilyProfileId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareRequests_Rate]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequests_Rate] ON [dbo].[CareRequests]
(
	[RateMin] ASC,
	[RateMax] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [IX_CareRequests_Search]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequests_Search] ON [dbo].[CareRequests]
(
	[City] ASC,
	[District] ASC,
	[CreatedAt] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareRequests_Status]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequests_Status] ON [dbo].[CareRequests]
(
	[Status] ASC,
	[ModerationStatus] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareRequests_StatusFilter]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequests_StatusFilter] ON [dbo].[CareRequests]
(
	[Status] ASC,
	[ModerationStatus] ASC,
	[IsDeleted] ASC
)
WHERE ([IsDeleted]=(0) AND [Status]=(1))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareRequirements_CareRequest]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequirements_CareRequest] ON [dbo].[CareRequirements]
(
	[CareRequestId] ASC,
	[IsDeleted] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareRequirements_SkillId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareRequirements_SkillId] ON [dbo].[CareRequirements]
(
	[SkillId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_CareRequirements_CareRequestId_SkillId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_CareRequirements_CareRequestId_SkillId] ON [dbo].[CareRequirements]
(
	[CareRequestId] ASC,
	[SkillId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CareScheduleRequirements_Lookup]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CareScheduleRequirements_Lookup] ON [dbo].[CareScheduleRequirements]
(
	[CareRequestId] ASC,
	[DayOfWeek] ASC,
	[TimeSlot] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_CareScheduleRequirements]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_CareScheduleRequirements] ON [dbo].[CareScheduleRequirements]
(
	[CareRequestId] ASC,
	[DayOfWeek] ASC,
	[TimeSlot] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Messages_ConversationId_CreatedAt]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Messages_ConversationId_CreatedAt] ON [dbo].[Messages]
(
	[ConversationId] ASC,
	[CreatedAt] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Messages_SenderUserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Messages_SenderUserId] ON [dbo].[Messages]
(
	[SenderUserId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverAvailabilities_Lookup]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverAvailabilities_Lookup] ON [dbo].[CaregiverAvailabilities]
(
	[CaregiverProfileId] ASC,
	[DayOfWeek] ASC,
	[TimeSlot] ASC
)
WHERE ([IsDeleted]=(0) AND [IsAvailable]=(1))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_CaregiverAvailabilities_CaregiverProfileId_DayOfWeek_TimeSlot]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_CaregiverAvailabilities_CaregiverProfileId_DayOfWeek_TimeSlot] ON [dbo].[CaregiverAvailabilities]
(
	[CaregiverProfileId] ASC,
	[DayOfWeek] ASC,
	[TimeSlot] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverCertificates_CaregiverProfileId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverCertificates_CaregiverProfileId] ON [dbo].[CaregiverCertificates]
(
	[CaregiverProfileId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverProfiles_AverageRating]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverProfiles_AverageRating] ON [dbo].[CaregiverProfiles]
(
	[AverageRating] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverProfiles_ExpectedRate]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverProfiles_ExpectedRate] ON [dbo].[CaregiverProfiles]
(
	[ExpectedRateMin] ASC,
	[ExpectedRateMax] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverProfiles_Rate]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverProfiles_Rate] ON [dbo].[CaregiverProfiles]
(
	[ExpectedRateMin] ASC,
	[ExpectedRateMax] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverProfiles_UserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverProfiles_UserId] ON [dbo].[CaregiverProfiles]
(
	[UserId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverProfiles_VerificationFilter]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverProfiles_VerificationFilter] ON [dbo].[CaregiverProfiles]
(
	[VerificationStatus] ASC,
	[IsDeleted] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverProfiles_VerificationStatus]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverProfiles_VerificationStatus] ON [dbo].[CaregiverProfiles]
(
	[VerificationStatus] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverProfiles_VerifiedBy]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverProfiles_VerifiedBy] ON [dbo].[CaregiverProfiles]
(
	[VerifiedBy] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_CaregiverProfiles_UserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_CaregiverProfiles_UserId] ON [dbo].[CaregiverProfiles]
(
	[UserId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverSkills_Profile]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverSkills_Profile] ON [dbo].[CaregiverSkills]
(
	[CaregiverProfileId] ASC,
	[IsDeleted] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_CaregiverSkills_SkillId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_CaregiverSkills_SkillId] ON [dbo].[CaregiverSkills]
(
	[SkillId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_CaregiverSkills_CaregiverProfileId_SkillId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_CaregiverSkills_CaregiverProfileId_SkillId] ON [dbo].[CaregiverSkills]
(
	[CaregiverProfileId] ASC,
	[SkillId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Notifications_UserId_IsRead]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Notifications_UserId_IsRead] ON [dbo].[Notifications]
(
	[UserId] ASC,
	[IsRead] ASC,
	[CreatedAt] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_OtpCodes_UserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_OtpCodes_UserId] ON [dbo].[OtpCodes]
(
	[UserId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_FamilyProfiles_UserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_FamilyProfiles_UserId] ON [dbo].[FamilyProfiles]
(
	[UserId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_RefreshTokens_UserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_RefreshTokens_UserId] ON [dbo].[RefreshTokens]
(
	[UserId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ_RefreshTokens_Token]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_RefreshTokens_Token] ON [dbo].[RefreshTokens]
(
	[Token] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [IX_Reports_Entity]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Reports_Entity] ON [dbo].[Reports]
(
	[ReportedEntityType] ASC,
	[ReportedEntityId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Reports_HandledBy]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Reports_HandledBy] ON [dbo].[Reports]
(
	[HandledBy] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Reports_ReporterUserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Reports_ReporterUserId] ON [dbo].[Reports]
(
	[ReporterUserId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Reports_Status_CreatedAt]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Reports_Status_CreatedAt] ON [dbo].[Reports]
(
	[Status] ASC,
	[CreatedAt] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Reviews_BookingRecordId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Reviews_BookingRecordId] ON [dbo].[Reviews]
(
	[BookingRecordId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Reviews_RevieweeUserId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Reviews_RevieweeUserId] ON [dbo].[Reviews]
(
	[RevieweeUserId] ASC,
	[Rating] ASC
)
WHERE ([IsDeleted]=(0) AND [IsVisible]=(1))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_Reviews_ReviewerUserId_BookingRecordId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_Reviews_ReviewerUserId_BookingRecordId] ON [dbo].[Reviews]
(
	[ReviewerUserId] ASC,
	[BookingRecordId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ_Roles_Name]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_Roles_Name] ON [dbo].[Roles]
(
	[Name] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ_Skills_Name]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_Skills_Name] ON [dbo].[Skills]
(
	[Name] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ_SystemSettings_Key]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_SystemSettings_Key] ON [dbo].[SystemSettings]
(
	[Key] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Transactions_Status]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Transactions_Status] ON [dbo].[Transactions]
(
	[Status] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Transactions_UserId_CreatedAt]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Transactions_UserId_CreatedAt] ON [dbo].[Transactions]
(
	[UserId] ASC,
	[CreatedAt] DESC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_UserRoles_RoleId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_UserRoles_RoleId] ON [dbo].[UserRoles]
(
	[RoleId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [UQ_UserRoles_UserId_RoleId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_UserRoles_UserId_RoleId] ON [dbo].[UserRoles]
(
	[UserId] ASC,
	[RoleId] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Users_Coordinates]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Users_Coordinates] ON [dbo].[Users]
(
	[Latitude] ASC,
	[Longitude] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [IX_Users_Location]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Users_Location] ON [dbo].[Users]
(
	[City] ASC,
	[District] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Users_Status]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_Users_Status] ON [dbo].[Users]
(
	[Status] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ_Users_Email]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_Users_Email] ON [dbo].[Users]
(
	[Email] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
/****** Object:  Index [UQ_Users_PhoneNumber]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE UNIQUE NONCLUSTERED INDEX [UQ_Users_PhoneNumber] ON [dbo].[Users]
(
	[PhoneNumber] ASC
)
WHERE ([PhoneNumber] IS NOT NULL AND [IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_UserSubscriptions_EndDate]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_UserSubscriptions_EndDate] ON [dbo].[UserSubscriptions]
(
	[EndDate] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_UserSubscriptions_PaymentTransactionId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_UserSubscriptions_PaymentTransactionId] ON [dbo].[UserSubscriptions]
(
	[PaymentTransactionId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_UserSubscriptions_SubscriptionPlanId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_UserSubscriptions_SubscriptionPlanId] ON [dbo].[UserSubscriptions]
(
	[SubscriptionPlanId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_UserSubscriptions_UserId_Status]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_UserSubscriptions_UserId_Status] ON [dbo].[UserSubscriptions]
(
	[UserId] ASC,
	[Status] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_VerificationDocuments_VerificationRequestId]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_VerificationDocuments_VerificationRequestId] ON [dbo].[VerificationDocuments]
(
	[VerificationRequestId] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_VerificationRequests_CaregiverProfileId_Status]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_VerificationRequests_CaregiverProfileId_Status] ON [dbo].[VerificationRequests]
(
	[CaregiverProfileId] ASC,
	[Status] ASC
)
WHERE ([IsDeleted]=(0))
WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_VerificationRequests_ReviewedBy]    Script Date: 4/23/2026 1:14:41 PM ******/
CREATE NONCLUSTERED INDEX [IX_VerificationRequests_ReviewedBy] ON [dbo].[VerificationRequests]
(
	[ReviewedBy] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, DROP_EXISTING = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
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
ALTER TABLE [dbo].[ElderProfiles] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[ElderProfiles] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[ContactRequests] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[ContactRequests] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Contracts] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Contracts] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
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
ALTER TABLE [dbo].[FAQs] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[FAQs] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsActive]
GO
ALTER TABLE [dbo].[FAQs] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[FavoriteCareRequests] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[FavoriteCareRequests] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[FavoriteCaregivers] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[FavoriteCaregivers] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[BookingRecords] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[BookingRecords] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Consultations] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Consultations] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[CareApplications] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[CareApplications] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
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
ALTER TABLE [dbo].[Messages] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Messages] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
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
ALTER TABLE [dbo].[Notifications] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Notifications] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[OtpCodes] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[OtpCodes] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[FamilyProfiles] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[FamilyProfiles] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[RefreshTokens] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[RefreshTokens] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Reports] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Reports] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Reviews] ADD  DEFAULT (newid()) FOR [Id]
GO
ALTER TABLE [dbo].[Reviews] ADD  DEFAULT (CONVERT([bit],(1))) FOR [IsVisible]
GO
ALTER TABLE [dbo].[Reviews] ADD  DEFAULT (getutcdate()) FOR [CreatedAt]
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
ALTER TABLE [dbo].[ElderProfiles]  WITH CHECK ADD  CONSTRAINT [FK_ElderProfiles_FamilyProfiles] FOREIGN KEY([FamilyProfileId])
REFERENCES [dbo].[FamilyProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[ElderProfiles] CHECK CONSTRAINT [FK_ElderProfiles_FamilyProfiles]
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
ALTER TABLE [dbo].[Contracts]  WITH CHECK ADD  CONSTRAINT [FK_Contracts_ContractTemplates] FOREIGN KEY([ContractTemplateId])
REFERENCES [dbo].[ContractTemplates] ([Id])
GO
ALTER TABLE [dbo].[Contracts] CHECK CONSTRAINT [FK_Contracts_ContractTemplates]
GO
ALTER TABLE [dbo].[Contracts]  WITH CHECK ADD  CONSTRAINT [FK_Contracts_BookingRecords] FOREIGN KEY([BookingRecordId])
REFERENCES [dbo].[BookingRecords] ([Id])
GO
ALTER TABLE [dbo].[Contracts] CHECK CONSTRAINT [FK_Contracts_BookingRecords]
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
ALTER TABLE [dbo].[FavoriteCareRequests]  WITH CHECK ADD  CONSTRAINT [FK_FavoriteCareRequests_CareRequests] FOREIGN KEY([CareRequestId])
REFERENCES [dbo].[CareRequests] ([Id])
GO
ALTER TABLE [dbo].[FavoriteCareRequests] CHECK CONSTRAINT [FK_FavoriteCareRequests_CareRequests]
GO
ALTER TABLE [dbo].[FavoriteCareRequests]  WITH CHECK ADD  CONSTRAINT [FK_FavoriteCareRequests_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[FavoriteCareRequests] CHECK CONSTRAINT [FK_FavoriteCareRequests_CaregiverProfiles]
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
ALTER TABLE [dbo].[BookingRecords]  WITH CHECK ADD  CONSTRAINT [FK_BookingRecords_ContractTemplates] FOREIGN KEY([ContractTemplateId])
REFERENCES [dbo].[ContractTemplates] ([Id])
GO
ALTER TABLE [dbo].[BookingRecords] CHECK CONSTRAINT [FK_BookingRecords_ContractTemplates]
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
ALTER TABLE [dbo].[BookingRecords]  WITH CHECK ADD  CONSTRAINT [FK_BookingRecords_FamilyProfiles] FOREIGN KEY([FamilyProfileId])
REFERENCES [dbo].[FamilyProfiles] ([Id])
GO
ALTER TABLE [dbo].[BookingRecords] CHECK CONSTRAINT [FK_BookingRecords_FamilyProfiles]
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
ALTER TABLE [dbo].[CareApplications]  WITH CHECK ADD  CONSTRAINT [FK_CareApplications_CareRequests] FOREIGN KEY([CareRequestId])
REFERENCES [dbo].[CareRequests] ([Id])
GO
ALTER TABLE [dbo].[CareApplications] CHECK CONSTRAINT [FK_CareApplications_CareRequests]
GO
ALTER TABLE [dbo].[CareApplications]  WITH CHECK ADD  CONSTRAINT [FK_CareApplications_CaregiverProfiles] FOREIGN KEY([CaregiverProfileId])
REFERENCES [dbo].[CaregiverProfiles] ([Id])
GO
ALTER TABLE [dbo].[CareApplications] CHECK CONSTRAINT [FK_CareApplications_CaregiverProfiles]
GO
ALTER TABLE [dbo].[CareRequests]  WITH CHECK ADD  CONSTRAINT [FK_CareRequests_ElderProfiles] FOREIGN KEY([ElderProfileId])
REFERENCES [dbo].[ElderProfiles] ([Id])
GO
ALTER TABLE [dbo].[CareRequests] CHECK CONSTRAINT [FK_CareRequests_ElderProfiles]
GO
ALTER TABLE [dbo].[CareRequests]  WITH CHECK ADD  CONSTRAINT [FK_CareRequests_ModeratedBy] FOREIGN KEY([ModeratedBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[CareRequests] CHECK CONSTRAINT [FK_CareRequests_ModeratedBy]
GO
ALTER TABLE [dbo].[CareRequests]  WITH CHECK ADD  CONSTRAINT [FK_CareRequests_FamilyProfiles] FOREIGN KEY([FamilyProfileId])
REFERENCES [dbo].[FamilyProfiles] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[CareRequests] CHECK CONSTRAINT [FK_CareRequests_FamilyProfiles]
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
ALTER TABLE [dbo].[FamilyProfiles]  WITH CHECK ADD  CONSTRAINT [FK_FamilyProfiles_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[FamilyProfiles] CHECK CONSTRAINT [FK_FamilyProfiles_Users]
GO
ALTER TABLE [dbo].[RefreshTokens]  WITH CHECK ADD  CONSTRAINT [FK_RefreshTokens_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[RefreshTokens] CHECK CONSTRAINT [FK_RefreshTokens_Users]
GO
ALTER TABLE [dbo].[Reports]  WITH CHECK ADD  CONSTRAINT [FK_Reports_HandledBy] FOREIGN KEY([HandledBy])
REFERENCES [dbo].[Users] ([Id])
GO
ALTER TABLE [dbo].[Reports] CHECK CONSTRAINT [FK_Reports_HandledBy]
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
ALTER TABLE [dbo].[Transactions]  WITH CHECK ADD  CONSTRAINT [FK_Transactions_Users] FOREIGN KEY([UserId])
REFERENCES [dbo].[Users] ([Id])
ON DELETE CASCADE
GO
ALTER TABLE [dbo].[Transactions] CHECK CONSTRAINT [FK_Transactions_Users]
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
ALTER DATABASE [CareNestDB] SET  READ_WRITE 
GO


