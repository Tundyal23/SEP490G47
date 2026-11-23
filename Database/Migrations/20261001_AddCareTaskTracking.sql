/*
    CareNest - Care Task Checklist & Progress Tracking

    This migration is safe to run once on both local SQL Server and Azure SQL.
    Media files must be stored in object storage (for example Azure Blob Storage).
    This database only stores their metadata and storage key.

    Status values:
      CareTaskTemplate.RepeatPattern: 1 = Once, 2 = Daily, 3 = Weekly
      CareTaskOccurrence.Status:     0 = Pending, 1 = Completed, 2 = Overdue,
                                     3 = Missed (4 is reserved in older schemas)
      CareTaskEvidence.MediaType:    1 = Image, 2 = Video
*/

SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO

IF OBJECT_ID(N'dbo.CareTaskTemplates', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CareTaskTemplates
    (
        Id uniqueidentifier NOT NULL,
        ContractId uniqueidentifier NOT NULL,
        ElderProfileId uniqueidentifier NOT NULL,
        Title nvarchar(200) NOT NULL,
        Description nvarchar(1000) NULL,
        RepeatPattern tinyint NOT NULL,
        StartDate date NOT NULL,
        EndDate date NULL,
        ScheduledStartTime time(0) NOT NULL,
        ScheduledEndTime time(0) NULL,
        DaysOfWeekMask tinyint NULL,
        TimeZoneId nvarchar(100) NOT NULL
            CONSTRAINT DF_CareTaskTemplates_TimeZoneId DEFAULT N'SE Asia Standard Time',
        ReminderOffsetMinutes int NOT NULL
            CONSTRAINT DF_CareTaskTemplates_ReminderOffsetMinutes DEFAULT 0,
        IsActive bit NOT NULL
            CONSTRAINT DF_CareTaskTemplates_IsActive DEFAULT 1,
        CreatedAt datetime2(7) NOT NULL,
        CreatedBy uniqueidentifier NULL,
        UpdatedAt datetime2(7) NULL,
        UpdatedBy uniqueidentifier NULL,
        IsDeleted bit NOT NULL
            CONSTRAINT DF_CareTaskTemplates_IsDeleted DEFAULT 0,

        CONSTRAINT PK_CareTaskTemplates PRIMARY KEY CLUSTERED (Id),
        CONSTRAINT CK_CareTaskTemplates_RepeatPattern
            CHECK (RepeatPattern IN (1, 2, 3)),
        CONSTRAINT CK_CareTaskTemplates_DateRange
            CHECK (EndDate IS NULL OR EndDate >= StartDate),
        CONSTRAINT CK_CareTaskTemplates_TimeRange
            CHECK (ScheduledEndTime IS NULL OR ScheduledEndTime > ScheduledStartTime),
        CONSTRAINT CK_CareTaskTemplates_ReminderOffset
            CHECK (ReminderOffsetMinutes BETWEEN 0 AND 1440),
        CONSTRAINT CK_CareTaskTemplates_DaysOfWeekMask
            CHECK (DaysOfWeekMask IS NULL OR DaysOfWeekMask BETWEEN 1 AND 127),
        CONSTRAINT FK_CareTaskTemplates_Contracts
            FOREIGN KEY (ContractId) REFERENCES dbo.Contracts(Id),
        CONSTRAINT FK_CareTaskTemplates_ElderProfiles
            FOREIGN KEY (ElderProfileId) REFERENCES dbo.ElderProfiles(Id),
        CONSTRAINT FK_CareTaskTemplates_CreatedBy
            FOREIGN KEY (CreatedBy) REFERENCES dbo.Users(Id),
        CONSTRAINT FK_CareTaskTemplates_UpdatedBy
            FOREIGN KEY (UpdatedBy) REFERENCES dbo.Users(Id)
    );

    CREATE INDEX IX_CareTaskTemplates_ContractId_IsActive
        ON dbo.CareTaskTemplates (ContractId, IsActive)
        WHERE IsDeleted = 0;

    CREATE INDEX IX_CareTaskTemplates_ElderProfileId
        ON dbo.CareTaskTemplates (ElderProfileId)
        WHERE IsDeleted = 0;
END;
GO

IF OBJECT_ID(N'dbo.CareTaskOccurrences', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CareTaskOccurrences
    (
        Id uniqueidentifier NOT NULL,
        CareTaskTemplateId uniqueidentifier NOT NULL,
        ScheduledStartAtUtc datetime2(7) NOT NULL,
        ScheduledEndAtUtc datetime2(7) NULL,
        Status tinyint NOT NULL
            CONSTRAINT DF_CareTaskOccurrences_Status DEFAULT 0,
        ReminderSentAt datetime2(7) NULL,
        CompletedAt datetime2(7) NULL,
        CompletedByUserId uniqueidentifier NULL,
        CompletionNote nvarchar(1000) NULL,
        CreatedAt datetime2(7) NOT NULL,
        CreatedBy uniqueidentifier NULL,
        UpdatedAt datetime2(7) NULL,
        UpdatedBy uniqueidentifier NULL,
        IsDeleted bit NOT NULL
            CONSTRAINT DF_CareTaskOccurrences_IsDeleted DEFAULT 0,

        CONSTRAINT PK_CareTaskOccurrences PRIMARY KEY CLUSTERED (Id),
        CONSTRAINT CK_CareTaskOccurrences_Status
            CHECK (Status IN (0, 1, 2, 3, 4)),
        CONSTRAINT CK_CareTaskOccurrences_TimeRange
            CHECK (ScheduledEndAtUtc IS NULL OR ScheduledEndAtUtc > ScheduledStartAtUtc),
        CONSTRAINT FK_CareTaskOccurrences_CareTaskTemplates
            FOREIGN KEY (CareTaskTemplateId) REFERENCES dbo.CareTaskTemplates(Id),
        CONSTRAINT FK_CareTaskOccurrences_CompletedBy
            FOREIGN KEY (CompletedByUserId) REFERENCES dbo.Users(Id),
        CONSTRAINT FK_CareTaskOccurrences_CreatedBy
            FOREIGN KEY (CreatedBy) REFERENCES dbo.Users(Id),
        CONSTRAINT FK_CareTaskOccurrences_UpdatedBy
            FOREIGN KEY (UpdatedBy) REFERENCES dbo.Users(Id)
    );

    CREATE UNIQUE INDEX UQ_CareTaskOccurrences_Template_ScheduledStart
        ON dbo.CareTaskOccurrences (CareTaskTemplateId, ScheduledStartAtUtc)
        WHERE IsDeleted = 0;

    CREATE INDEX IX_CareTaskOccurrences_Status_ScheduledStart
        ON dbo.CareTaskOccurrences (Status, ScheduledStartAtUtc)
        WHERE IsDeleted = 0;
END;
GO

IF OBJECT_ID(N'dbo.CareTaskEvidences', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CareTaskEvidences
    (
        Id uniqueidentifier NOT NULL,
        CareTaskOccurrenceId uniqueidentifier NOT NULL,
        MediaType tinyint NOT NULL,
        StorageProvider nvarchar(50) NOT NULL
            CONSTRAINT DF_CareTaskEvidences_StorageProvider DEFAULT N'AzureBlob',
        StorageKey nvarchar(500) NOT NULL,
        FileName nvarchar(255) NOT NULL,
        MimeType nvarchar(100) NOT NULL,
        FileSizeBytes bigint NOT NULL,
        DurationSeconds int NULL,
        UploadedAt datetime2(7) NOT NULL,
        UploadedByUserId uniqueidentifier NOT NULL,
        IsDeleted bit NOT NULL
            CONSTRAINT DF_CareTaskEvidences_IsDeleted DEFAULT 0,

        CONSTRAINT PK_CareTaskEvidences PRIMARY KEY CLUSTERED (Id),
        CONSTRAINT CK_CareTaskEvidences_MediaType CHECK (MediaType IN (1, 2)),
        CONSTRAINT CK_CareTaskEvidences_FileSize CHECK (FileSizeBytes > 0),
        CONSTRAINT CK_CareTaskEvidences_Duration
            CHECK (DurationSeconds IS NULL OR DurationSeconds >= 0),
        CONSTRAINT FK_CareTaskEvidences_CareTaskOccurrences
            FOREIGN KEY (CareTaskOccurrenceId) REFERENCES dbo.CareTaskOccurrences(Id),
        CONSTRAINT FK_CareTaskEvidences_UploadedBy
            FOREIGN KEY (UploadedByUserId) REFERENCES dbo.Users(Id)
    );

    CREATE UNIQUE INDEX UQ_CareTaskEvidences_StorageKey
        ON dbo.CareTaskEvidences (StorageProvider, StorageKey)
        WHERE IsDeleted = 0;

    CREATE INDEX IX_CareTaskEvidences_OccurrenceId
        ON dbo.CareTaskEvidences (CareTaskOccurrenceId)
        WHERE IsDeleted = 0;
END;
GO

IF OBJECT_ID(N'dbo.CareTaskStatusHistories', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CareTaskStatusHistories
    (
        Id uniqueidentifier NOT NULL,
        CareTaskOccurrenceId uniqueidentifier NOT NULL,
        PreviousStatus tinyint NULL,
        NewStatus tinyint NOT NULL,
        ActionType nvarchar(50) NOT NULL,
        Note nvarchar(1000) NULL,
        PerformedByUserId uniqueidentifier NULL,
        CreatedAt datetime2(7) NOT NULL,

        CONSTRAINT PK_CareTaskStatusHistories PRIMARY KEY CLUSTERED (Id),
        CONSTRAINT CK_CareTaskStatusHistories_PreviousStatus
            CHECK (PreviousStatus IS NULL OR PreviousStatus IN (0, 1, 2, 3, 4)),
        CONSTRAINT CK_CareTaskStatusHistories_NewStatus
            CHECK (NewStatus IN (0, 1, 2, 3, 4)),
        CONSTRAINT FK_CareTaskStatusHistories_CareTaskOccurrences
            FOREIGN KEY (CareTaskOccurrenceId) REFERENCES dbo.CareTaskOccurrences(Id),
        CONSTRAINT FK_CareTaskStatusHistories_PerformedBy
            FOREIGN KEY (PerformedByUserId) REFERENCES dbo.Users(Id)
    );

    CREATE INDEX IX_CareTaskStatusHistories_Occurrence_CreatedAt
        ON dbo.CareTaskStatusHistories (CareTaskOccurrenceId, CreatedAt DESC);
END;
GO

/* Allow a system chat message to open its related Care Task occurrence. */
IF COL_LENGTH(N'dbo.Messages', N'RelatedEntityId') IS NULL
BEGIN
    ALTER TABLE dbo.Messages ADD RelatedEntityId uniqueidentifier NULL;
END;
GO

IF COL_LENGTH(N'dbo.Messages', N'RelatedEntityType') IS NULL
BEGIN
    ALTER TABLE dbo.Messages ADD RelatedEntityType nvarchar(50) NULL;
END;
GO

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_Messages_RelatedEntity'
      AND object_id = OBJECT_ID(N'dbo.Messages')
)
BEGIN
    CREATE INDEX IX_Messages_RelatedEntity
        ON dbo.Messages (RelatedEntityType, RelatedEntityId)
        WHERE IsDeleted = 0 AND RelatedEntityId IS NOT NULL;
END;
GO

COMMIT TRANSACTION;
GO
