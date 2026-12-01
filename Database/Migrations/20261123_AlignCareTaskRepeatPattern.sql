/*
    Match the CareTaskRepeatPattern values used by the API and Flutter:
    1 = Once, 2 = Daily, 3 = Weekly.

    Earlier SQL scripts allowed 0, 1, 2 and some seed data used those
    values. Normalize those rows before replacing the check constraint.
    Safe to run again after deployment.
*/
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.CareTaskTemplates', N'U') IS NOT NULL
BEGIN
    IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_CareTaskTemplates_RepeatPattern'
               AND parent_object_id = OBJECT_ID(N'dbo.CareTaskTemplates'))
        ALTER TABLE dbo.CareTaskTemplates DROP CONSTRAINT CK_CareTaskTemplates_RepeatPattern;

    UPDATE dbo.CareTaskTemplates
    SET RepeatPattern = CASE
        WHEN DaysOfWeekMask IS NOT NULL AND RepeatPattern = 2 THEN 3
        WHEN DaysOfWeekMask IS NULL AND RepeatPattern = 1
             AND (EndDate IS NULL OR EndDate > StartDate) THEN 2
        WHEN RepeatPattern = 0 THEN 1
        ELSE RepeatPattern
    END
    WHERE RepeatPattern = 0
       OR (RepeatPattern = 1 AND DaysOfWeekMask IS NULL
           AND (EndDate IS NULL OR EndDate > StartDate))
       OR (RepeatPattern = 2 AND DaysOfWeekMask IS NOT NULL);

    ALTER TABLE dbo.CareTaskTemplates WITH CHECK
        ADD CONSTRAINT CK_CareTaskTemplates_RepeatPattern
        CHECK (RepeatPattern IN (1, 2, 3));
END;

COMMIT TRANSACTION;
