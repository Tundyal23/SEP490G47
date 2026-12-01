BEGIN TRANSACTION;
DECLARE @var nvarchar(max);
SELECT @var = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Contracts]') AND [c].[name] = N'ContractContent');
IF @var IS NOT NULL EXEC(N'ALTER TABLE [Contracts] DROP CONSTRAINT ' + @var + ';');
ALTER TABLE [Contracts] ALTER COLUMN [ContractContent] nvarchar(max) NOT NULL;

ALTER TABLE [Contracts] ADD [AgreedRateSnapshot] decimal(18,2) NULL;

ALTER TABLE [Contracts] ADD [CaregiverNameSnapshot] nvarchar(201) NULL;

ALTER TABLE [Contracts] ADD [EndDateSnapshot] date NULL;

ALTER TABLE [Contracts] ADD [FamilyNameSnapshot] nvarchar(201) NULL;

ALTER TABLE [Contracts] ADD [RateTypeSnapshot] int NULL;

ALTER TABLE [Contracts] ADD [StartDateSnapshot] date NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261201044955_AddContractPartyAndTermsSnapshots', N'10.0.15');

COMMIT;
GO

