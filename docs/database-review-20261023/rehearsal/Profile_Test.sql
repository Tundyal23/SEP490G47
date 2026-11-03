SET NOCOUNT ON; SET XACT_ABORT ON;
IF CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))<>N'Duxgn\SQLEXPRESS' THROW 51400,'Wrong server.',1;

IF DB_NAME()<>N'CareNestDB_Rehearsal_20261023_202657' OR DB_NAME()=N'CareNestDB' THROW 51407,'Rehearsal database only; original is forbidden.',1;
IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'CareNest.RehearsalRunId' AND CONVERT(nvarchar(128),value)=N'20261023_202657')
 THROW 51408,'Rehearsal marker mismatch.',1;

/* SELECT only. Exact table counts and aggregate lengths; no row contents exported. */
SET NOCOUNT ON; SET LOCK_TIMEOUT 15000; SET QUOTED_IDENTIFIER ON;
IF DB_NAME()<>N'CareNestDB_Rehearsal_20261023_202657' THROW 51302,'Unexpected database.',1;
SELECT
CAST(SERVERPROPERTY('ServerName') AS nvarchar(128)) ServerName,DB_NAME() DatabaseName,SYSUTCDATETIME() CapturedAtUtc,
JSON_QUERY((SELECT * FROM (
SELECT N'AuditLogs' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[AuditLogs] UNION ALL
SELECT N'BlogCategories' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[BlogCategories] UNION ALL
SELECT N'Blogs' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Blogs] UNION ALL
SELECT N'BookingRecords' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[BookingRecords] UNION ALL
SELECT N'CareApplications' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CareApplications] UNION ALL
SELECT N'CareRequests' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CareRequests] UNION ALL
SELECT N'CareRequirements' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CareRequirements] UNION ALL
SELECT N'CareScheduleRequirements' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CareScheduleRequirements] UNION ALL
SELECT N'CareTaskEvidences' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CareTaskEvidences] UNION ALL
SELECT N'CareTaskOccurrences' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CareTaskOccurrences] UNION ALL
SELECT N'CareTaskStatusHistories' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CareTaskStatusHistories] UNION ALL
SELECT N'CareTaskTemplates' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CareTaskTemplates] UNION ALL
SELECT N'CaregiverAvailabilities' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CaregiverAvailabilities] UNION ALL
SELECT N'CaregiverCertificates' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CaregiverCertificates] UNION ALL
SELECT N'CaregiverProfiles' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CaregiverProfiles] UNION ALL
SELECT N'CaregiverSkills' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CaregiverSkills] UNION ALL
SELECT N'Consultations' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Consultations] UNION ALL
SELECT N'ContactRequests' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[ContactRequests] UNION ALL
SELECT N'ContractScheduleSlots' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[ContractScheduleSlots] UNION ALL
SELECT N'ContractTemplates' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[ContractTemplates] UNION ALL
SELECT N'Contracts' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Contracts] UNION ALL
SELECT N'ConversationParticipants' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[ConversationParticipants] UNION ALL
SELECT N'Conversations' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Conversations] UNION ALL
SELECT N'CustomerSupportRequestNotes' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CustomerSupportRequestNotes] UNION ALL
SELECT N'CustomerSupportRequests' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[CustomerSupportRequests] UNION ALL
SELECT N'ElderProfiles' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[ElderProfiles] UNION ALL
SELECT N'FAQs' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[FAQs] UNION ALL
SELECT N'FamilyProfiles' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[FamilyProfiles] UNION ALL
SELECT N'FavoriteCareRequests' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[FavoriteCareRequests] UNION ALL
SELECT N'FavoriteCaregivers' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[FavoriteCaregivers] UNION ALL
SELECT N'Messages' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Messages] UNION ALL
SELECT N'Notifications' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Notifications] UNION ALL
SELECT N'OtpCodes' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[OtpCodes] UNION ALL
SELECT N'Permissions' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Permissions] UNION ALL
SELECT N'RefreshTokens' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[RefreshTokens] UNION ALL
SELECT N'Reports' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Reports] UNION ALL
SELECT N'Reviews' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Reviews] UNION ALL
SELECT N'RoleConsolidationUserRoleBackup' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[RoleConsolidationUserRoleBackup] UNION ALL
SELECT N'RolePermissions' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[RolePermissions] UNION ALL
SELECT N'Roles' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Roles] UNION ALL
SELECT N'Skills' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Skills] UNION ALL
SELECT N'SubscriptionPlans' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[SubscriptionPlans] UNION ALL
SELECT N'SystemSettings' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[SystemSettings] UNION ALL
SELECT N'Transactions' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Transactions] UNION ALL
SELECT N'UserAccountStatusHistories' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[UserAccountStatusHistories] UNION ALL
SELECT N'UserRoles' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[UserRoles] UNION ALL
SELECT N'UserSubscriptions' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[UserSubscriptions] UNION ALL
SELECT N'Users' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[Users] UNION ALL
SELECT N'VerificationDocuments' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[VerificationDocuments] UNION ALL
SELECT N'VerificationRequests' TableName,COUNT_BIG(*) [RowCount] FROM dbo.[VerificationRequests]
)c FOR JSON PATH)) ExactRowCounts,
JSON_QUERY((SELECT * FROM (
SELECT N'CareTaskEvidences' TableName,N'FileName' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([FileName]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskEvidences] UNION ALL
SELECT N'CareTaskEvidences' TableName,N'MimeType' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([MimeType]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskEvidences] UNION ALL
SELECT N'CareTaskEvidences' TableName,N'StorageKey' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([StorageKey]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskEvidences] UNION ALL
SELECT N'CareTaskEvidences' TableName,N'StorageProvider' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([StorageProvider]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskEvidences] UNION ALL
SELECT N'CareTaskOccurrences' TableName,N'CompletionNote' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([CompletionNote]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskOccurrences] UNION ALL
SELECT N'CareTaskStatusHistories' TableName,N'ActionType' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([ActionType]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskStatusHistories] UNION ALL
SELECT N'CareTaskStatusHistories' TableName,N'Note' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([Note]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskStatusHistories] UNION ALL
SELECT N'CareTaskTemplates' TableName,N'Description' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([Description]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskTemplates] UNION ALL
SELECT N'CareTaskTemplates' TableName,N'ScheduledEndTime' ColumnName,COUNT_BIG(*) [RowCount],CAST(NULL AS bigint) MaxUtf16Units,SUM(CASE WHEN DATEPART(NANOSECOND,[ScheduledEndTime])<>0 THEN CAST(1 AS bigint) ELSE 0 END) FractionalSecondRows FROM dbo.[CareTaskTemplates] UNION ALL
SELECT N'CareTaskTemplates' TableName,N'ScheduledStartTime' ColumnName,COUNT_BIG(*) [RowCount],CAST(NULL AS bigint) MaxUtf16Units,SUM(CASE WHEN DATEPART(NANOSECOND,[ScheduledStartTime])<>0 THEN CAST(1 AS bigint) ELSE 0 END) FractionalSecondRows FROM dbo.[CareTaskTemplates] UNION ALL
SELECT N'CareTaskTemplates' TableName,N'TimeZoneId' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([TimeZoneId]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskTemplates] UNION ALL
SELECT N'CareTaskTemplates' TableName,N'Title' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([Title]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CareTaskTemplates] UNION ALL
SELECT N'Contracts' TableName,N'ContractContent' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([ContractContent]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[Contracts] UNION ALL
SELECT N'CustomerSupportRequests' TableName,N'Category' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([Category]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CustomerSupportRequests] UNION ALL
SELECT N'CustomerSupportRequests' TableName,N'RelatedEntityType' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([RelatedEntityType]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CustomerSupportRequests] UNION ALL
SELECT N'CustomerSupportRequests' TableName,N'Subject' ColumnName,COUNT_BIG(*) [RowCount],MAX(CAST(DATALENGTH([Subject]) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.[CustomerSupportRequests]
)p FOR JSON PATH)) ColumnProfiles,
JSON_QUERY((SELECT COUNT_BIG(*) DuplicateGroups FROM (SELECT PaymentGatewayTransactionId FROM dbo.Transactions WHERE PaymentGatewayTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentGatewayTransactionId HAVING COUNT_BIG(*)>1)d FOR JSON PATH)) DuplicateGatewayGroups,
JSON_QUERY((SELECT COUNT_BIG(*) DuplicateGroups FROM (SELECT PaymentTransactionId FROM dbo.UserSubscriptions WHERE PaymentTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentTransactionId HAVING COUNT_BIG(*)>1)d FOR JSON PATH)) DuplicateSubscriptionPaymentGroups,
JSON_QUERY((SELECT fk.name FROM sys.foreign_keys fk WHERE fk.is_disabled=1 OR fk.is_not_trusted=1 FOR JSON PATH)) UntrustedForeignKeys,
JSON_QUERY((SELECT cc.name FROM sys.check_constraints cc WHERE cc.is_disabled=1 OR cc.is_not_trusted=1 FOR JSON PATH)) UntrustedChecks,
JSON_QUERY((SELECT TOP(8) bs.type BackupType,bs.backup_start_date,bs.backup_finish_date,bs.is_copy_only,bs.has_backup_checksums,bs.is_damaged FROM msdb.dbo.backupset bs WHERE bs.database_name=DB_NAME() ORDER BY bs.backup_finish_date DESC FOR JSON PATH)) RecentBackupHistory,
JSON_QUERY((SELECT COUNT_BIG(*) OrphanActiveSubscriptions FROM dbo.UserSubscriptions s LEFT JOIN dbo.Transactions t ON t.Id=s.PaymentTransactionId WHERE s.IsDeleted=0 AND s.PaymentTransactionId IS NOT NULL AND t.Id IS NULL FOR JSON PATH)) PaymentLinkChecks
FOR JSON PATH,WITHOUT_ARRAY_WRAPPER;