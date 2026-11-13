IF OBJECT_ID(N'[dbo].[UserPushDevices]', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[UserPushDevices]
    (
        [Id] UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_UserPushDevices_Id] DEFAULT (NEWID()),
        [UserId] UNIQUEIDENTIFIER NOT NULL,
        [Token] NVARCHAR(MAX) NOT NULL,
        [TokenHash] CHAR(64) NOT NULL,
        [Platform] NVARCHAR(30) NOT NULL,
        [IsActive] BIT NOT NULL,
        [CreatedAt] DATETIME2 NOT NULL CONSTRAINT [DF_UserPushDevices_CreatedAt] DEFAULT (GETUTCDATE()),
        [LastSeenAt] DATETIME2 NOT NULL CONSTRAINT [DF_UserPushDevices_LastSeenAt] DEFAULT (GETUTCDATE()),
        [DeactivatedAt] DATETIME2 NULL,
        [IsDeleted] BIT NOT NULL,
        CONSTRAINT [PK_UserPushDevices] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_UserPushDevices_Users] FOREIGN KEY ([UserId])
            REFERENCES [dbo].[Users] ([Id]) ON DELETE CASCADE
    );
END;
GO

IF COL_LENGTH(N'[dbo].[UserPushDevices]', N'TokenHash') IS NULL
BEGIN
    ALTER TABLE [dbo].[UserPushDevices]
        ADD [TokenHash] CHAR(64) NULL;
END;
GO

IF COL_LENGTH(N'[dbo].[UserPushDevices]', N'TokenHash') IS NOT NULL
BEGIN
    UPDATE [dbo].[UserPushDevices]
    SET [TokenHash] = CONVERT(CHAR(64), HASHBYTES('SHA2_256', CONVERT(VARBINARY(MAX), [Token])), 2)
    WHERE [TokenHash] IS NULL;

    ALTER TABLE [dbo].[UserPushDevices]
        ALTER COLUMN [TokenHash] CHAR(64) NOT NULL;
END;
GO

IF EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE [name] = N'UQ_UserPushDevices_Token'
      AND [object_id] = OBJECT_ID(N'[dbo].[UserPushDevices]')
)
BEGIN
    DROP INDEX [UQ_UserPushDevices_Token] ON [dbo].[UserPushDevices];
END;
GO

IF COL_LENGTH(N'[dbo].[UserPushDevices]', N'Token') IS NOT NULL
BEGIN
    ALTER TABLE [dbo].[UserPushDevices]
        ALTER COLUMN [Token] NVARCHAR(MAX) NOT NULL;
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE [name] = N'UQ_UserPushDevices_TokenHash'
      AND [object_id] = OBJECT_ID(N'[dbo].[UserPushDevices]')
)
BEGIN
    CREATE UNIQUE INDEX [UQ_UserPushDevices_TokenHash]
        ON [dbo].[UserPushDevices] ([TokenHash])
        WHERE [IsDeleted] = 0;
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE [name] = N'IX_UserPushDevices_UserId_IsActive'
      AND [object_id] = OBJECT_ID(N'[dbo].[UserPushDevices]')
)
BEGIN
    CREATE INDEX [IX_UserPushDevices_UserId_IsActive]
        ON [dbo].[UserPushDevices] ([UserId], [IsActive])
        WHERE [IsDeleted] = 0;
END;
GO
