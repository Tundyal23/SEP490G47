/*
    CareNest - Booking and Care Arrangement
    Safe to run once on local SQL Server and Azure SQL.

    BookingRecords.Status: 0 = Pending caregiver confirmation, 1 = Confirmed, 2 = Declined
    Contracts.Status:       0 = Pending signatures, 1 = Fully signed, 2 = Cancelled
*/

SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO

IF COL_LENGTH(N'dbo.BookingRecords', N'AgreedRate') IS NULL
    ALTER TABLE dbo.BookingRecords ADD AgreedRate decimal(18, 2) NULL;
GO

IF COL_LENGTH(N'dbo.BookingRecords', N'CaregiverDeclinedAt') IS NULL
    ALTER TABLE dbo.BookingRecords ADD CaregiverDeclinedAt datetime2(7) NULL;
GO

IF COL_LENGTH(N'dbo.BookingRecords', N'CaregiverDeclineReason') IS NULL
    ALTER TABLE dbo.BookingRecords ADD CaregiverDeclineReason nvarchar(500) NULL;
GO

IF COL_LENGTH(N'dbo.Contracts', N'FamilySignedAt') IS NULL
    ALTER TABLE dbo.Contracts ADD FamilySignedAt datetime2(7) NULL;
GO

IF COL_LENGTH(N'dbo.Contracts', N'CaregiverSignedAt') IS NULL
    ALTER TABLE dbo.Contracts ADD CaregiverSignedAt datetime2(7) NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_BookingRecords_Status')
    ALTER TABLE dbo.BookingRecords ADD CONSTRAINT CK_BookingRecords_Status
        CHECK (Status IN (0, 1, 2));
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_Contracts_Status')
    ALTER TABLE dbo.Contracts ADD CONSTRAINT CK_Contracts_Status
        CHECK (Status IN (0, 1, 2));
GO

COMMIT TRANSACTION;
GO
