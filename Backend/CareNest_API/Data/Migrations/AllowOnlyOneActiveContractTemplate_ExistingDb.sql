-- For existing databases managed by SQL scripts rather than EF migrations.
-- Keep the latest active template, matching the booking selection order.
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
BEGIN TRANSACTION;

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.ContractTemplates')
      AND name = N'UQ_ContractTemplates_OneActive'
)
BEGIN
    WITH Ranked AS (
        SELECT Id, ROW_NUMBER() OVER (ORDER BY CreatedAt DESC, Id DESC) AS RowNumber
        FROM dbo.ContractTemplates WITH (UPDLOCK, HOLDLOCK)
        WHERE IsActive = 1 AND IsDeleted = 0
    )
    UPDATE template SET IsActive = 0
    FROM dbo.ContractTemplates AS template
    INNER JOIN Ranked AS ranked ON ranked.Id = template.Id
    WHERE ranked.RowNumber > 1;

    CREATE UNIQUE INDEX UQ_ContractTemplates_OneActive
        ON dbo.ContractTemplates (IsActive)
        WHERE IsActive = 1 AND IsDeleted = 0;
END;

COMMIT TRANSACTION;
