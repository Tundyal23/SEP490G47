SET NOCOUNT ON; SET XACT_ABORT ON;
IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS' THROW 51400,'Wrong server.',1;

IF DB_NAME()<>N'CareNestDB_Rehearsal_20261023_202657' OR DB_NAME()=N'CareNestDB' THROW 51407,'Rehearsal database only; original is forbidden.',1;
IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'CareNest.RehearsalRunId' AND CONVERT(nvarchar(128),value)=N'20261023_202657')
 THROW 51408,'Rehearsal marker mismatch.',1;

/* PROPOSAL ONLY. No statement in this file has been executed against a database.
 Scope: payment delta from the repository's 2026-10-13 snapshot, not a full upgrade
 from Database/CareNestDB.sql (39 tables). No role/seed changes or column resizing.
 Default execution is blocked. After explicit human approval, backup and restore-test,
 review Database_Verify.sql output and fill in the guards below. Stop application
 writers during the maintenance window; index builds and rowversion may block writes.
 PaymentProvider=0 means legacy/unknown, never an inferred payment provider.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET LOCK_TIMEOUT 15000;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;

DECLARE @ExecuteApprovedMigration bit=1;
DECLARE @BaselineAndBackupReviewed bit=1;
DECLARE @ExpectedServerName nvarchar(128)=N'Duxgn\SQLEXPRESS'; -- copy verified @@SERVERNAME
DECLARE @ExpectedDatabaseName sysname=N'CareNestDB_Rehearsal_20261023_202657';
DECLARE @AllowLegacyProviderInitialization bit=0; -- separate approval for existing rows
IF @ExecuteApprovedMigration<>1
BEGIN
 SELECT N'PROPOSAL_ONLY_NO_CHANGES' Result,N'Explicit approval and verified baseline are required.' Details;
 RETURN;
END;
IF @BaselineAndBackupReviewed<>1 OR @ExpectedServerName IS NULL
 THROW 51200,'Baseline verification, backup/restore test, and exact server name are required.',1;
IF ISNULL(CONVERT(nvarchar(128),@@SERVERNAME),N'')<>@ExpectedServerName OR DB_NAME()<>@ExpectedDatabaseName
 THROW 51201,'Wrong server or database; no changes allowed.',1;
IF @@TRANCOUNT<>0 THROW 51202,'Run as a standalone transaction.',1;
IF COALESCE(HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','VIEW DEFINITION'),0)<>1
 THROW 51203,'Complete metadata visibility is required.',1;

BEGIN TRY
 BEGIN TRANSACTION;
 DECLARE @LockResult int;
 EXEC @LockResult=sys.sp_getapplock @Resource=N'CareNest:reviewed-payment-migration',@LockMode=N'Exclusive',@LockOwner=N'Transaction',@LockTimeout=15000;
 IF @LockResult<0 THROW 51204,'Could not acquire migration lock.',1;

 DECLARE @BaselineDifferences TABLE(TableName sysname,ColumnName sysname);
 -- Validate all 50 snapshot tables and every baseline column before changing schema.
 ;WITH Expected(TableName,ColumnName,TypeName,ByteLength,PrecisionValue,ScaleValue,IsNullable) AS (SELECT * FROM (VALUES
    (N'AuditLogs', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'AuditLogs', N'UserId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'AuditLogs', N'Action', N'nvarchar', 200, 0, 0, 0),
    (N'AuditLogs', N'EntityType', N'nvarchar', 100, 0, 0, 1),
    (N'AuditLogs', N'EntityId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'AuditLogs', N'OldValue', N'nvarchar', -1, 0, 0, 1),
    (N'AuditLogs', N'NewValue', N'nvarchar', -1, 0, 0, 1),
    (N'AuditLogs', N'IpAddress', N'nvarchar', 90, 0, 0, 1),
    (N'AuditLogs', N'UserAgent', N'nvarchar', 1000, 0, 0, 1),
    (N'AuditLogs', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'AuditLogs', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'BlogCategories', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'BlogCategories', N'Name', N'nvarchar', 200, 0, 0, 0),
    (N'BlogCategories', N'Slug', N'nvarchar', 200, 0, 0, 0),
    (N'BlogCategories', N'SortOrder', N'int', 0, 0, 0, 0),
    (N'BlogCategories', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'BlogCategories', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'BlogCategories', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'BlogCategories', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'BlogCategories', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Blogs', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Blogs', N'Title', N'nvarchar', 600, 0, 0, 0),
    (N'Blogs', N'Slug', N'nvarchar', 600, 0, 0, 0),
    (N'Blogs', N'Summary', N'nvarchar', 1000, 0, 0, 1),
    (N'Blogs', N'Content', N'nvarchar', -1, 0, 0, 0),
    (N'Blogs', N'ThumbnailUrl', N'nvarchar', 1000, 0, 0, 1),
    (N'Blogs', N'AuthorUserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Blogs', N'CategoryId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Blogs', N'Status', N'int', 0, 0, 0, 0),
    (N'Blogs', N'ViewCount', N'int', 0, 0, 0, 0),
    (N'Blogs', N'PublishedAt', N'datetime2', 0, 0, 7, 1),
    (N'Blogs', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Blogs', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Blogs', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Blogs', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Blogs', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'BookingRecords', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'BookingRecords', N'CareApplicationId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'BookingRecords', N'FamilyProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'BookingRecords', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'BookingRecords', N'StartDate', N'date', 0, 0, 0, 0),
    (N'BookingRecords', N'EndDate', N'date', 0, 0, 0, 1),
    (N'BookingRecords', N'ContractDuration', N'int', 0, 0, 0, 1),
    (N'BookingRecords', N'Status', N'int', 0, 0, 0, 0),
    (N'BookingRecords', N'FamilyConfirmedAt', N'datetime2', 0, 0, 7, 1),
    (N'BookingRecords', N'CaregiverConfirmedAt', N'datetime2', 0, 0, 7, 1),
    (N'BookingRecords', N'ContractTemplateId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'BookingRecords', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'BookingRecords', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'BookingRecords', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'BookingRecords', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'BookingRecords', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'BookingRecords', N'AgreedRate', N'decimal', 0, 18, 2, 1),
    (N'BookingRecords', N'CaregiverDeclinedAt', N'datetime2', 0, 0, 7, 1),
    (N'BookingRecords', N'CaregiverDeclineReason', N'nvarchar', 1000, 0, 0, 1),
    (N'CareApplications', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareApplications', N'CareRequestId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareApplications', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareApplications', N'Status', N'int', 0, 0, 0, 0),
    (N'CareApplications', N'RejectionReason', N'nvarchar', 1000, 0, 0, 1),
    (N'CareApplications', N'ReviewedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareApplications', N'WithdrawnAt', N'datetime2', 0, 0, 7, 1),
    (N'CareApplications', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CareApplications', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareApplications', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareApplications', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareApplications', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CaregiverAvailabilities', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CaregiverAvailabilities', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CaregiverAvailabilities', N'DayOfWeek', N'int', 0, 0, 0, 0),
    (N'CaregiverAvailabilities', N'IsAvailable', N'bit', 0, 0, 0, 0),
    (N'CaregiverAvailabilities', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CaregiverAvailabilities', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CaregiverAvailabilities', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CaregiverAvailabilities', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CaregiverAvailabilities', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CaregiverAvailabilities', N'TimeSlot', N'int', 0, 0, 0, 0),
    (N'CaregiverCertificates', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CaregiverCertificates', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CaregiverCertificates', N'Name', N'nvarchar', 400, 0, 0, 0),
    (N'CaregiverCertificates', N'IssuingOrganization', N'nvarchar', 400, 0, 0, 1),
    (N'CaregiverCertificates', N'IssueDate', N'date', 0, 0, 0, 1),
    (N'CaregiverCertificates', N'ExpiryDate', N'date', 0, 0, 0, 1),
    (N'CaregiverCertificates', N'CertificateUrl', N'nvarchar', 1000, 0, 0, 1),
    (N'CaregiverCertificates', N'VerificationStatus', N'int', 0, 0, 0, 0),
    (N'CaregiverCertificates', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CaregiverCertificates', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CaregiverCertificates', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CaregiverCertificates', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CaregiverCertificates', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CaregiverProfiles', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CaregiverProfiles', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CaregiverProfiles', N'Bio', N'nvarchar', 4000, 0, 0, 1),
    (N'CaregiverProfiles', N'YearsOfExperience', N'int', 0, 0, 0, 1),
    (N'CaregiverProfiles', N'EducationLevel', N'int', 0, 0, 0, 1),
    (N'CaregiverProfiles', N'ExpectedRateMin', N'decimal', 0, 18, 2, 1),
    (N'CaregiverProfiles', N'ExpectedRateMax', N'decimal', 0, 18, 2, 1),
    (N'CaregiverProfiles', N'RateType', N'int', 0, 0, 0, 0),
    (N'CaregiverProfiles', N'MaxTravelDistance', N'int', 0, 0, 0, 1),
    (N'CaregiverProfiles', N'VerificationStatus', N'int', 0, 0, 0, 0),
    (N'CaregiverProfiles', N'VerifiedAt', N'datetime2', 0, 0, 7, 1),
    (N'CaregiverProfiles', N'VerifiedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CaregiverProfiles', N'AverageRating', N'decimal', 0, 3, 2, 1),
    (N'CaregiverProfiles', N'TotalReviews', N'int', 0, 0, 0, 0),
    (N'CaregiverProfiles', N'ProfileCompleteness', N'int', 0, 0, 0, 0),
    (N'CaregiverProfiles', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CaregiverProfiles', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CaregiverProfiles', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CaregiverProfiles', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CaregiverProfiles', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CaregiverProfiles', N'Embedding', N'nvarchar', -1, 0, 0, 1),
    (N'CaregiverProfiles', N'EmbeddingUpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CaregiverSkills', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CaregiverSkills', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CaregiverSkills', N'SkillId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CaregiverSkills', N'ProficiencyLevel', N'int', 0, 0, 0, 1),
    (N'CaregiverSkills', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CaregiverSkills', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CaregiverSkills', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CaregiverSkills', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CaregiverSkills', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CareRequests', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareRequests', N'FamilyProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareRequests', N'Title', N'nvarchar', 400, 0, 0, 0),
    (N'CareRequests', N'Description', N'nvarchar', -1, 0, 0, 0),
    (N'CareRequests', N'CareType', N'int', 0, 0, 0, 0),
    (N'CareRequests', N'RateMin', N'decimal', 0, 18, 2, 1),
    (N'CareRequests', N'RateMax', N'decimal', 0, 18, 2, 1),
    (N'CareRequests', N'RateType', N'int', 0, 0, 0, 0),
    (N'CareRequests', N'RateNegotiable', N'bit', 0, 0, 0, 0),
    (N'CareRequests', N'NumberOfElders', N'int', 0, 0, 0, 1),
    (N'CareRequests', N'Location', N'nvarchar', 1000, 0, 0, 1),
    (N'CareRequests', N'City', N'nvarchar', 200, 0, 0, 1),
    (N'CareRequests', N'District', N'nvarchar', 200, 0, 0, 1),
    (N'CareRequests', N'Latitude', N'decimal', 0, 9, 6, 1),
    (N'CareRequests', N'Longitude', N'decimal', 0, 9, 6, 1),
    (N'CareRequests', N'Status', N'int', 0, 0, 0, 0),
    (N'CareRequests', N'ModerationStatus', N'int', 0, 0, 0, 0),
    (N'CareRequests', N'ModerationNote', N'nvarchar', 1000, 0, 0, 1),
    (N'CareRequests', N'ModeratedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareRequests', N'ModeratedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareRequests', N'ExpiresAt', N'datetime2', 0, 0, 7, 1),
    (N'CareRequests', N'PublishedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareRequests', N'ClosedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareRequests', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CareRequests', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareRequests', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareRequests', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareRequests', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CareRequests', N'MinCaregiverAge', N'int', 0, 0, 0, 1),
    (N'CareRequests', N'MaxCaregiverAge', N'int', 0, 0, 0, 1),
    (N'CareRequests', N'ElderProfileId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareRequests', N'Embedding', N'nvarchar', -1, 0, 0, 1),
    (N'CareRequests', N'EmbeddingUpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareRequirements', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareRequirements', N'CareRequestId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareRequirements', N'SkillId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareRequirements', N'IsRequired', N'bit', 0, 0, 0, 0),
    (N'CareRequirements', N'MinProficiencyLevel', N'int', 0, 0, 0, 1),
    (N'CareRequirements', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CareRequirements', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareRequirements', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareRequirements', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareRequirements', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CareScheduleRequirements', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareScheduleRequirements', N'CareRequestId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareScheduleRequirements', N'DayOfWeek', N'int', 0, 0, 0, 0),
    (N'CareScheduleRequirements', N'TimeSlot', N'int', 0, 0, 0, 0),
    (N'CareScheduleRequirements', N'IsRequired', N'bit', 0, 0, 0, 0),
    (N'CareScheduleRequirements', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CareScheduleRequirements', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareScheduleRequirements', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareScheduleRequirements', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareScheduleRequirements', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CareTaskEvidences', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskEvidences', N'CareTaskOccurrenceId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskEvidences', N'MediaType', N'tinyint', 0, 0, 0, 0),
    (N'CareTaskEvidences', N'StorageProvider', N'nvarchar', 100, 0, 0, 0),
    (N'CareTaskEvidences', N'StorageKey', N'nvarchar', 1000, 0, 0, 0),
    (N'CareTaskEvidences', N'FileName', N'nvarchar', 510, 0, 0, 0),
    (N'CareTaskEvidences', N'MimeType', N'nvarchar', 200, 0, 0, 0),
    (N'CareTaskEvidences', N'FileSizeBytes', N'bigint', 0, 0, 0, 0),
    (N'CareTaskEvidences', N'DurationSeconds', N'int', 0, 0, 0, 1),
    (N'CareTaskEvidences', N'UploadedAt', N'datetime2', 0, 0, 7, 0),
    (N'CareTaskEvidences', N'UploadedByUserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskEvidences', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CareTaskOccurrences', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskOccurrences', N'CareTaskTemplateId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskOccurrences', N'ScheduledStartAtUtc', N'datetime2', 0, 0, 7, 0),
    (N'CareTaskOccurrences', N'ScheduledEndAtUtc', N'datetime2', 0, 0, 7, 1),
    (N'CareTaskOccurrences', N'Status', N'tinyint', 0, 0, 0, 0),
    (N'CareTaskOccurrences', N'ReminderSentAt', N'datetime2', 0, 0, 7, 1),
    (N'CareTaskOccurrences', N'CompletedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareTaskOccurrences', N'CompletedByUserId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareTaskOccurrences', N'CompletionNote', N'nvarchar', 2000, 0, 0, 1),
    (N'CareTaskOccurrences', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CareTaskOccurrences', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareTaskOccurrences', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareTaskOccurrences', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareTaskOccurrences', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CareTaskStatusHistories', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskStatusHistories', N'CareTaskOccurrenceId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskStatusHistories', N'PreviousStatus', N'tinyint', 0, 0, 0, 1),
    (N'CareTaskStatusHistories', N'NewStatus', N'tinyint', 0, 0, 0, 0),
    (N'CareTaskStatusHistories', N'ActionType', N'nvarchar', 100, 0, 0, 0),
    (N'CareTaskStatusHistories', N'Note', N'nvarchar', 2000, 0, 0, 1),
    (N'CareTaskStatusHistories', N'PerformedByUserId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareTaskStatusHistories', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CareTaskTemplates', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskTemplates', N'ContractId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskTemplates', N'ElderProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CareTaskTemplates', N'Title', N'nvarchar', 400, 0, 0, 0),
    (N'CareTaskTemplates', N'Description', N'nvarchar', 2000, 0, 0, 1),
    (N'CareTaskTemplates', N'RepeatPattern', N'tinyint', 0, 0, 0, 0),
    (N'CareTaskTemplates', N'StartDate', N'date', 0, 0, 0, 0),
    (N'CareTaskTemplates', N'EndDate', N'date', 0, 0, 0, 1),
    (N'CareTaskTemplates', N'ScheduledStartTime', N'time', 0, 0, 0, 0),
    (N'CareTaskTemplates', N'ScheduledEndTime', N'time', 0, 0, 0, 1),
    (N'CareTaskTemplates', N'DaysOfWeekMask', N'tinyint', 0, 0, 0, 1),
    (N'CareTaskTemplates', N'TimeZoneId', N'nvarchar', 200, 0, 0, 0),
    (N'CareTaskTemplates', N'ReminderOffsetMinutes', N'int', 0, 0, 0, 0),
    (N'CareTaskTemplates', N'IsActive', N'bit', 0, 0, 0, 0),
    (N'CareTaskTemplates', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CareTaskTemplates', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareTaskTemplates', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CareTaskTemplates', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CareTaskTemplates', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Consultations', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Consultations', N'CareApplicationId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Consultations', N'FamilyProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Consultations', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Consultations', N'ScheduledAt', N'datetime2', 0, 0, 7, 0),
    (N'Consultations', N'MeetingLink', N'nvarchar', 1000, 0, 0, 1),
    (N'Consultations', N'Status', N'int', 0, 0, 0, 0),
    (N'Consultations', N'Notes', N'nvarchar', 2000, 0, 0, 1),
    (N'Consultations', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Consultations', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Consultations', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Consultations', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Consultations', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'ContactRequests', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ContactRequests', N'FamilyProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ContactRequests', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ContactRequests', N'Message', N'nvarchar', 2000, 0, 0, 1),
    (N'ContactRequests', N'Status', N'int', 0, 0, 0, 0),
    (N'ContactRequests', N'ResponseMessage', N'nvarchar', 2000, 0, 0, 1),
    (N'ContactRequests', N'RespondedAt', N'datetime2', 0, 0, 7, 1),
    (N'ContactRequests', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'ContactRequests', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ContactRequests', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'ContactRequests', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ContactRequests', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Contracts', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Contracts', N'BookingRecordId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Contracts', N'ContractTemplateId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Contracts', N'ContractContent', N'nvarchar', -1, 0, 0, 0),
    (N'Contracts', N'SignedByFamily', N'bit', 0, 0, 0, 0),
    (N'Contracts', N'SignedByCaregiver', N'bit', 0, 0, 0, 0),
    (N'Contracts', N'SignedAt', N'datetime2', 0, 0, 7, 1),
    (N'Contracts', N'PdfUrl', N'nvarchar', 1000, 0, 0, 1),
    (N'Contracts', N'Status', N'int', 0, 0, 0, 0),
    (N'Contracts', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Contracts', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Contracts', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Contracts', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Contracts', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Contracts', N'FamilySignedAt', N'datetime2', 0, 0, 7, 1),
    (N'Contracts', N'CaregiverSignedAt', N'datetime2', 0, 0, 7, 1),
    (N'ContractScheduleSlots', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ContractScheduleSlots', N'ContractId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ContractScheduleSlots', N'DayOfWeek', N'int', 0, 0, 0, 0),
    (N'ContractScheduleSlots', N'TimeSlot', N'int', 0, 0, 0, 0),
    (N'ContractScheduleSlots', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'ContractScheduleSlots', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ContractScheduleSlots', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'ContractScheduleSlots', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ContractScheduleSlots', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'ContractTemplates', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ContractTemplates', N'Name', N'nvarchar', 400, 0, 0, 0),
    (N'ContractTemplates', N'Content', N'nvarchar', -1, 0, 0, 0),
    (N'ContractTemplates', N'Version', N'nvarchar', 100, 0, 0, 0),
    (N'ContractTemplates', N'IsActive', N'bit', 0, 0, 0, 0),
    (N'ContractTemplates', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'ContractTemplates', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ContractTemplates', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'ContractTemplates', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ContractTemplates', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'ConversationParticipants', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ConversationParticipants', N'ConversationId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ConversationParticipants', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ConversationParticipants', N'JoinedAt', N'datetime2', 0, 0, 7, 0),
    (N'ConversationParticipants', N'IsHidden', N'bit', 0, 0, 0, 0),
    (N'ConversationParticipants', N'IsBlocked', N'bit', 0, 0, 0, 0),
    (N'ConversationParticipants', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'ConversationParticipants', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ConversationParticipants', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'ConversationParticipants', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ConversationParticipants', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Conversations', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Conversations', N'Type', N'int', 0, 0, 0, 0),
    (N'Conversations', N'Title', N'nvarchar', 400, 0, 0, 1),
    (N'Conversations', N'LastMessageAt', N'datetime2', 0, 0, 7, 1),
    (N'Conversations', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Conversations', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Conversations', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Conversations', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Conversations', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CustomerSupportRequestNotes', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CustomerSupportRequestNotes', N'CustomerSupportRequestId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CustomerSupportRequestNotes', N'AuthorUserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CustomerSupportRequestNotes', N'Content', N'nvarchar', -1, 0, 0, 0),
    (N'CustomerSupportRequestNotes', N'IsInternal', N'bit', 0, 0, 0, 0),
    (N'CustomerSupportRequestNotes', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CustomerSupportRequestNotes', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CustomerSupportRequestNotes', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CustomerSupportRequestNotes', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CustomerSupportRequestNotes', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'CustomerSupportRequests', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CustomerSupportRequests', N'RequesterUserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'CustomerSupportRequests', N'AssignedSupportUserId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CustomerSupportRequests', N'RelatedEntityId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CustomerSupportRequests', N'RelatedEntityType', N'nvarchar', 100, 0, 0, 1),
    (N'CustomerSupportRequests', N'Category', N'nvarchar', 100, 0, 0, 0),
    (N'CustomerSupportRequests', N'Subject', N'nvarchar', 400, 0, 0, 0),
    (N'CustomerSupportRequests', N'Description', N'nvarchar', -1, 0, 0, 0),
    (N'CustomerSupportRequests', N'Status', N'int', 0, 0, 0, 0),
    (N'CustomerSupportRequests', N'Resolution', N'nvarchar', -1, 0, 0, 1),
    (N'CustomerSupportRequests', N'ResolvedAt', N'datetime2', 0, 0, 7, 1),
    (N'CustomerSupportRequests', N'ClosedAt', N'datetime2', 0, 0, 7, 1),
    (N'CustomerSupportRequests', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'CustomerSupportRequests', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CustomerSupportRequests', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'CustomerSupportRequests', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'CustomerSupportRequests', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'ElderProfiles', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ElderProfiles', N'FamilyProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'ElderProfiles', N'SpecialNeeds', N'nvarchar', 2000, 0, 0, 1),
    (N'ElderProfiles', N'Notes', N'nvarchar', 2000, 0, 0, 1),
    (N'ElderProfiles', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'ElderProfiles', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ElderProfiles', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'ElderProfiles', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'ElderProfiles', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'ElderProfiles', N'Characteristic', N'nvarchar', 2000, 0, 0, 1),
    (N'ElderProfiles', N'ElderCareLevel', N'tinyint', 0, 0, 0, 1),
    (N'FamilyProfiles', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'FamilyProfiles', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'FamilyProfiles', N'FamilyDescription', N'nvarchar', 2000, 0, 0, 1),
    (N'FamilyProfiles', N'NumberOfElders', N'int', 0, 0, 0, 1),
    (N'FamilyProfiles', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'FamilyProfiles', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'FamilyProfiles', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'FamilyProfiles', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'FamilyProfiles', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'FAQs', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'FAQs', N'Question', N'nvarchar', 1000, 0, 0, 0),
    (N'FAQs', N'Answer', N'nvarchar', -1, 0, 0, 0),
    (N'FAQs', N'Category', N'nvarchar', 200, 0, 0, 1),
    (N'FAQs', N'SortOrder', N'int', 0, 0, 0, 0),
    (N'FAQs', N'IsActive', N'bit', 0, 0, 0, 0),
    (N'FAQs', N'ViewCount', N'int', 0, 0, 0, 0),
    (N'FAQs', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'FAQs', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'FAQs', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'FAQs', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'FAQs', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'FavoriteCaregivers', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'FavoriteCaregivers', N'FamilyProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'FavoriteCaregivers', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'FavoriteCaregivers', N'Note', N'nvarchar', 1000, 0, 0, 1),
    (N'FavoriteCaregivers', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'FavoriteCaregivers', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'FavoriteCaregivers', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'FavoriteCaregivers', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'FavoriteCaregivers', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'FavoriteCareRequests', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'FavoriteCareRequests', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'FavoriteCareRequests', N'CareRequestId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'FavoriteCareRequests', N'Note', N'nvarchar', 1000, 0, 0, 1),
    (N'FavoriteCareRequests', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'FavoriteCareRequests', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'FavoriteCareRequests', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'FavoriteCareRequests', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'FavoriteCareRequests', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Messages', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Messages', N'ConversationId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Messages', N'SenderUserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Messages', N'Content', N'nvarchar', -1, 0, 0, 0),
    (N'Messages', N'MessageType', N'int', 0, 0, 0, 0),
    (N'Messages', N'AttachmentUrl', N'nvarchar', 1000, 0, 0, 1),
    (N'Messages', N'ReadAt', N'datetime2', 0, 0, 7, 1),
    (N'Messages', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Messages', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Messages', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Messages', N'RelatedEntityId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Messages', N'RelatedEntityType', N'nvarchar', 100, 0, 0, 1),
    (N'Notifications', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Notifications', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Notifications', N'Title', N'nvarchar', 400, 0, 0, 0),
    (N'Notifications', N'Content', N'nvarchar', 2000, 0, 0, 0),
    (N'Notifications', N'Type', N'int', 0, 0, 0, 0),
    (N'Notifications', N'IsRead', N'bit', 0, 0, 0, 0),
    (N'Notifications', N'RelatedEntityId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Notifications', N'RelatedEntityType', N'nvarchar', 100, 0, 0, 1),
    (N'Notifications', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Notifications', N'ReadAt', N'datetime2', 0, 0, 7, 1),
    (N'Notifications', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Notifications', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Notifications', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Notifications', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'OtpCodes', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'OtpCodes', N'UserId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'OtpCodes', N'Email', N'nvarchar', 512, 0, 0, 1),
    (N'OtpCodes', N'PhoneNumber', N'nvarchar', 40, 0, 0, 1),
    (N'OtpCodes', N'Code', N'nvarchar', 20, 0, 0, 0),
    (N'OtpCodes', N'Purpose', N'int', 0, 0, 0, 0),
    (N'OtpCodes', N'ExpiresAt', N'datetime2', 0, 0, 7, 0),
    (N'OtpCodes', N'IsUsed', N'bit', 0, 0, 0, 0),
    (N'OtpCodes', N'AttemptCount', N'int', 0, 0, 0, 0),
    (N'OtpCodes', N'UsedAt', N'datetime2', 0, 0, 7, 1),
    (N'OtpCodes', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'OtpCodes', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'OtpCodes', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'OtpCodes', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'OtpCodes', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Permissions', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Permissions', N'Code', N'nvarchar', 200, 0, 0, 0),
    (N'Permissions', N'Name', N'nvarchar', 300, 0, 0, 0),
    (N'Permissions', N'Description', N'nvarchar', 1000, 0, 0, 1),
    (N'Permissions', N'Module', N'nvarchar', 200, 0, 0, 0),
    (N'Permissions', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Permissions', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Permissions', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Permissions', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Permissions', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'RefreshTokens', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'RefreshTokens', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'RefreshTokens', N'Token', N'nvarchar', 1000, 0, 0, 0),
    (N'RefreshTokens', N'JwtId', N'nvarchar', 512, 0, 0, 0),
    (N'RefreshTokens', N'ExpiresAt', N'datetime2', 0, 0, 7, 0),
    (N'RefreshTokens', N'IsRevoked', N'bit', 0, 0, 0, 0),
    (N'RefreshTokens', N'IsUsed', N'bit', 0, 0, 0, 0),
    (N'RefreshTokens', N'ReplacedByToken', N'nvarchar', 1000, 0, 0, 1),
    (N'RefreshTokens', N'RevokedAt', N'datetime2', 0, 0, 7, 1),
    (N'RefreshTokens', N'CreatedByIp', N'nvarchar', 90, 0, 0, 1),
    (N'RefreshTokens', N'RevokedByIp', N'nvarchar', 90, 0, 0, 1),
    (N'RefreshTokens', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'RefreshTokens', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'RefreshTokens', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'RefreshTokens', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'RefreshTokens', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Reports', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Reports', N'ReporterUserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Reports', N'ReportedEntityId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Reports', N'ReportedEntityType', N'nvarchar', 100, 0, 0, 0),
    (N'Reports', N'Reason', N'nvarchar', 1000, 0, 0, 0),
    (N'Reports', N'Evidence', N'nvarchar', -1, 0, 0, 1),
    (N'Reports', N'Status', N'int', 0, 0, 0, 0),
    (N'Reports', N'HandledBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Reports', N'HandledAt', N'datetime2', 0, 0, 7, 1),
    (N'Reports', N'Resolution', N'nvarchar', 2000, 0, 0, 1),
    (N'Reports', N'ActionTaken', N'nvarchar', 400, 0, 0, 1),
    (N'Reports', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Reports', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Reports', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Reports', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Reports', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Reports', N'Severity', N'int', 0, 0, 0, 0),
    (N'Reports', N'EscalatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Reports', N'EscalatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Reports', N'EscalationReason', N'nvarchar', 2000, 0, 0, 1),
    (N'Reports', N'ModeratorRecommendation', N'nvarchar', 2000, 0, 0, 1),
    (N'Reports', N'ManagerDecision', N'nvarchar', 100, 0, 0, 1),
    (N'Reports', N'ManagerDecisionNote', N'nvarchar', 2000, 0, 0, 1),
    (N'Reports', N'ManagerDecidedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Reports', N'ManagerDecidedAt', N'datetime2', 0, 0, 7, 1),
    (N'Reviews', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Reviews', N'ReviewerUserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Reviews', N'RevieweeUserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Reviews', N'BookingRecordId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Reviews', N'Rating', N'int', 0, 0, 0, 0),
    (N'Reviews', N'Comment', N'nvarchar', 4000, 0, 0, 1),
    (N'Reviews', N'IsVisible', N'bit', 0, 0, 0, 0),
    (N'Reviews', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Reviews', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Reviews', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Reviews', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Reviews', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'RoleConsolidationUserRoleBackup', N'UserRoleId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'RoleConsolidationUserRoleBackup', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'RoleConsolidationUserRoleBackup', N'OldRoleId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'RoleConsolidationUserRoleBackup', N'OldRoleName', N'nvarchar', 100, 0, 0, 0),
    (N'RoleConsolidationUserRoleBackup', N'PreviousUserStatus', N'int', 0, 0, 0, 0),
    (N'RoleConsolidationUserRoleBackup', N'PreviousUserIsDeleted', N'bit', 0, 0, 0, 0),
    (N'RoleConsolidationUserRoleBackup', N'MigrationAction', N'nvarchar', 100, 0, 0, 0),
    (N'RoleConsolidationUserRoleBackup', N'MigratedAtUtc', N'datetime2', 0, 0, 7, 0),
    (N'RolePermissions', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'RolePermissions', N'RoleId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'RolePermissions', N'PermissionId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'RolePermissions', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'RolePermissions', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'RolePermissions', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'RolePermissions', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'RolePermissions', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Roles', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Roles', N'Name', N'nvarchar', 100, 0, 0, 0),
    (N'Roles', N'Description', N'nvarchar', 512, 0, 0, 1),
    (N'Roles', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Roles', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Roles', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Roles', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Roles', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Skills', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Skills', N'Name', N'nvarchar', 200, 0, 0, 0),
    (N'Skills', N'Category', N'nvarchar', 100, 0, 0, 0),
    (N'Skills', N'Description', N'nvarchar', 1000, 0, 0, 1),
    (N'Skills', N'SortOrder', N'int', 0, 0, 0, 0),
    (N'Skills', N'IsActive', N'bit', 0, 0, 0, 0),
    (N'Skills', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Skills', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Skills', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Skills', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Skills', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'SubscriptionPlans', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'SubscriptionPlans', N'Name', N'nvarchar', 200, 0, 0, 0),
    (N'SubscriptionPlans', N'Description', N'nvarchar', 1000, 0, 0, 1),
    (N'SubscriptionPlans', N'Price', N'decimal', 0, 18, 2, 0),
    (N'SubscriptionPlans', N'DurationDays', N'int', 0, 0, 0, 0),
    (N'SubscriptionPlans', N'Features', N'nvarchar', -1, 0, 0, 1),
    (N'SubscriptionPlans', N'IsActive', N'bit', 0, 0, 0, 0),
    (N'SubscriptionPlans', N'SortOrder', N'int', 0, 0, 0, 0),
    (N'SubscriptionPlans', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'SubscriptionPlans', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'SubscriptionPlans', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'SubscriptionPlans', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'SubscriptionPlans', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'SubscriptionPlans', N'CanUseRecommendation', N'bit', 0, 0, 0, 0),
    (N'SystemSettings', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'SystemSettings', N'Key', N'nvarchar', 200, 0, 0, 0),
    (N'SystemSettings', N'Value', N'nvarchar', -1, 0, 0, 0),
    (N'SystemSettings', N'Description', N'nvarchar', 1000, 0, 0, 1),
    (N'SystemSettings', N'DataType', N'nvarchar', 100, 0, 0, 0),
    (N'SystemSettings', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'SystemSettings', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'SystemSettings', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'SystemSettings', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'SystemSettings', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Transactions', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Transactions', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Transactions', N'Amount', N'decimal', 0, 18, 2, 0),
    (N'Transactions', N'PaymentGatewayTransactionId', N'nvarchar', 400, 0, 0, 1),
    (N'Transactions', N'Status', N'int', 0, 0, 0, 0),
    (N'Transactions', N'Description', N'nvarchar', 1000, 0, 0, 1),
    (N'Transactions', N'Type', N'int', 0, 0, 0, 0),
    (N'Transactions', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Transactions', N'CompletedAt', N'datetime2', 0, 0, 7, 1),
    (N'Transactions', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Transactions', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Transactions', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Transactions', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'UserAccountStatusHistories', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'UserAccountStatusHistories', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'UserAccountStatusHistories', N'PreviousStatus', N'int', 0, 0, 0, 0),
    (N'UserAccountStatusHistories', N'NewStatus', N'int', 0, 0, 0, 0),
    (N'UserAccountStatusHistories', N'Reason', N'nvarchar', 2000, 0, 0, 0),
    (N'UserAccountStatusHistories', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'UserAccountStatusHistories', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 0),
    (N'UserAccountStatusHistories', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'UserAccountStatusHistories', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'UserAccountStatusHistories', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'UserRoles', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'UserRoles', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'UserRoles', N'RoleId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'UserRoles', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'UserRoles', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'UserRoles', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'UserRoles', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'UserRoles', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Users', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'Users', N'Email', N'nvarchar', 512, 0, 0, 0),
    (N'Users', N'PasswordHash', N'nvarchar', 1000, 0, 0, 1),
    (N'Users', N'FirstName', N'nvarchar', 200, 0, 0, 0),
    (N'Users', N'LastName', N'nvarchar', 200, 0, 0, 0),
    (N'Users', N'PhoneNumber', N'nvarchar', 40, 0, 0, 1),
    (N'Users', N'AvatarUrl', N'nvarchar', 1000, 0, 0, 1),
    (N'Users', N'DateOfBirth', N'date', 0, 0, 0, 1),
    (N'Users', N'Gender', N'int', 0, 0, 0, 1),
    (N'Users', N'Address', N'nvarchar', 1000, 0, 0, 1),
    (N'Users', N'City', N'nvarchar', 200, 0, 0, 1),
    (N'Users', N'District', N'nvarchar', 200, 0, 0, 1),
    (N'Users', N'Ward', N'nvarchar', 200, 0, 0, 1),
    (N'Users', N'Latitude', N'decimal', 0, 9, 6, 1),
    (N'Users', N'Longitude', N'decimal', 0, 9, 6, 1),
    (N'Users', N'Status', N'int', 0, 0, 0, 0),
    (N'Users', N'EmailConfirmed', N'bit', 0, 0, 0, 0),
    (N'Users', N'PhoneConfirmed', N'bit', 0, 0, 0, 0),
    (N'Users', N'AuthProvider', N'int', 0, 0, 0, 0),
    (N'Users', N'GoogleId', N'nvarchar', 200, 0, 0, 1),
    (N'Users', N'LastLoginAt', N'datetime2', 0, 0, 7, 1),
    (N'Users', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'Users', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Users', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'Users', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'Users', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'Users', N'FailedLoginCount', N'int', 0, 0, 0, 0),
    (N'Users', N'LockedUntilUtc', N'datetime2', 0, 0, 7, 1),
    (N'UserSubscriptions', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'UserSubscriptions', N'UserId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'UserSubscriptions', N'SubscriptionPlanId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'UserSubscriptions', N'StartDate', N'datetime2', 0, 0, 7, 0),
    (N'UserSubscriptions', N'EndDate', N'datetime2', 0, 0, 7, 0),
    (N'UserSubscriptions', N'Status', N'int', 0, 0, 0, 0),
    (N'UserSubscriptions', N'PaymentTransactionId', N'uniqueidentifier', 0, 0, 0, 1),
    (N'UserSubscriptions', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'UserSubscriptions', N'CancelledAt', N'datetime2', 0, 0, 7, 1),
    (N'UserSubscriptions', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'UserSubscriptions', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'UserSubscriptions', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'UserSubscriptions', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'VerificationDocuments', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'VerificationDocuments', N'VerificationRequestId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'VerificationDocuments', N'DocumentType', N'int', 0, 0, 0, 0),
    (N'VerificationDocuments', N'DocumentUrl', N'nvarchar', 1000, 0, 0, 0),
    (N'VerificationDocuments', N'FileName', N'nvarchar', 400, 0, 0, 0),
    (N'VerificationDocuments', N'FileSize', N'int', 0, 0, 0, 1),
    (N'VerificationDocuments', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'VerificationDocuments', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'VerificationDocuments', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'VerificationDocuments', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'VerificationDocuments', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'VerificationDocuments', N'ExpiryDate', N'datetime2', 0, 0, 7, 1),
    (N'VerificationRequests', N'Id', N'uniqueidentifier', 0, 0, 0, 0),
    (N'VerificationRequests', N'CaregiverProfileId', N'uniqueidentifier', 0, 0, 0, 0),
    (N'VerificationRequests', N'Status', N'int', 0, 0, 0, 0),
    (N'VerificationRequests', N'ReviewedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'VerificationRequests', N'ReviewedAt', N'datetime2', 0, 0, 7, 1),
    (N'VerificationRequests', N'RejectionReason', N'nvarchar', 2000, 0, 0, 1),
    (N'VerificationRequests', N'CreatedAt', N'datetime2', 0, 0, 7, 0),
    (N'VerificationRequests', N'CreatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'VerificationRequests', N'UpdatedAt', N'datetime2', 0, 0, 7, 1),
    (N'VerificationRequests', N'UpdatedBy', N'uniqueidentifier', 0, 0, 0, 1),
    (N'VerificationRequests', N'IsDeleted', N'bit', 0, 0, 0, 0),
    (N'VerificationRequests', N'RequestType', N'int', 0, 0, 0, 0),
    (N'VerificationRequests', N'CaregiverCertificateId', N'uniqueidentifier', 0, 0, 0, 1)
) v(TableName,ColumnName,TypeName,ByteLength,PrecisionValue,ScaleValue,IsNullable))
 INSERT INTO @BaselineDifferences(TableName,ColumnName)
 SELECT e.TableName,e.ColumnName
 FROM Expected e LEFT JOIN sys.columns c ON c.object_id=OBJECT_ID(QUOTENAME(N'dbo')+N'.'+QUOTENAME(e.TableName),N'U') AND c.name=e.ColumnName
 WHERE (c.column_id IS NULL OR TYPE_NAME(c.user_type_id) <> e.TypeName
    OR (e.ByteLength <> 0 AND c.max_length <> e.ByteLength)
    OR (e.PrecisionValue <> 0 AND c.precision <> e.PrecisionValue)
    OR (e.TypeName IN (N'decimal',N'numeric',N'datetime2',N'datetimeoffset',N'time') AND c.scale <> e.ScaleValue)
    OR c.is_nullable <> e.IsNullable OR c.is_computed = 1) AND NOT ((e.TableName=N'CareTaskEvidences' AND e.ColumnName=N'FileName' AND TYPE_NAME(c.user_type_id)=N'nvarchar' AND c.max_length=1020 AND c.is_nullable=0 AND c.is_computed=0) OR
(e.TableName=N'CareTaskOccurrences' AND e.ColumnName=N'CompletionNote' AND TYPE_NAME(c.user_type_id)=N'nvarchar' AND c.max_length=4000 AND c.is_nullable=1 AND c.is_computed=0) OR
(e.TableName=N'CareTaskStatusHistories' AND e.ColumnName=N'Note' AND TYPE_NAME(c.user_type_id)=N'nvarchar' AND c.max_length=4000 AND c.is_nullable=1 AND c.is_computed=0) OR
(e.TableName=N'CareTaskTemplates' AND e.ColumnName=N'Description' AND TYPE_NAME(c.user_type_id)=N'nvarchar' AND c.max_length=4000 AND c.is_nullable=1 AND c.is_computed=0) OR
(e.TableName=N'CareTaskTemplates' AND e.ColumnName=N'Title' AND TYPE_NAME(c.user_type_id)=N'nvarchar' AND c.max_length=800 AND c.is_nullable=0 AND c.is_computed=0) OR
(e.TableName=N'CustomerSupportRequests' AND e.ColumnName=N'Category' AND TYPE_NAME(c.user_type_id)=N'nvarchar' AND c.max_length=200 AND c.is_nullable=0 AND c.is_computed=0) OR
(e.TableName=N'CustomerSupportRequests' AND e.ColumnName=N'RelatedEntityType' AND TYPE_NAME(c.user_type_id)=N'nvarchar' AND c.max_length=200 AND c.is_nullable=1 AND c.is_computed=0) OR
(e.TableName=N'CustomerSupportRequests' AND e.ColumnName=N'Subject' AND TYPE_NAME(c.user_type_id)=N'nvarchar' AND c.max_length=800 AND c.is_nullable=0 AND c.is_computed=0) OR
(e.TableName=N'CareTaskTemplates' AND e.ColumnName=N'ScheduledStartTime' AND TYPE_NAME(c.user_type_id)=N'time' AND c.scale=7 AND c.is_nullable=0 AND c.is_computed=0) OR
(e.TableName=N'CareTaskTemplates' AND e.ColumnName=N'ScheduledEndTime' AND TYPE_NAME(c.user_type_id)=N'time' AND c.scale=7 AND c.is_nullable=1 AND c.is_computed=0));
 IF EXISTS(SELECT 1 FROM @BaselineDifferences)
 BEGIN
  SELECT * FROM @BaselineDifferences;
  THROW 51205,'Baseline column mismatch. Review separately; this script cannot upgrade a 39-table database.',1;
 END;

 -- Lock financial tables until commit, preventing duplicates between validation and index creation.
 DECLARE @TransactionRows bigint,@SubscriptionRows bigint;
 SELECT @TransactionRows=COUNT_BIG(*) FROM dbo.Transactions WITH(TABLOCKX,HOLDLOCK);
 SELECT @SubscriptionRows=COUNT_BIG(*) FROM dbo.UserSubscriptions WITH(TABLOCKX,HOLDLOCK);
 IF EXISTS(SELECT PaymentGatewayTransactionId FROM dbo.Transactions WHERE PaymentGatewayTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentGatewayTransactionId HAVING COUNT_BIG(*)>1)
  THROW 51206,'Duplicate active gateway IDs; no rows will be changed or removed.',1;
 IF EXISTS(SELECT PaymentTransactionId FROM dbo.UserSubscriptions WHERE PaymentTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentTransactionId HAVING COUNT_BIG(*)>1)
  THROW 51207,'Duplicate active subscription payment IDs; manual business review required.',1;

 IF COL_LENGTH(N'dbo.Transactions',N'PaymentProvider') IS NULL
 BEGIN
  IF @TransactionRows>0 AND @AllowLegacyProviderInitialization<>1
   THROW 51208,'Adding PaymentProvider would initialize existing rows to legacy/unknown (0); separate approval required.',1;
  IF OBJECT_ID(N'dbo.DF_Transactions_PaymentProvider') IS NOT NULL
   THROW 51209,'Default constraint name collision.',1;
  EXEC sys.sp_executesql N'ALTER TABLE dbo.Transactions ADD PaymentProvider int NOT NULL CONSTRAINT DF_Transactions_PaymentProvider DEFAULT ((0));';
 END;
 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Transactions') AND name=N'PaymentProvider' AND TYPE_NAME(user_type_id)=N'int' AND is_nullable=0 AND is_computed=0)
  THROW 51210,'Existing PaymentProvider has an incompatible definition.',1;
 DECLARE @Default nvarchar(max);
 SELECT @Default=d.definition FROM sys.columns c LEFT JOIN sys.default_constraints d ON d.object_id=c.default_object_id
 WHERE c.object_id=OBJECT_ID(N'dbo.Transactions') AND c.name=N'PaymentProvider';
 IF @Default IS NULL
 BEGIN
  IF OBJECT_ID(N'dbo.DF_Transactions_PaymentProvider') IS NOT NULL THROW 51211,'Default name collision.',1;
  EXEC sys.sp_executesql N'ALTER TABLE dbo.Transactions ADD CONSTRAINT DF_Transactions_PaymentProvider DEFAULT ((0)) FOR PaymentProvider;';
 END
 ELSE IF REPLACE(REPLACE(REPLACE(@Default,N'(',N''),N')',N''),N' ',N'')<>N'0'
  THROW 51212,'Existing PaymentProvider default differs from 0; review instead of overwriting.',1;

 IF COL_LENGTH(N'dbo.Transactions',N'RowVersion') IS NULL
 BEGIN
  IF EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Transactions') AND system_type_id=189)
   THROW 51213,'Another rowversion column already exists; mapping needs review.',1;
  EXEC sys.sp_executesql N'ALTER TABLE dbo.Transactions ADD RowVersion rowversion NOT NULL;';
 END;
 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.Transactions') AND name=N'RowVersion' AND system_type_id=189 AND is_nullable=0 AND is_computed=0)
  THROW 51214,'Existing RowVersion is incompatible; no automatic conversion allowed.',1;

 -- Transactions.IX_Transactions_FinanceReport: reject a conflicting name; reuse an equivalent enabled index.
 IF EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Transactions') AND name=N'IX_Transactions_FinanceReport')
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM (SELECT t.name TableName,i.name IndexName,i.is_unique IsUnique,i.is_disabled,i.is_hypothetical,i.type,i.ignore_dup_key,
 STUFF((SELECT N','+c.name+CASE WHEN ic.is_descending_key=1 THEN N' DESC' ELSE N' ASC' END FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.key_ordinal>0 ORDER BY ic.key_ordinal FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') KeyColumns,
 COALESCE(STUFF((SELECT N','+c.name FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.is_included_column=1 ORDER BY ic.index_column_id FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N''),N'') IncludeColumns,
 COALESCE(i.filter_definition,N'') FilterDefinition
 FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id WHERE SCHEMA_NAME(t.schema_id)=N'dbo' AND i.index_id>0)a WHERE a.TableName=N'Transactions' AND a.IsUnique=0 AND a.KeyColumns=N'PaymentProvider ASC,Status ASC,CompletedAt ASC' AND a.IncludeColumns=N'' AND LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(a.FilterDefinition,N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N''))=LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(N'([IsDeleted]=(0))',N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N'')) AND a.is_disabled=0 AND a.is_hypothetical=0 AND a.type=2 AND a.ignore_dup_key=0 AND a.IndexName=N'IX_Transactions_FinanceReport')
   THROW 51215,'Existing index IX_Transactions_FinanceReport has an incompatible definition.',1;
 END;
 IF NOT EXISTS(SELECT 1 FROM (SELECT t.name TableName,i.name IndexName,i.is_unique IsUnique,i.is_disabled,i.is_hypothetical,i.type,i.ignore_dup_key,
 STUFF((SELECT N','+c.name+CASE WHEN ic.is_descending_key=1 THEN N' DESC' ELSE N' ASC' END FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.key_ordinal>0 ORDER BY ic.key_ordinal FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') KeyColumns,
 COALESCE(STUFF((SELECT N','+c.name FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.is_included_column=1 ORDER BY ic.index_column_id FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N''),N'') IncludeColumns,
 COALESCE(i.filter_definition,N'') FilterDefinition
 FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id WHERE SCHEMA_NAME(t.schema_id)=N'dbo' AND i.index_id>0)a WHERE a.TableName=N'Transactions' AND a.IsUnique=0 AND a.KeyColumns=N'PaymentProvider ASC,Status ASC,CompletedAt ASC' AND a.IncludeColumns=N'' AND LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(a.FilterDefinition,N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N''))=LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(N'([IsDeleted]=(0))',N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N'')) AND a.is_disabled=0 AND a.is_hypothetical=0 AND a.type=2 AND a.ignore_dup_key=0)
  EXEC sys.sp_executesql N'CREATE NONCLUSTERED INDEX [IX_Transactions_FinanceReport] ON [dbo].[Transactions](

	[PaymentProvider] ASC,

	[Status] ASC,

	[CompletedAt] ASC

)

WHERE ([IsDeleted]=(0));';

 -- Transactions.UX_Transactions_PaymentGatewayTransactionId: reject a conflicting name; reuse an equivalent enabled index.
 IF EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Transactions') AND name=N'UX_Transactions_PaymentGatewayTransactionId')
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM (SELECT t.name TableName,i.name IndexName,i.is_unique IsUnique,i.is_disabled,i.is_hypothetical,i.type,i.ignore_dup_key,
 STUFF((SELECT N','+c.name+CASE WHEN ic.is_descending_key=1 THEN N' DESC' ELSE N' ASC' END FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.key_ordinal>0 ORDER BY ic.key_ordinal FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') KeyColumns,
 COALESCE(STUFF((SELECT N','+c.name FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.is_included_column=1 ORDER BY ic.index_column_id FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N''),N'') IncludeColumns,
 COALESCE(i.filter_definition,N'') FilterDefinition
 FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id WHERE SCHEMA_NAME(t.schema_id)=N'dbo' AND i.index_id>0)a WHERE a.TableName=N'Transactions' AND a.IsUnique=1 AND a.KeyColumns=N'PaymentGatewayTransactionId ASC' AND a.IncludeColumns=N'' AND LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(a.FilterDefinition,N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N''))=LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(N'([PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted]=(0))',N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N'')) AND a.is_disabled=0 AND a.is_hypothetical=0 AND a.type=2 AND a.ignore_dup_key=0 AND a.IndexName=N'UX_Transactions_PaymentGatewayTransactionId')
   THROW 51215,'Existing index UX_Transactions_PaymentGatewayTransactionId has an incompatible definition.',1;
 END;
 IF NOT EXISTS(SELECT 1 FROM (SELECT t.name TableName,i.name IndexName,i.is_unique IsUnique,i.is_disabled,i.is_hypothetical,i.type,i.ignore_dup_key,
 STUFF((SELECT N','+c.name+CASE WHEN ic.is_descending_key=1 THEN N' DESC' ELSE N' ASC' END FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.key_ordinal>0 ORDER BY ic.key_ordinal FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') KeyColumns,
 COALESCE(STUFF((SELECT N','+c.name FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.is_included_column=1 ORDER BY ic.index_column_id FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N''),N'') IncludeColumns,
 COALESCE(i.filter_definition,N'') FilterDefinition
 FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id WHERE SCHEMA_NAME(t.schema_id)=N'dbo' AND i.index_id>0)a WHERE a.TableName=N'Transactions' AND a.IsUnique=1 AND a.KeyColumns=N'PaymentGatewayTransactionId ASC' AND a.IncludeColumns=N'' AND LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(a.FilterDefinition,N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N''))=LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(N'([PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted]=(0))',N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N'')) AND a.is_disabled=0 AND a.is_hypothetical=0 AND a.type=2 AND a.ignore_dup_key=0)
  EXEC sys.sp_executesql N'CREATE UNIQUE NONCLUSTERED INDEX [UX_Transactions_PaymentGatewayTransactionId] ON [dbo].[Transactions](

	[PaymentGatewayTransactionId] ASC

)

WHERE ([PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted]=(0));';

 -- UserSubscriptions.UX_UserSubscriptions_PaymentTransactionId: reject a conflicting name; reuse an equivalent enabled index.
 IF EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.UserSubscriptions') AND name=N'UX_UserSubscriptions_PaymentTransactionId')
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM (SELECT t.name TableName,i.name IndexName,i.is_unique IsUnique,i.is_disabled,i.is_hypothetical,i.type,i.ignore_dup_key,
 STUFF((SELECT N','+c.name+CASE WHEN ic.is_descending_key=1 THEN N' DESC' ELSE N' ASC' END FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.key_ordinal>0 ORDER BY ic.key_ordinal FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') KeyColumns,
 COALESCE(STUFF((SELECT N','+c.name FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.is_included_column=1 ORDER BY ic.index_column_id FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N''),N'') IncludeColumns,
 COALESCE(i.filter_definition,N'') FilterDefinition
 FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id WHERE SCHEMA_NAME(t.schema_id)=N'dbo' AND i.index_id>0)a WHERE a.TableName=N'UserSubscriptions' AND a.IsUnique=1 AND a.KeyColumns=N'PaymentTransactionId ASC' AND a.IncludeColumns=N'' AND LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(a.FilterDefinition,N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N''))=LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(N'([PaymentTransactionId] IS NOT NULL AND [IsDeleted]=(0))',N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N'')) AND a.is_disabled=0 AND a.is_hypothetical=0 AND a.type=2 AND a.ignore_dup_key=0 AND a.IndexName=N'UX_UserSubscriptions_PaymentTransactionId')
   THROW 51215,'Existing index UX_UserSubscriptions_PaymentTransactionId has an incompatible definition.',1;
 END;
 IF NOT EXISTS(SELECT 1 FROM (SELECT t.name TableName,i.name IndexName,i.is_unique IsUnique,i.is_disabled,i.is_hypothetical,i.type,i.ignore_dup_key,
 STUFF((SELECT N','+c.name+CASE WHEN ic.is_descending_key=1 THEN N' DESC' ELSE N' ASC' END FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.key_ordinal>0 ORDER BY ic.key_ordinal FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'') KeyColumns,
 COALESCE(STUFF((SELECT N','+c.name FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND ic.is_included_column=1 ORDER BY ic.index_column_id FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N''),N'') IncludeColumns,
 COALESCE(i.filter_definition,N'') FilterDefinition
 FROM sys.indexes i JOIN sys.tables t ON t.object_id=i.object_id WHERE SCHEMA_NAME(t.schema_id)=N'dbo' AND i.index_id>0)a WHERE a.TableName=N'UserSubscriptions' AND a.IsUnique=1 AND a.KeyColumns=N'PaymentTransactionId ASC' AND a.IncludeColumns=N'' AND LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(a.FilterDefinition,N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N''))=LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(N'([PaymentTransactionId] IS NOT NULL AND [IsDeleted]=(0))',N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''),NCHAR(13),N''),NCHAR(10),N''),NCHAR(9),N'')) AND a.is_disabled=0 AND a.is_hypothetical=0 AND a.type=2 AND a.ignore_dup_key=0)
  EXEC sys.sp_executesql N'CREATE UNIQUE NONCLUSTERED INDEX [UX_UserSubscriptions_PaymentTransactionId] ON [dbo].[UserSubscriptions](

	[PaymentTransactionId] ASC

)

WHERE ([PaymentTransactionId] IS NOT NULL AND [IsDeleted]=(0));';

 -- Existing IX_UserSubscriptions_PaymentTransactionId is deliberately retained.
 -- No seed imports, authorization changes, or inference of historical provider values.
 COMMIT TRANSACTION;
 SELECT N'PAYMENT_DELTA_APPLIED_OR_ALREADY_PRESENT' Result,N'Run Database_Verify.sql and backend smoke checks; this is not full schema certification.' Details;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;

GO
SET NOCOUNT ON; SET XACT_ABORT ON;
IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS' THROW 51400,'Wrong server.',1;

IF DB_NAME()<>N'CareNestDB_Rehearsal_20261023_202657' OR DB_NAME()=N'CareNestDB' THROW 51407,'Rehearsal database only; original is forbidden.',1;
IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'CareNest.RehearsalRunId' AND CONVERT(nvarchar(128),value)=N'20261023_202657')
 THROW 51408,'Rehearsal marker mismatch.',1;

SET ANSI_NULLS ON; SET ANSI_PADDING ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON; SET QUOTED_IDENTIFIER ON; SET NUMERIC_ROUNDABORT OFF;
SET LOCK_TIMEOUT 15000;
IF @@TRANCOUNT<>0 THROW 51500,'Standalone migration required.',1;
BEGIN TRY
 BEGIN TRANSACTION;
 DECLARE @LockResult int;
 EXEC @LockResult=sys.sp_getapplock @Resource=N'CareNest:reviewed-compatibility-migration',@LockMode=N'Exclusive',@LockOwner=N'Transaction',@LockTimeout=15000;
 IF @LockResult<0 THROW 51501,'Migration lock unavailable.',1;

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskEvidences',N'U') AND name=N'FileName' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(510,1020) AND is_nullable=0 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskEvidences.FileName; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskEvidences',N'FileName')=510
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskEvidences] ALTER COLUMN [FileName] nvarchar(510) NOT NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskOccurrences',N'U') AND name=N'CompletionNote' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(2000,4000) AND is_nullable=1 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskOccurrences.CompletionNote; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskOccurrences',N'CompletionNote')=2000
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskOccurrences] ALTER COLUMN [CompletionNote] nvarchar(2000) NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskStatusHistories',N'U') AND name=N'Note' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(2000,4000) AND is_nullable=1 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskStatusHistories.Note; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskStatusHistories',N'Note')=2000
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskStatusHistories] ALTER COLUMN [Note] nvarchar(2000) NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates',N'U') AND name=N'Description' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(2000,4000) AND is_nullable=1 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskTemplates.Description; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskTemplates',N'Description')=2000
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskTemplates] ALTER COLUMN [Description] nvarchar(2000) NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates',N'U') AND name=N'Title' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(400,800) AND is_nullable=0 AND is_computed=0)
  THROW 51502,'Unexpected definition for CareTaskTemplates.Title; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CareTaskTemplates',N'Title')=400
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CareTaskTemplates] ALTER COLUMN [Title] nvarchar(400) NOT NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CustomerSupportRequests',N'U') AND name=N'Category' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(100,200) AND is_nullable=0 AND is_computed=0)
  THROW 51502,'Unexpected definition for CustomerSupportRequests.Category; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CustomerSupportRequests',N'Category')=100
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CustomerSupportRequests] ALTER COLUMN [Category] nvarchar(100) NOT NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CustomerSupportRequests',N'U') AND name=N'RelatedEntityType' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(100,200) AND is_nullable=1 AND is_computed=0)
  THROW 51502,'Unexpected definition for CustomerSupportRequests.RelatedEntityType; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CustomerSupportRequests',N'RelatedEntityType')=100
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CustomerSupportRequests] ALTER COLUMN [RelatedEntityType] nvarchar(100) NULL;';

 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CustomerSupportRequests',N'U') AND name=N'Subject' AND TYPE_NAME(user_type_id)=N'nvarchar' AND max_length IN(400,800) AND is_nullable=0 AND is_computed=0)
  THROW 51502,'Unexpected definition for CustomerSupportRequests.Subject; no conversion allowed.',1;
 IF COL_LENGTH(N'dbo.CustomerSupportRequests',N'Subject')=400
  EXEC sys.sp_executesql N'ALTER TABLE dbo.[CustomerSupportRequests] ALTER COLUMN [Subject] nvarchar(400) NOT NULL;';

 -- Preserve the exact known CHECK expression while widening time precision.
 -- This CHECK is a dependency of both time columns; rebuild only within this transaction.
 IF NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name=N'ScheduledStartTime' AND TYPE_NAME(user_type_id)=N'time' AND scale IN(0,7) AND is_nullable=0)
  OR NOT EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name=N'ScheduledEndTime' AND TYPE_NAME(user_type_id)=N'time' AND scale IN(0,7) AND is_nullable=1)
  THROW 51503,'Unexpected time definition.',1;
 IF NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name=N'CK_CareTaskTemplates_TimeRange' AND is_disabled=0 AND is_not_trusted=0)
  THROW 51504,'Trusted time range constraint required.',1;
 DECLARE @TimeCheck nvarchar(max)=(SELECT definition FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name=N'CK_CareTaskTemplates_TimeRange');
 IF LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@TimeCheck,N'[',N''),N']',N''),N'(',N''),N')',N''),N' ',N''))<>N'scheduledendtimeisnullorscheduledendtime>scheduledstarttime'
  THROW 51505,'Time constraint differs from reviewed expression.',1;
 IF EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.CareTaskTemplates') AND name IN(N'ScheduledStartTime',N'ScheduledEndTime') AND scale=0)
 BEGIN
  ALTER TABLE dbo.CareTaskTemplates DROP CONSTRAINT CK_CareTaskTemplates_TimeRange;
  ALTER TABLE dbo.CareTaskTemplates ALTER COLUMN ScheduledStartTime time(7) NOT NULL;
  ALTER TABLE dbo.CareTaskTemplates ALTER COLUMN ScheduledEndTime time(7) NULL;
  EXEC(N'ALTER TABLE dbo.CareTaskTemplates WITH CHECK ADD CONSTRAINT CK_CareTaskTemplates_TimeRange CHECK '+@TimeCheck+N';');
 END;
 IF COL_LENGTH(N'dbo.Contracts',N'ContractContent')<>-1
  THROW 51506,'ContractContent must remain nvarchar(max).',1;
 COMMIT TRANSACTION;
 SELECT N'COMPATIBILITY_APPLIED_OR_ALREADY_PRESENT' Result;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;
