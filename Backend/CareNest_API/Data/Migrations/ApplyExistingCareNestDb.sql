SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'[dbo].[Users]', N'U') IS NULL
       OR OBJECT_ID(N'[dbo].[Contracts]', N'U') IS NULL
       OR OBJECT_ID(N'[dbo].[BookingRecords]', N'U') IS NULL
    BEGIN
        THROW 50001, 'CareNestDB does not contain the expected existing schema.', 1;
    END;

    IF OBJECT_ID(N'[dbo].[__EFMigrationsHistory]', N'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[__EFMigrationsHistory]
        (
            [MigrationId] nvarchar(150) NOT NULL,
            [ProductVersion] nvarchar(32) NOT NULL,
            CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
        );
    END;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261016184833_InitialExistingSchema'
    )
    BEGIN
        INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion])
        VALUES (N'20261016184833_InitialExistingSchema', N'8.0.23');
    END;

    IF COL_LENGTH(N'dbo.Users', N'FailedLoginCount') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users]
        ADD [FailedLoginCount] int NOT NULL
            CONSTRAINT [DF_Users_FailedLoginCount] DEFAULT (0) WITH VALUES;
    END;

    IF COL_LENGTH(N'dbo.Users', N'LockedUntilUtc') IS NULL
        ALTER TABLE [dbo].[Users] ADD [LockedUntilUtc] datetime2 NULL;

    IF COL_LENGTH(N'dbo.Contracts', N'CaregiverSignedAt') IS NULL
        ALTER TABLE [dbo].[Contracts] ADD [CaregiverSignedAt] datetime2 NULL;

    IF COL_LENGTH(N'dbo.Contracts', N'FamilySignedAt') IS NULL
        ALTER TABLE [dbo].[Contracts] ADD [FamilySignedAt] datetime2 NULL;

    IF COL_LENGTH(N'dbo.BookingRecords', N'AgreedRate') IS NULL
        ALTER TABLE [dbo].[BookingRecords] ADD [AgreedRate] decimal(18, 2) NULL;

    IF COL_LENGTH(N'dbo.BookingRecords', N'CaregiverDeclineReason') IS NULL
        ALTER TABLE [dbo].[BookingRecords] ADD [CaregiverDeclineReason] nvarchar(500) NULL;

    IF COL_LENGTH(N'dbo.BookingRecords', N'CaregiverDeclinedAt') IS NULL
        ALTER TABLE [dbo].[BookingRecords] ADD [CaregiverDeclinedAt] datetime2 NULL;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [dbo].[__EFMigrationsHistory]
        WHERE [MigrationId] = N'20261016184930_AddLoginLockoutAndBookingAgreementFields'
    )
    BEGIN
        INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion])
        VALUES (N'20261016184930_AddLoginLockoutAndBookingAgreementFields', N'8.0.23');
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
