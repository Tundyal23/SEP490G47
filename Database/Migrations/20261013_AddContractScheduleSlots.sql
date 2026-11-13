SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.ContractScheduleSlots', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ContractScheduleSlots
    (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ContractScheduleSlots PRIMARY KEY DEFAULT NEWID(),
        ContractId UNIQUEIDENTIFIER NOT NULL,
        DayOfWeek INT NOT NULL,
        TimeSlot INT NOT NULL,
        CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_ContractScheduleSlots_CreatedAt DEFAULT GETUTCDATE(),
        CreatedBy UNIQUEIDENTIFIER NULL,
        UpdatedAt DATETIME2 NULL,
        UpdatedBy UNIQUEIDENTIFIER NULL,
        IsDeleted BIT NOT NULL CONSTRAINT DF_ContractScheduleSlots_IsDeleted DEFAULT 0,
        CONSTRAINT CK_ContractScheduleSlots_DayOfWeek CHECK (DayOfWeek BETWEEN 0 AND 6),
        CONSTRAINT CK_ContractScheduleSlots_TimeSlot CHECK (TimeSlot BETWEEN 0 AND 3),
        CONSTRAINT FK_ContractScheduleSlots_Contracts FOREIGN KEY (ContractId)
            REFERENCES dbo.Contracts(Id),
        CONSTRAINT FK_ContractScheduleSlots_CreatedBy FOREIGN KEY (CreatedBy)
            REFERENCES dbo.Users(Id),
        CONSTRAINT FK_ContractScheduleSlots_UpdatedBy FOREIGN KEY (UpdatedBy)
            REFERENCES dbo.Users(Id)
    );
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UQ_ContractScheduleSlots' AND object_id = OBJECT_ID(N'dbo.ContractScheduleSlots'))
BEGIN
    CREATE UNIQUE INDEX UQ_ContractScheduleSlots
        ON dbo.ContractScheduleSlots(ContractId, DayOfWeek, TimeSlot)
        WHERE IsDeleted = 0;
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ContractScheduleSlots_ContractId' AND object_id = OBJECT_ID(N'dbo.ContractScheduleSlots'))
BEGIN
    CREATE INDEX IX_ContractScheduleSlots_ContractId
        ON dbo.ContractScheduleSlots(ContractId)
        WHERE IsDeleted = 0;
END;

COMMIT TRANSACTION;
