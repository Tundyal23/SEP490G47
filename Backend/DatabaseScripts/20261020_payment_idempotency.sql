/*
    Payment idempotency hardening for CareNest SQL Server.

    Run this script once against the target CareNest database during a maintenance window,
    after taking a backup. It does not contain any PayOS/Casso secrets.

    The validation blocks intentionally stop the script if historical duplicates exist. Resolve
    those rows deliberately before retrying; silently deleting financial records is unsafe.
*/
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF EXISTS
(
    SELECT PaymentGatewayTransactionId
    FROM dbo.Transactions
    WHERE PaymentGatewayTransactionId IS NOT NULL AND IsDeleted = 0
    GROUP BY PaymentGatewayTransactionId
    HAVING COUNT(*) > 1
)
    THROW 51000, 'Duplicate active PaymentGatewayTransactionId values exist. Resolve them before adding the unique index.', 1;

IF EXISTS
(
    SELECT PaymentTransactionId
    FROM dbo.UserSubscriptions
    WHERE PaymentTransactionId IS NOT NULL AND IsDeleted = 0
    GROUP BY PaymentTransactionId
    HAVING COUNT(*) > 1
)
    THROW 51001, 'Duplicate active PaymentTransactionId values exist. Resolve them before adding the unique index.', 1;

IF COL_LENGTH(N'dbo.Transactions', N'RowVersion') IS NULL
    ALTER TABLE dbo.Transactions ADD RowVersion rowversion NOT NULL;

IF EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.UserSubscriptions')
      AND name = N'IX_UserSubscriptions_PaymentTransactionId'
)
    DROP INDEX [IX_UserSubscriptions_PaymentTransactionId] ON dbo.UserSubscriptions;

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Transactions')
      AND name = N'UX_Transactions_PaymentGatewayTransactionId'
)
    CREATE UNIQUE INDEX [UX_Transactions_PaymentGatewayTransactionId]
        ON dbo.Transactions ([PaymentGatewayTransactionId])
        WHERE [PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted] = 0;

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.UserSubscriptions')
      AND name = N'UX_UserSubscriptions_PaymentTransactionId'
)
    CREATE UNIQUE INDEX [UX_UserSubscriptions_PaymentTransactionId]
        ON dbo.UserSubscriptions ([PaymentTransactionId])
        WHERE [PaymentTransactionId] IS NOT NULL AND [IsDeleted] = 0;

COMMIT TRANSACTION;
