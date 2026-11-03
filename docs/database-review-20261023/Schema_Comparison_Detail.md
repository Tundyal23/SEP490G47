# Phụ lục đối chiếu tĩnh toàn bộ schema

Đây là so sánh file, không phải trạng thái database thật. Tên default constraint tự sinh được chuẩn hóa theo bảng.cột; tùy chọn vật lý index được tách khỏi so sánh logic. Các biểu thức tương đương nhưng khác cú pháp vẫn có thể được liệt kê để DBA kiểm tra.

## So với `Database\CareNestDB.sql`

Bảng: nguồn 50, đối chiếu 39.

### tables

Giống: 32; chỉ ở file đính kèm: 11; chỉ ở baseline: 0.

Giống: `AuditLogs`, `BlogCategories`, `Blogs`, `CareApplications`, `CareRequests`, `CareRequirements`, `CareScheduleRequirements`, `CaregiverAvailabilities`, `CaregiverCertificates`, `CaregiverProfiles`, `CaregiverSkills`, `Consultations`, `ContactRequests`, `ContractTemplates`, `ConversationParticipants`, `Conversations`, `ElderProfiles`, `FAQs`, `FamilyProfiles`, `FavoriteCareRequests`, `FavoriteCaregivers`, `Notifications`, `OtpCodes`, `RefreshTokens`, `Reviews`, `Roles`, `Skills`, `SubscriptionPlans`, `SystemSettings`, `UserRoles`, `UserSubscriptions`, `VerificationDocuments`.

Chỉ ở file đính kèm:

- `CareTaskEvidences`: `{"Id": "[uniqueidentifier] NOT NULL", "CareTaskOccurrenceId": "[uniqueidentifier] NOT NULL", "MediaType": "[tinyint] NOT NULL", "StorageProvider": "[nvarchar](50) NOT NULL", "StorageKey": "[nvarchar](500) NOT NULL", "FileName": "[nvarchar](255) NOT NULL", "MimeType": "[nvarchar](100) NOT NULL", "FileSizeBytes": "[bigint] NOT NULL", "DurationSeconds": "[int] NULL", "UploadedAt": "[datetime2](7) NOT NULL", "UploadedByUserId": "[uniqueidentifier] NOT NULL", "IsDeleted": "[bit] NOT NULL"}`
- `CareTaskOccurrences`: `{"Id": "[uniqueidentifier] NOT NULL", "CareTaskTemplateId": "[uniqueidentifier] NOT NULL", "ScheduledStartAtUtc": "[datetime2](7) NOT NULL", "ScheduledEndAtUtc": "[datetime2](7) NULL", "Status": "[tinyint] NOT NULL", "ReminderSentAt": "[datetime2](7) NULL", "CompletedAt": "[datetime2](7) NULL", "CompletedByUserId": "[uniqueidentifier] NULL", "CompletionNote": "[nvarchar](1000) NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `CareTaskStatusHistories`: `{"Id": "[uniqueidentifier] NOT NULL", "CareTaskOccurrenceId": "[uniqueidentifier] NOT NULL", "PreviousStatus": "[tinyint] NULL", "NewStatus": "[tinyint] NOT NULL", "ActionType": "[nvarchar](50) NOT NULL", "Note": "[nvarchar](1000) NULL", "PerformedByUserId": "[uniqueidentifier] NULL", "CreatedAt": "[datetime2](7) NOT NULL"}`
- `CareTaskTemplates`: `{"Id": "[uniqueidentifier] NOT NULL", "ContractId": "[uniqueidentifier] NOT NULL", "ElderProfileId": "[uniqueidentifier] NOT NULL", "Title": "[nvarchar](200) NOT NULL", "Description": "[nvarchar](1000) NULL", "RepeatPattern": "[tinyint] NOT NULL", "StartDate": "[date] NOT NULL", "EndDate": "[date] NULL", "ScheduledStartTime": "[time](0) NOT NULL", "ScheduledEndTime": "[time](0) NULL", "DaysOfWeekMask": "[tinyint] NULL", "TimeZoneId": "[nvarchar](100) NOT NULL", "ReminderOffsetMinutes": "[int] NOT NULL", "IsActive": "[bit] NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `ContractScheduleSlots`: `{"Id": "[uniqueidentifier] NOT NULL", "ContractId": "[uniqueidentifier] NOT NULL", "DayOfWeek": "[int] NOT NULL", "TimeSlot": "[int] NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `CustomerSupportRequestNotes`: `{"Id": "[uniqueidentifier] NOT NULL", "CustomerSupportRequestId": "[uniqueidentifier] NOT NULL", "AuthorUserId": "[uniqueidentifier] NOT NULL", "Content": "[nvarchar](max) NOT NULL", "IsInternal": "[bit] NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `CustomerSupportRequests`: `{"Id": "[uniqueidentifier] NOT NULL", "RequesterUserId": "[uniqueidentifier] NOT NULL", "AssignedSupportUserId": "[uniqueidentifier] NULL", "RelatedEntityId": "[uniqueidentifier] NULL", "RelatedEntityType": "[nvarchar](50) NULL", "Category": "[nvarchar](50) NOT NULL", "Subject": "[nvarchar](200) NOT NULL", "Description": "[nvarchar](max) NOT NULL", "Status": "[int] NOT NULL", "Resolution": "[nvarchar](max) NULL", "ResolvedAt": "[datetime2](7) NULL", "ClosedAt": "[datetime2](7) NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `Permissions`: `{"Id": "[uniqueidentifier] NOT NULL", "Code": "[nvarchar](100) NOT NULL", "Name": "[nvarchar](150) NOT NULL", "Description": "[nvarchar](500) NULL", "Module": "[nvarchar](100) NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `RoleConsolidationUserRoleBackup`: `{"UserRoleId": "[uniqueidentifier] NOT NULL", "UserId": "[uniqueidentifier] NOT NULL", "OldRoleId": "[uniqueidentifier] NOT NULL", "OldRoleName": "[nvarchar](50) NOT NULL", "PreviousUserStatus": "[int] NOT NULL", "PreviousUserIsDeleted": "[bit] NOT NULL", "MigrationAction": "[nvarchar](50) NOT NULL", "MigratedAtUtc": "[datetime2](7) NOT NULL"}`
- `RolePermissions`: `{"Id": "[uniqueidentifier] NOT NULL", "RoleId": "[uniqueidentifier] NOT NULL", "PermissionId": "[uniqueidentifier] NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `UserAccountStatusHistories`: `{"Id": "[uniqueidentifier] NOT NULL", "UserId": "[uniqueidentifier] NOT NULL", "PreviousStatus": "[int] NOT NULL", "NewStatus": "[int] NOT NULL", "Reason": "[nvarchar](1000) NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NOT NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`

#### BookingRecords

| Cột | Baseline | File đính kèm |
|---|---|---|
| `AgreedRate` | `THIẾU` | `[decimal](18, 2) NULL` |
| `CaregiverDeclineReason` | `THIẾU` | `[nvarchar](500) NULL` |
| `CaregiverDeclinedAt` | `THIẾU` | `[datetime2](7) NULL` |

#### Contracts

| Cột | Baseline | File đính kèm |
|---|---|---|
| `CaregiverSignedAt` | `THIẾU` | `[datetime2](7) NULL` |
| `FamilySignedAt` | `THIẾU` | `[datetime2](7) NULL` |

#### Messages

| Cột | Baseline | File đính kèm |
|---|---|---|
| `RelatedEntityId` | `THIẾU` | `[uniqueidentifier] NULL` |
| `RelatedEntityType` | `THIẾU` | `[nvarchar](50) NULL` |

#### Reports

| Cột | Baseline | File đính kèm |
|---|---|---|
| `EscalatedAt` | `THIẾU` | `[datetime2](7) NULL` |
| `EscalatedBy` | `THIẾU` | `[uniqueidentifier] NULL` |
| `EscalationReason` | `THIẾU` | `[nvarchar](1000) NULL` |
| `ManagerDecidedAt` | `THIẾU` | `[datetime2](7) NULL` |
| `ManagerDecidedBy` | `THIẾU` | `[uniqueidentifier] NULL` |
| `ManagerDecision` | `THIẾU` | `[nvarchar](50) NULL` |
| `ManagerDecisionNote` | `THIẾU` | `[nvarchar](1000) NULL` |
| `ModeratorRecommendation` | `THIẾU` | `[nvarchar](1000) NULL` |
| `Severity` | `THIẾU` | `[int] NOT NULL` |

#### Transactions

| Cột | Baseline | File đính kèm |
|---|---|---|
| `RowVersion` | `THIẾU` | `[timestamp] NOT NULL` |

#### Users

| Cột | Baseline | File đính kèm |
|---|---|---|
| `FailedLoginCount` | `THIẾU` | `[int] NOT NULL` |
| `LockedUntilUtc` | `THIẾU` | `[datetime2](7) NULL` |

#### VerificationRequests

| Cột | Baseline | File đính kèm |
|---|---|---|
| `CaregiverCertificateId` | `THIẾU` | `[uniqueidentifier] NULL` |

### pk

Giống: 39; chỉ ở file đính kèm: 13; chỉ ở baseline: 0.

Giống: `AuditLogs.PK_AuditLogs`, `BlogCategories.PK_BlogCategories`, `Blogs.PK_Blogs`, `BookingRecords.PK_BookingRecords`, `CareApplications.PK_CareApplications`, `CareRequests.PK_CareRequests`, `CareRequirements.PK_CareRequirements`, `CareScheduleRequirements.PK_CareScheduleRequirements`, `CaregiverAvailabilities.PK_CaregiverAvailabilities`, `CaregiverCertificates.PK_CaregiverCertificates`, `CaregiverProfiles.PK_CaregiverProfiles`, `CaregiverSkills.PK_CaregiverSkills`, `Consultations.PK_Consultations`, `ContactRequests.PK_ContactRequests`, `ContractTemplates.PK_ContractTemplates`, `Contracts.PK_Contracts`, `ConversationParticipants.PK_ConversationParticipants`, `Conversations.PK_Conversations`, `ElderProfiles.PK_ElderProfiles`, `FAQs.PK_FAQs`, `FamilyProfiles.PK_FamilyProfiles`, `FavoriteCareRequests.PK_FavoriteCareRequests`, `FavoriteCaregivers.PK_FavoriteCaregivers`, `Messages.PK_Messages`, `Notifications.PK_Notifications`, `OtpCodes.PK_OtpCodes`, `RefreshTokens.PK_RefreshTokens`, `Reports.PK_Reports`, `Reviews.PK_Reviews`, `Roles.PK_Roles`, `Skills.PK_Skills`, `SubscriptionPlans.PK_SubscriptionPlans`, `SystemSettings.PK_SystemSettings`, `Transactions.PK_Transactions`, `UserRoles.PK_UserRoles`, `UserSubscriptions.PK_UserSubscriptions`, `Users.PK_Users`, `VerificationDocuments.PK_VerificationDocuments`, `VerificationRequests.PK_VerificationRequests`.

Chỉ ở file đính kèm:

- `CareTaskEvidences.PK_CareTaskEvidences`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CareTaskOccurrences.PK_CareTaskOccurrences`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CareTaskStatusHistories.PK_CareTaskStatusHistories`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CareTaskTemplates.PK_CareTaskTemplates`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `ContractScheduleSlots.PK_ContractScheduleSlots`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CustomerSupportRequestNotes.PK_CustomerSupportRequestNotes`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CustomerSupportRequests.PK_CustomerSupportRequests`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `Permissions.PK_Permissions`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `Permissions.UQ_Permissions_Code`: `UNIQUE NONCLUSTERED ( [Code] ASC`
- `RoleConsolidationUserRoleBackup.PK_RoleConsolidationUserRoleBackup`: `PRIMARY KEY CLUSTERED ( [UserRoleId] ASC`
- `RolePermissions.PK_RolePermissions`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `RolePermissions.UQ_RolePermissions_RoleId_PermissionId`: `UNIQUE NONCLUSTERED ( [RoleId] ASC, [PermissionId] ASC`
- `UserAccountStatusHistories.PK_UserAccountStatusHistories`: `PRIMARY KEY CLUSTERED ( [Id] ASC`

### fk

Giống: 55; chỉ ở file đính kèm: 26; chỉ ở baseline: 0.

Giống: `AuditLogs.FK_AuditLogs_Users`, `Blogs.FK_Blogs_BlogCategories`, `Blogs.FK_Blogs_Users`, `BookingRecords.FK_BookingRecords_CareApplications`, `BookingRecords.FK_BookingRecords_CaregiverProfiles`, `BookingRecords.FK_BookingRecords_ContractTemplates`, `BookingRecords.FK_BookingRecords_FamilyProfiles`, `CareApplications.FK_CareApplications_CareRequests`, `CareApplications.FK_CareApplications_CaregiverProfiles`, `CareRequests.FK_CareRequests_ElderProfiles`, `CareRequests.FK_CareRequests_FamilyProfiles`, `CareRequests.FK_CareRequests_ModeratedBy`, `CareRequirements.FK_CareRequirements_CareRequests`, `CareRequirements.FK_CareRequirements_Skills`, `CareScheduleRequirements.FK_CareScheduleRequirements_CareRequests`, `CaregiverAvailabilities.FK_CaregiverAvailabilities_CaregiverProfiles`, `CaregiverCertificates.FK_CaregiverCertificates_CaregiverProfiles`, `CaregiverProfiles.FK_CaregiverProfiles_Users`, `CaregiverProfiles.FK_CaregiverProfiles_VerifiedBy`, `CaregiverSkills.FK_CaregiverSkills_CaregiverProfiles`, `CaregiverSkills.FK_CaregiverSkills_Skills`, `Consultations.FK_Consultations_CareApplications`, `Consultations.FK_Consultations_CaregiverProfiles`, `Consultations.FK_Consultations_FamilyProfiles`, `ContactRequests.FK_ContactRequests_CaregiverProfiles`, `ContactRequests.FK_ContactRequests_FamilyProfiles`, `Contracts.FK_Contracts_BookingRecords`, `Contracts.FK_Contracts_ContractTemplates`, `ConversationParticipants.FK_ConversationParticipants_Conversations`, `ConversationParticipants.FK_ConversationParticipants_Users`, `ElderProfiles.FK_ElderProfiles_FamilyProfiles`, `FamilyProfiles.FK_FamilyProfiles_Users`, `FavoriteCareRequests.FK_FavoriteCareRequests_CareRequests`, `FavoriteCareRequests.FK_FavoriteCareRequests_CaregiverProfiles`, `FavoriteCaregivers.FK_FavoriteCaregivers_CaregiverProfiles`, `FavoriteCaregivers.FK_FavoriteCaregivers_FamilyProfiles`, `Messages.FK_Messages_Conversations`, `Messages.FK_Messages_Users`, `Notifications.FK_Notifications_Users`, `OtpCodes.FK_OtpCodes_Users`, `RefreshTokens.FK_RefreshTokens_Users`, `Reports.FK_Reports_HandledBy`, `Reports.FK_Reports_Reporter`, `Reviews.FK_Reviews_BookingRecords`, `Reviews.FK_Reviews_Reviewee`, `Reviews.FK_Reviews_Reviewer`, `Transactions.FK_Transactions_Users`, `UserRoles.FK_UserRoles_Roles`, `UserRoles.FK_UserRoles_Users`, `UserSubscriptions.FK_UserSubscriptions_SubscriptionPlans`, `UserSubscriptions.FK_UserSubscriptions_Transactions`, `UserSubscriptions.FK_UserSubscriptions_Users`, `VerificationDocuments.FK_VerificationDocuments_VerificationRequests`, `VerificationRequests.FK_VerificationRequests_CaregiverProfiles`, `VerificationRequests.FK_VerificationRequests_Users`.

Chỉ ở file đính kèm:

- `CareTaskEvidences.FK_CareTaskEvidences_CareTaskOccurrences`: `FOREIGN KEY([CareTaskOccurrenceId]) REFERENCES [dbo].[CareTaskOccurrences] ([Id])`
- `CareTaskEvidences.FK_CareTaskEvidences_UploadedBy`: `FOREIGN KEY([UploadedByUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskOccurrences.FK_CareTaskOccurrences_CareTaskTemplates`: `FOREIGN KEY([CareTaskTemplateId]) REFERENCES [dbo].[CareTaskTemplates] ([Id])`
- `CareTaskOccurrences.FK_CareTaskOccurrences_CompletedBy`: `FOREIGN KEY([CompletedByUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskOccurrences.FK_CareTaskOccurrences_CreatedBy`: `FOREIGN KEY([CreatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskOccurrences.FK_CareTaskOccurrences_UpdatedBy`: `FOREIGN KEY([UpdatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskStatusHistories.FK_CareTaskStatusHistories_CareTaskOccurrences`: `FOREIGN KEY([CareTaskOccurrenceId]) REFERENCES [dbo].[CareTaskOccurrences] ([Id])`
- `CareTaskStatusHistories.FK_CareTaskStatusHistories_PerformedBy`: `FOREIGN KEY([PerformedByUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskTemplates.FK_CareTaskTemplates_Contracts`: `FOREIGN KEY([ContractId]) REFERENCES [dbo].[Contracts] ([Id])`
- `CareTaskTemplates.FK_CareTaskTemplates_CreatedBy`: `FOREIGN KEY([CreatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskTemplates.FK_CareTaskTemplates_ElderProfiles`: `FOREIGN KEY([ElderProfileId]) REFERENCES [dbo].[ElderProfiles] ([Id])`
- `CareTaskTemplates.FK_CareTaskTemplates_UpdatedBy`: `FOREIGN KEY([UpdatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `ContractScheduleSlots.FK_ContractScheduleSlots_Contracts`: `FOREIGN KEY([ContractId]) REFERENCES [dbo].[Contracts] ([Id])`
- `ContractScheduleSlots.FK_ContractScheduleSlots_CreatedBy`: `FOREIGN KEY([CreatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `ContractScheduleSlots.FK_ContractScheduleSlots_UpdatedBy`: `FOREIGN KEY([UpdatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `CustomerSupportRequestNotes.FK_CustomerSupportRequestNotes_Author`: `FOREIGN KEY([AuthorUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CustomerSupportRequestNotes.FK_CustomerSupportRequestNotes_Request`: `FOREIGN KEY([CustomerSupportRequestId]) REFERENCES [dbo].[CustomerSupportRequests] ([Id])`
- `CustomerSupportRequests.FK_CustomerSupportRequests_AssignedSupport`: `FOREIGN KEY([AssignedSupportUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CustomerSupportRequests.FK_CustomerSupportRequests_Requester`: `FOREIGN KEY([RequesterUserId]) REFERENCES [dbo].[Users] ([Id])`
- `Reports.FK_Reports_EscalatedBy`: `FOREIGN KEY([EscalatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `Reports.FK_Reports_ManagerDecidedBy`: `FOREIGN KEY([ManagerDecidedBy]) REFERENCES [dbo].[Users] ([Id])`
- `RolePermissions.FK_RolePermissions_Permissions`: `FOREIGN KEY([PermissionId]) REFERENCES [dbo].[Permissions] ([Id])`
- `RolePermissions.FK_RolePermissions_Roles`: `FOREIGN KEY([RoleId]) REFERENCES [dbo].[Roles] ([Id])`
- `UserAccountStatusHistories.FK_UserAccountStatusHistories_ChangedBy`: `FOREIGN KEY([CreatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `UserAccountStatusHistories.FK_UserAccountStatusHistories_User`: `FOREIGN KEY([UserId]) REFERENCES [dbo].[Users] ([Id])`
- `VerificationRequests.FK_VerificationRequests_CaregiverCertificates`: `FOREIGN KEY([CaregiverCertificateId]) REFERENCES [dbo].[CaregiverCertificates] ([Id])`

### index

Giống: 92; chỉ ở file đính kèm: 24; chỉ ở baseline: 1.

Giống: `AuditLogs.IX_AuditLogs_Action_CreatedAt`, `AuditLogs.IX_AuditLogs_UserId_CreatedAt`, `BlogCategories.UQ_BlogCategories_Slug`, `Blogs.IX_Blogs_AuthorUserId`, `Blogs.IX_Blogs_CategoryId`, `Blogs.IX_Blogs_Status_PublishedAt`, `Blogs.UQ_Blogs_Slug`, `BookingRecords.IX_BookingRecords_CareApplicationId`, `BookingRecords.IX_BookingRecords_CaregiverProfileId`, `BookingRecords.IX_BookingRecords_ContractTemplateId`, `BookingRecords.IX_BookingRecords_FamilyProfileId`, `BookingRecords.IX_BookingRecords_Status`, `CareApplications.IX_CareApplications_CareRequestId`, `CareApplications.IX_CareApplications_CaregiverProfileId`, `CareApplications.IX_CareApplications_Status`, `CareApplications.UQ_CareApplications_CareRequestId_CaregiverProfileId`, `CareRequests.IX_CareRequests_Coordinates`, `CareRequests.IX_CareRequests_ElderProfileId`, `CareRequests.IX_CareRequests_FamilyProfileId`, `CareRequests.IX_CareRequests_Location`, `CareRequests.IX_CareRequests_ModeratedBy`, `CareRequests.IX_CareRequests_Rate`, `CareRequests.IX_CareRequests_Search`, `CareRequests.IX_CareRequests_Status`, `CareRequests.IX_CareRequests_StatusFilter`, `CareRequirements.IX_CareRequirements_CareRequest`, `CareRequirements.IX_CareRequirements_SkillId`, `CareRequirements.UQ_CareRequirements_CareRequestId_SkillId`, `CareScheduleRequirements.IX_CareScheduleRequirements_Lookup`, `CareScheduleRequirements.UQ_CareScheduleRequirements`, `CaregiverAvailabilities.IX_CaregiverAvailabilities_Lookup`, `CaregiverAvailabilities.UQ_CaregiverAvailabilities_CaregiverProfileId_DayOfWeek_TimeSlot`, `CaregiverCertificates.IX_CaregiverCertificates_CaregiverProfileId`, `CaregiverProfiles.IX_CaregiverProfiles_AverageRating`, `CaregiverProfiles.IX_CaregiverProfiles_ExpectedRate`, `CaregiverProfiles.IX_CaregiverProfiles_Rate`, `CaregiverProfiles.IX_CaregiverProfiles_UserId`, `CaregiverProfiles.IX_CaregiverProfiles_VerificationFilter`, `CaregiverProfiles.IX_CaregiverProfiles_VerificationStatus`, `CaregiverProfiles.IX_CaregiverProfiles_VerifiedBy`, `CaregiverProfiles.UQ_CaregiverProfiles_UserId`, `CaregiverSkills.IX_CaregiverSkills_Profile`, `CaregiverSkills.IX_CaregiverSkills_SkillId`, `CaregiverSkills.UQ_CaregiverSkills_CaregiverProfileId_SkillId`, `Consultations.IX_Consultations_CareApplicationId`, `Consultations.IX_Consultations_CaregiverProfileId`, `Consultations.IX_Consultations_FamilyProfileId`, `ContactRequests.IX_ContactRequests_CaregiverProfileId`, `ContactRequests.UQ_ContactRequests_FamilyProfileId_CaregiverProfileId`, `Contracts.IX_Contracts_BookingRecordId`, `Contracts.IX_Contracts_ContractTemplateId`, `ConversationParticipants.IX_ConversationParticipants_UserId`, `ConversationParticipants.UQ_ConversationParticipants_ConversationId_UserId`, `Conversations.IX_Conversations_LastMessageAt`, `ElderProfiles.IX_ElderProfiles_FamilyProfileId`, `FAQs.IX_FAQs_Category_IsActive`, `FamilyProfiles.UQ_FamilyProfiles_UserId`, `FavoriteCareRequests.IX_FavoriteCareRequests_CareRequestId`, `FavoriteCareRequests.UQ_FavoriteCareRequests_CaregiverProfileId_CareRequestId`, `FavoriteCaregivers.IX_FavoriteCaregivers_CaregiverProfileId`, `FavoriteCaregivers.UQ_FavoriteCaregivers_FamilyProfileId_CaregiverProfileId`, `Messages.IX_Messages_ConversationId_CreatedAt`, `Messages.IX_Messages_SenderUserId`, `Notifications.IX_Notifications_UserId_IsRead`, `OtpCodes.IX_OtpCodes_UserId`, `RefreshTokens.IX_RefreshTokens_UserId`, `RefreshTokens.UQ_RefreshTokens_Token`, `Reports.IX_Reports_Entity`, `Reports.IX_Reports_HandledBy`, `Reports.IX_Reports_ReporterUserId`, `Reports.IX_Reports_Status_CreatedAt`, `Reviews.IX_Reviews_BookingRecordId`, `Reviews.IX_Reviews_RevieweeUserId`, `Reviews.UQ_Reviews_ReviewerUserId_BookingRecordId`, `Roles.UQ_Roles_Name`, `Skills.UQ_Skills_Name`, `SystemSettings.UQ_SystemSettings_Key`, `Transactions.IX_Transactions_Status`, `Transactions.IX_Transactions_UserId_CreatedAt`, `UserRoles.IX_UserRoles_RoleId`, `UserRoles.UQ_UserRoles_UserId_RoleId`, `UserSubscriptions.IX_UserSubscriptions_EndDate`, `UserSubscriptions.IX_UserSubscriptions_SubscriptionPlanId`, `UserSubscriptions.IX_UserSubscriptions_UserId_Status`, `Users.IX_Users_Coordinates`, `Users.IX_Users_Location`, `Users.IX_Users_Status`, `Users.UQ_Users_Email`, `Users.UQ_Users_PhoneNumber`, `VerificationDocuments.IX_VerificationDocuments_VerificationRequestId`, `VerificationRequests.IX_VerificationRequests_CaregiverProfileId_Status`, `VerificationRequests.IX_VerificationRequests_ReviewedBy`.

Chỉ ở file đính kèm:

- `AuditLogs.IX_AuditLogs_EntityType_EntityId_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_AuditLogs_EntityType_EntityId_CreatedAt] ON [dbo].[AuditLogs]( [EntityType] ASC, [EntityId] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `CareTaskEvidences.IX_CareTaskEvidences_OccurrenceId`: `CREATE NONCLUSTERED INDEX [IX_CareTaskEvidences_OccurrenceId] ON [dbo].[CareTaskEvidences]( [CareTaskOccurrenceId] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskEvidences.UQ_CareTaskEvidences_StorageKey`: `CREATE UNIQUE NONCLUSTERED INDEX [UQ_CareTaskEvidences_StorageKey] ON [dbo].[CareTaskEvidences]( [StorageProvider] ASC, [StorageKey] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskOccurrences.IX_CareTaskOccurrences_Status_ScheduledStart`: `CREATE NONCLUSTERED INDEX [IX_CareTaskOccurrences_Status_ScheduledStart] ON [dbo].[CareTaskOccurrences]( [Status] ASC, [ScheduledStartAtUtc] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskOccurrences.UQ_CareTaskOccurrences_Template_ScheduledStart`: `CREATE UNIQUE NONCLUSTERED INDEX [UQ_CareTaskOccurrences_Template_ScheduledStart] ON [dbo].[CareTaskOccurrences]( [CareTaskTemplateId] ASC, [ScheduledStartAtUtc] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskStatusHistories.IX_CareTaskStatusHistories_Occurrence_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_CareTaskStatusHistories_Occurrence_CreatedAt] ON [dbo].[CareTaskStatusHistories]( [CareTaskOccurrenceId] ASC, [CreatedAt] DESC )`
- `CareTaskTemplates.IX_CareTaskTemplates_ContractId_IsActive`: `CREATE NONCLUSTERED INDEX [IX_CareTaskTemplates_ContractId_IsActive] ON [dbo].[CareTaskTemplates]( [ContractId] ASC, [IsActive] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskTemplates.IX_CareTaskTemplates_ElderProfileId`: `CREATE NONCLUSTERED INDEX [IX_CareTaskTemplates_ElderProfileId] ON [dbo].[CareTaskTemplates]( [ElderProfileId] ASC ) WHERE ([IsDeleted]=(0))`
- `ContractScheduleSlots.IX_ContractScheduleSlots_ContractId`: `CREATE NONCLUSTERED INDEX [IX_ContractScheduleSlots_ContractId] ON [dbo].[ContractScheduleSlots]( [ContractId] ASC ) WHERE ([IsDeleted]=(0))`
- `ContractScheduleSlots.UQ_ContractScheduleSlots`: `CREATE UNIQUE NONCLUSTERED INDEX [UQ_ContractScheduleSlots] ON [dbo].[ContractScheduleSlots]( [ContractId] ASC, [DayOfWeek] ASC, [TimeSlot] ASC ) WHERE ([IsDeleted]=(0))`
- `CustomerSupportRequestNotes.IX_CustomerSupportRequestNotes_RequestId_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequestNotes_RequestId_CreatedAt] ON [dbo].[CustomerSupportRequestNotes]( [CustomerSupportRequestId] ASC, [CreatedAt] ASC ) WHERE ([IsDeleted]=(0))`
- `CustomerSupportRequests.IX_CustomerSupportRequests_AssignedSupportUserId`: `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequests_AssignedSupportUserId] ON [dbo].[CustomerSupportRequests]( [AssignedSupportUserId] ASC, [Status] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `CustomerSupportRequests.IX_CustomerSupportRequests_RequesterUserId`: `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequests_RequesterUserId] ON [dbo].[CustomerSupportRequests]( [RequesterUserId] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `CustomerSupportRequests.IX_CustomerSupportRequests_Status_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequests_Status_CreatedAt] ON [dbo].[CustomerSupportRequests]( [Status] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `Messages.IX_Messages_RelatedEntity`: `CREATE NONCLUSTERED INDEX [IX_Messages_RelatedEntity] ON [dbo].[Messages]( [RelatedEntityType] ASC, [RelatedEntityId] ASC ) WHERE ([IsDeleted]=(0) AND [RelatedEntityId] IS NOT NULL)`
- `Reports.IX_Reports_EscalatedBy`: `CREATE NONCLUSTERED INDEX [IX_Reports_EscalatedBy] ON [dbo].[Reports]( [EscalatedBy] ASC )`
- `Reports.IX_Reports_ManagerDecidedBy`: `CREATE NONCLUSTERED INDEX [IX_Reports_ManagerDecidedBy] ON [dbo].[Reports]( [ManagerDecidedBy] ASC )`
- `Reports.IX_Reports_Status_Severity_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_Reports_Status_Severity_CreatedAt] ON [dbo].[Reports]( [Status] ASC, [Severity] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `Transactions.IX_Transactions_FinanceReport`: `CREATE NONCLUSTERED INDEX [IX_Transactions_FinanceReport] ON [dbo].[Transactions]( [PaymentProvider] ASC, [Status] ASC, [CompletedAt] ASC ) WHERE ([IsDeleted]=(0))`
- `Transactions.UX_Transactions_PaymentGatewayTransactionId`: `CREATE UNIQUE NONCLUSTERED INDEX [UX_Transactions_PaymentGatewayTransactionId] ON [dbo].[Transactions]( [PaymentGatewayTransactionId] ASC ) WHERE ([PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted]=(0))`
- `UserAccountStatusHistories.IX_UserAccountStatusHistories_UserId_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_UserAccountStatusHistories_UserId_CreatedAt] ON [dbo].[UserAccountStatusHistories]( [UserId] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `UserSubscriptions.UX_UserSubscriptions_PaymentTransactionId`: `CREATE UNIQUE NONCLUSTERED INDEX [UX_UserSubscriptions_PaymentTransactionId] ON [dbo].[UserSubscriptions]( [PaymentTransactionId] ASC ) WHERE ([PaymentTransactionId] IS NOT NULL AND [IsDeleted]=(0))`
- `Users.IX_Users_LockedUntilUtc`: `CREATE NONCLUSTERED INDEX [IX_Users_LockedUntilUtc] ON [dbo].[Users]( [LockedUntilUtc] ASC ) WHERE ([IsDeleted]=(0) AND [LockedUntilUtc] IS NOT NULL)`
- `VerificationRequests.IX_VerificationRequests_CaregiverCertificateId_Status`: `CREATE NONCLUSTERED INDEX [IX_VerificationRequests_CaregiverCertificateId_Status] ON [dbo].[VerificationRequests]( [CaregiverCertificateId] ASC, [Status] ASC ) WHERE ([IsDeleted]=(0))`

Chỉ ở baseline:

- `UserSubscriptions.IX_UserSubscriptions_PaymentTransactionId`: `CREATE NONCLUSTERED INDEX [IX_UserSubscriptions_PaymentTransactionId] ON [dbo].[UserSubscriptions]( [PaymentTransactionId] ASC )`

### check

Giống: 0; chỉ ở file đính kèm: 18; chỉ ở baseline: 0.

Giống: không có.

Chỉ ở file đính kèm:

- `BookingRecords.CK_BookingRecords_Status`: `CHECK (([Status]=(2) OR [Status]=(1) OR [Status]=(0)))`
- `CareTaskEvidences.CK_CareTaskEvidences_Duration`: `CHECK (([DurationSeconds] IS NULL OR [DurationSeconds]>=(0)))`
- `CareTaskEvidences.CK_CareTaskEvidences_FileSize`: `CHECK (([FileSizeBytes]>(0)))`
- `CareTaskEvidences.CK_CareTaskEvidences_MediaType`: `CHECK (([MediaType]=(2) OR [MediaType]=(1)))`
- `CareTaskOccurrences.CK_CareTaskOccurrences_Status`: `CHECK (([Status]=(4) OR [Status]=(3) OR [Status]=(2) OR [Status]=(1) OR [Status]=(0)))`
- `CareTaskOccurrences.CK_CareTaskOccurrences_TimeRange`: `CHECK (([ScheduledEndAtUtc] IS NULL OR [ScheduledEndAtUtc]>[ScheduledStartAtUtc]))`
- `CareTaskStatusHistories.CK_CareTaskStatusHistories_NewStatus`: `CHECK (([NewStatus]=(4) OR [NewStatus]=(3) OR [NewStatus]=(2) OR [NewStatus]=(1) OR [NewStatus]=(0)))`
- `CareTaskStatusHistories.CK_CareTaskStatusHistories_PreviousStatus`: `CHECK (([PreviousStatus] IS NULL OR ([PreviousStatus]=(4) OR [PreviousStatus]=(3) OR [PreviousStatus]=(2) OR [PreviousStatus]=(1) OR [PreviousStatus]=(0))))`
- `CareTaskTemplates.CK_CareTaskTemplates_DateRange`: `CHECK (([EndDate] IS NULL OR [EndDate]>=[StartDate]))`
- `CareTaskTemplates.CK_CareTaskTemplates_DaysOfWeekMask`: `CHECK (([DaysOfWeekMask] IS NULL OR [DaysOfWeekMask]>=(1) AND [DaysOfWeekMask]<=(127)))`
- `CareTaskTemplates.CK_CareTaskTemplates_ReminderOffset`: `CHECK (([ReminderOffsetMinutes]>=(0) AND [ReminderOffsetMinutes]<=(1440)))`
- `CareTaskTemplates.CK_CareTaskTemplates_RepeatPattern`: `CHECK (([RepeatPattern]=(2) OR [RepeatPattern]=(1) OR [RepeatPattern]=(0)))`
- `CareTaskTemplates.CK_CareTaskTemplates_TimeRange`: `CHECK (([ScheduledEndTime] IS NULL OR [ScheduledEndTime]>[ScheduledStartTime]))`
- `ContractScheduleSlots.CK_ContractScheduleSlots_DayOfWeek`: `CHECK (([DayOfWeek]>=(0) AND [DayOfWeek]<=(6)))`
- `ContractScheduleSlots.CK_ContractScheduleSlots_TimeSlot`: `CHECK (([TimeSlot]>=(0) AND [TimeSlot]<=(3)))`
- `Contracts.CK_Contracts_Status`: `CHECK (([Status]=(2) OR [Status]=(1) OR [Status]=(0)))`
- `CustomerSupportRequests.CK_CustomerSupportRequests_Status`: `CHECK (([Status]=(3) OR [Status]=(2) OR [Status]=(1) OR [Status]=(0)))`
- `Reports.CK_Reports_Severity`: `CHECK (([Severity]=(2) OR [Severity]=(1) OR [Severity]=(0)))`

### default

Giống: 91; chỉ ở file đính kèm: 25; chỉ ở baseline: 0.

Giống: `AuditLogs.CreatedAt`, `AuditLogs.Id`, `BlogCategories.CreatedAt`, `BlogCategories.Id`, `Blogs.CreatedAt`, `Blogs.Id`, `BookingRecords.CreatedAt`, `BookingRecords.Id`, `CareApplications.CreatedAt`, `CareApplications.Id`, `CareRequests.CreatedAt`, `CareRequests.Id`, `CareRequirements.CreatedAt`, `CareRequirements.Id`, `CareRequirements.IsRequired`, `CareScheduleRequirements.CreatedAt`, `CareScheduleRequirements.Id`, `CareScheduleRequirements.IsRequired`, `CaregiverAvailabilities.CreatedAt`, `CaregiverAvailabilities.Id`, `CaregiverAvailabilities.IsAvailable`, `CaregiverCertificates.CreatedAt`, `CaregiverCertificates.Id`, `CaregiverProfiles.CreatedAt`, `CaregiverProfiles.Id`, `CaregiverSkills.CreatedAt`, `CaregiverSkills.Id`, `Consultations.CreatedAt`, `Consultations.Id`, `ContactRequests.CreatedAt`, `ContactRequests.Id`, `ContractTemplates.CreatedAt`, `ContractTemplates.Id`, `ContractTemplates.IsActive`, `Contracts.CreatedAt`, `Contracts.Id`, `ConversationParticipants.CreatedAt`, `ConversationParticipants.Id`, `ConversationParticipants.JoinedAt`, `Conversations.CreatedAt`, `Conversations.Id`, `ElderProfiles.CreatedAt`, `ElderProfiles.Id`, `FAQs.CreatedAt`, `FAQs.Id`, `FAQs.IsActive`, `FamilyProfiles.CreatedAt`, `FamilyProfiles.Id`, `FavoriteCareRequests.CreatedAt`, `FavoriteCareRequests.Id`, `FavoriteCaregivers.CreatedAt`, `FavoriteCaregivers.Id`, `Messages.CreatedAt`, `Messages.Id`, `Notifications.CreatedAt`, `Notifications.Id`, `OtpCodes.CreatedAt`, `OtpCodes.Id`, `RefreshTokens.CreatedAt`, `RefreshTokens.Id`, `Reports.CreatedAt`, `Reports.Id`, `Reviews.CreatedAt`, `Reviews.Id`, `Reviews.IsVisible`, `Roles.CreatedAt`, `Roles.Id`, `Skills.CreatedAt`, `Skills.Id`, `Skills.IsActive`, `SubscriptionPlans.CanUseRecommendation`, `SubscriptionPlans.CreatedAt`, `SubscriptionPlans.Id`, `SubscriptionPlans.IsActive`, `SystemSettings.CreatedAt`, `SystemSettings.Id`, `Transactions.CreatedAt`, `Transactions.Id`, `Transactions.PaymentProvider`, `UserRoles.CreatedAt`, `UserRoles.Id`, `UserSubscriptions.CreatedAt`, `UserSubscriptions.Id`, `Users.CreatedAt`, `Users.Id`, `Users.Status`, `VerificationDocuments.CreatedAt`, `VerificationDocuments.Id`, `VerificationRequests.CreatedAt`, `VerificationRequests.Id`, `VerificationRequests.RequestType`.

Chỉ ở file đính kèm:

- `CareTaskEvidences.IsDeleted`: `((0))`
- `CareTaskEvidences.StorageProvider`: `(N'AzureBlob')`
- `CareTaskOccurrences.IsDeleted`: `((0))`
- `CareTaskOccurrences.Status`: `((0))`
- `CareTaskTemplates.IsActive`: `((1))`
- `CareTaskTemplates.IsDeleted`: `((0))`
- `CareTaskTemplates.ReminderOffsetMinutes`: `((0))`
- `CareTaskTemplates.TimeZoneId`: `(N'SE Asia Standard Time')`
- `ContractScheduleSlots.CreatedAt`: `(getutcdate())`
- `ContractScheduleSlots.Id`: `(newid())`
- `ContractScheduleSlots.IsDeleted`: `((0))`
- `CustomerSupportRequestNotes.CreatedAt`: `(sysutcdatetime())`
- `CustomerSupportRequestNotes.IsDeleted`: `((0))`
- `CustomerSupportRequestNotes.IsInternal`: `((1))`
- `CustomerSupportRequests.CreatedAt`: `(sysutcdatetime())`
- `CustomerSupportRequests.IsDeleted`: `((0))`
- `CustomerSupportRequests.Status`: `((0))`
- `Permissions.CreatedAt`: `(sysutcdatetime())`
- `Permissions.IsDeleted`: `((0))`
- `Reports.Severity`: `((0))`
- `RolePermissions.CreatedAt`: `(sysutcdatetime())`
- `RolePermissions.IsDeleted`: `((0))`
- `UserAccountStatusHistories.CreatedAt`: `(sysutcdatetime())`
- `UserAccountStatusHistories.IsDeleted`: `((0))`
- `Users.FailedLoginCount`: `((0))`

## So với `Database\CareNest_Update_13102026.sql`

Bảng: nguồn 50, đối chiếu 50.

### tables

Giống: 49; chỉ ở file đính kèm: 0; chỉ ở baseline: 0.

Giống: `AuditLogs`, `BlogCategories`, `Blogs`, `BookingRecords`, `CareApplications`, `CareRequests`, `CareRequirements`, `CareScheduleRequirements`, `CareTaskEvidences`, `CareTaskOccurrences`, `CareTaskStatusHistories`, `CareTaskTemplates`, `CaregiverAvailabilities`, `CaregiverCertificates`, `CaregiverProfiles`, `CaregiverSkills`, `Consultations`, `ContactRequests`, `ContractScheduleSlots`, `ContractTemplates`, `Contracts`, `ConversationParticipants`, `Conversations`, `CustomerSupportRequestNotes`, `CustomerSupportRequests`, `ElderProfiles`, `FAQs`, `FamilyProfiles`, `FavoriteCareRequests`, `FavoriteCaregivers`, `Messages`, `Notifications`, `OtpCodes`, `Permissions`, `RefreshTokens`, `Reports`, `Reviews`, `RoleConsolidationUserRoleBackup`, `RolePermissions`, `Roles`, `Skills`, `SubscriptionPlans`, `SystemSettings`, `UserAccountStatusHistories`, `UserRoles`, `UserSubscriptions`, `Users`, `VerificationDocuments`, `VerificationRequests`.

#### Transactions

| Cột | Baseline | File đính kèm |
|---|---|---|
| `PaymentProvider` | `THIẾU` | `[int] NOT NULL` |
| `RowVersion` | `THIẾU` | `[timestamp] NOT NULL` |

### pk

Giống: 52; chỉ ở file đính kèm: 0; chỉ ở baseline: 0.

Giống: `AuditLogs.PK_AuditLogs`, `BlogCategories.PK_BlogCategories`, `Blogs.PK_Blogs`, `BookingRecords.PK_BookingRecords`, `CareApplications.PK_CareApplications`, `CareRequests.PK_CareRequests`, `CareRequirements.PK_CareRequirements`, `CareScheduleRequirements.PK_CareScheduleRequirements`, `CareTaskEvidences.PK_CareTaskEvidences`, `CareTaskOccurrences.PK_CareTaskOccurrences`, `CareTaskStatusHistories.PK_CareTaskStatusHistories`, `CareTaskTemplates.PK_CareTaskTemplates`, `CaregiverAvailabilities.PK_CaregiverAvailabilities`, `CaregiverCertificates.PK_CaregiverCertificates`, `CaregiverProfiles.PK_CaregiverProfiles`, `CaregiverSkills.PK_CaregiverSkills`, `Consultations.PK_Consultations`, `ContactRequests.PK_ContactRequests`, `ContractScheduleSlots.PK_ContractScheduleSlots`, `ContractTemplates.PK_ContractTemplates`, `Contracts.PK_Contracts`, `ConversationParticipants.PK_ConversationParticipants`, `Conversations.PK_Conversations`, `CustomerSupportRequestNotes.PK_CustomerSupportRequestNotes`, `CustomerSupportRequests.PK_CustomerSupportRequests`, `ElderProfiles.PK_ElderProfiles`, `FAQs.PK_FAQs`, `FamilyProfiles.PK_FamilyProfiles`, `FavoriteCareRequests.PK_FavoriteCareRequests`, `FavoriteCaregivers.PK_FavoriteCaregivers`, `Messages.PK_Messages`, `Notifications.PK_Notifications`, `OtpCodes.PK_OtpCodes`, `Permissions.PK_Permissions`, `Permissions.UQ_Permissions_Code`, `RefreshTokens.PK_RefreshTokens`, `Reports.PK_Reports`, `Reviews.PK_Reviews`, `RoleConsolidationUserRoleBackup.PK_RoleConsolidationUserRoleBackup`, `RolePermissions.PK_RolePermissions`, `RolePermissions.UQ_RolePermissions_RoleId_PermissionId`, `Roles.PK_Roles`, `Skills.PK_Skills`, `SubscriptionPlans.PK_SubscriptionPlans`, `SystemSettings.PK_SystemSettings`, `Transactions.PK_Transactions`, `UserAccountStatusHistories.PK_UserAccountStatusHistories`, `UserRoles.PK_UserRoles`, `UserSubscriptions.PK_UserSubscriptions`, `Users.PK_Users`, `VerificationDocuments.PK_VerificationDocuments`, `VerificationRequests.PK_VerificationRequests`.

### fk

Giống: 81; chỉ ở file đính kèm: 0; chỉ ở baseline: 0.

Giống: `AuditLogs.FK_AuditLogs_Users`, `Blogs.FK_Blogs_BlogCategories`, `Blogs.FK_Blogs_Users`, `BookingRecords.FK_BookingRecords_CareApplications`, `BookingRecords.FK_BookingRecords_CaregiverProfiles`, `BookingRecords.FK_BookingRecords_ContractTemplates`, `BookingRecords.FK_BookingRecords_FamilyProfiles`, `CareApplications.FK_CareApplications_CareRequests`, `CareApplications.FK_CareApplications_CaregiverProfiles`, `CareRequests.FK_CareRequests_ElderProfiles`, `CareRequests.FK_CareRequests_FamilyProfiles`, `CareRequests.FK_CareRequests_ModeratedBy`, `CareRequirements.FK_CareRequirements_CareRequests`, `CareRequirements.FK_CareRequirements_Skills`, `CareScheduleRequirements.FK_CareScheduleRequirements_CareRequests`, `CareTaskEvidences.FK_CareTaskEvidences_CareTaskOccurrences`, `CareTaskEvidences.FK_CareTaskEvidences_UploadedBy`, `CareTaskOccurrences.FK_CareTaskOccurrences_CareTaskTemplates`, `CareTaskOccurrences.FK_CareTaskOccurrences_CompletedBy`, `CareTaskOccurrences.FK_CareTaskOccurrences_CreatedBy`, `CareTaskOccurrences.FK_CareTaskOccurrences_UpdatedBy`, `CareTaskStatusHistories.FK_CareTaskStatusHistories_CareTaskOccurrences`, `CareTaskStatusHistories.FK_CareTaskStatusHistories_PerformedBy`, `CareTaskTemplates.FK_CareTaskTemplates_Contracts`, `CareTaskTemplates.FK_CareTaskTemplates_CreatedBy`, `CareTaskTemplates.FK_CareTaskTemplates_ElderProfiles`, `CareTaskTemplates.FK_CareTaskTemplates_UpdatedBy`, `CaregiverAvailabilities.FK_CaregiverAvailabilities_CaregiverProfiles`, `CaregiverCertificates.FK_CaregiverCertificates_CaregiverProfiles`, `CaregiverProfiles.FK_CaregiverProfiles_Users`, `CaregiverProfiles.FK_CaregiverProfiles_VerifiedBy`, `CaregiverSkills.FK_CaregiverSkills_CaregiverProfiles`, `CaregiverSkills.FK_CaregiverSkills_Skills`, `Consultations.FK_Consultations_CareApplications`, `Consultations.FK_Consultations_CaregiverProfiles`, `Consultations.FK_Consultations_FamilyProfiles`, `ContactRequests.FK_ContactRequests_CaregiverProfiles`, `ContactRequests.FK_ContactRequests_FamilyProfiles`, `ContractScheduleSlots.FK_ContractScheduleSlots_Contracts`, `ContractScheduleSlots.FK_ContractScheduleSlots_CreatedBy`, `ContractScheduleSlots.FK_ContractScheduleSlots_UpdatedBy`, `Contracts.FK_Contracts_BookingRecords`, `Contracts.FK_Contracts_ContractTemplates`, `ConversationParticipants.FK_ConversationParticipants_Conversations`, `ConversationParticipants.FK_ConversationParticipants_Users`, `CustomerSupportRequestNotes.FK_CustomerSupportRequestNotes_Author`, `CustomerSupportRequestNotes.FK_CustomerSupportRequestNotes_Request`, `CustomerSupportRequests.FK_CustomerSupportRequests_AssignedSupport`, `CustomerSupportRequests.FK_CustomerSupportRequests_Requester`, `ElderProfiles.FK_ElderProfiles_FamilyProfiles`, `FamilyProfiles.FK_FamilyProfiles_Users`, `FavoriteCareRequests.FK_FavoriteCareRequests_CareRequests`, `FavoriteCareRequests.FK_FavoriteCareRequests_CaregiverProfiles`, `FavoriteCaregivers.FK_FavoriteCaregivers_CaregiverProfiles`, `FavoriteCaregivers.FK_FavoriteCaregivers_FamilyProfiles`, `Messages.FK_Messages_Conversations`, `Messages.FK_Messages_Users`, `Notifications.FK_Notifications_Users`, `OtpCodes.FK_OtpCodes_Users`, `RefreshTokens.FK_RefreshTokens_Users`, `Reports.FK_Reports_EscalatedBy`, `Reports.FK_Reports_HandledBy`, `Reports.FK_Reports_ManagerDecidedBy`, `Reports.FK_Reports_Reporter`, `Reviews.FK_Reviews_BookingRecords`, `Reviews.FK_Reviews_Reviewee`, `Reviews.FK_Reviews_Reviewer`, `RolePermissions.FK_RolePermissions_Permissions`, `RolePermissions.FK_RolePermissions_Roles`, `Transactions.FK_Transactions_Users`, `UserAccountStatusHistories.FK_UserAccountStatusHistories_ChangedBy`, `UserAccountStatusHistories.FK_UserAccountStatusHistories_User`, `UserRoles.FK_UserRoles_Roles`, `UserRoles.FK_UserRoles_Users`, `UserSubscriptions.FK_UserSubscriptions_SubscriptionPlans`, `UserSubscriptions.FK_UserSubscriptions_Transactions`, `UserSubscriptions.FK_UserSubscriptions_Users`, `VerificationDocuments.FK_VerificationDocuments_VerificationRequests`, `VerificationRequests.FK_VerificationRequests_CaregiverCertificates`, `VerificationRequests.FK_VerificationRequests_CaregiverProfiles`, `VerificationRequests.FK_VerificationRequests_Users`.

### index

Giống: 113; chỉ ở file đính kèm: 3; chỉ ở baseline: 1.

Giống: `AuditLogs.IX_AuditLogs_Action_CreatedAt`, `AuditLogs.IX_AuditLogs_EntityType_EntityId_CreatedAt`, `AuditLogs.IX_AuditLogs_UserId_CreatedAt`, `BlogCategories.UQ_BlogCategories_Slug`, `Blogs.IX_Blogs_AuthorUserId`, `Blogs.IX_Blogs_CategoryId`, `Blogs.IX_Blogs_Status_PublishedAt`, `Blogs.UQ_Blogs_Slug`, `BookingRecords.IX_BookingRecords_CareApplicationId`, `BookingRecords.IX_BookingRecords_CaregiverProfileId`, `BookingRecords.IX_BookingRecords_ContractTemplateId`, `BookingRecords.IX_BookingRecords_FamilyProfileId`, `BookingRecords.IX_BookingRecords_Status`, `CareApplications.IX_CareApplications_CareRequestId`, `CareApplications.IX_CareApplications_CaregiverProfileId`, `CareApplications.IX_CareApplications_Status`, `CareApplications.UQ_CareApplications_CareRequestId_CaregiverProfileId`, `CareRequests.IX_CareRequests_Coordinates`, `CareRequests.IX_CareRequests_ElderProfileId`, `CareRequests.IX_CareRequests_FamilyProfileId`, `CareRequests.IX_CareRequests_Location`, `CareRequests.IX_CareRequests_ModeratedBy`, `CareRequests.IX_CareRequests_Rate`, `CareRequests.IX_CareRequests_Search`, `CareRequests.IX_CareRequests_Status`, `CareRequests.IX_CareRequests_StatusFilter`, `CareRequirements.IX_CareRequirements_CareRequest`, `CareRequirements.IX_CareRequirements_SkillId`, `CareRequirements.UQ_CareRequirements_CareRequestId_SkillId`, `CareScheduleRequirements.IX_CareScheduleRequirements_Lookup`, `CareScheduleRequirements.UQ_CareScheduleRequirements`, `CareTaskEvidences.IX_CareTaskEvidences_OccurrenceId`, `CareTaskEvidences.UQ_CareTaskEvidences_StorageKey`, `CareTaskOccurrences.IX_CareTaskOccurrences_Status_ScheduledStart`, `CareTaskOccurrences.UQ_CareTaskOccurrences_Template_ScheduledStart`, `CareTaskStatusHistories.IX_CareTaskStatusHistories_Occurrence_CreatedAt`, `CareTaskTemplates.IX_CareTaskTemplates_ContractId_IsActive`, `CareTaskTemplates.IX_CareTaskTemplates_ElderProfileId`, `CaregiverAvailabilities.IX_CaregiverAvailabilities_Lookup`, `CaregiverAvailabilities.UQ_CaregiverAvailabilities_CaregiverProfileId_DayOfWeek_TimeSlot`, `CaregiverCertificates.IX_CaregiverCertificates_CaregiverProfileId`, `CaregiverProfiles.IX_CaregiverProfiles_AverageRating`, `CaregiverProfiles.IX_CaregiverProfiles_ExpectedRate`, `CaregiverProfiles.IX_CaregiverProfiles_Rate`, `CaregiverProfiles.IX_CaregiverProfiles_UserId`, `CaregiverProfiles.IX_CaregiverProfiles_VerificationFilter`, `CaregiverProfiles.IX_CaregiverProfiles_VerificationStatus`, `CaregiverProfiles.IX_CaregiverProfiles_VerifiedBy`, `CaregiverProfiles.UQ_CaregiverProfiles_UserId`, `CaregiverSkills.IX_CaregiverSkills_Profile`, `CaregiverSkills.IX_CaregiverSkills_SkillId`, `CaregiverSkills.UQ_CaregiverSkills_CaregiverProfileId_SkillId`, `Consultations.IX_Consultations_CareApplicationId`, `Consultations.IX_Consultations_CaregiverProfileId`, `Consultations.IX_Consultations_FamilyProfileId`, `ContactRequests.IX_ContactRequests_CaregiverProfileId`, `ContactRequests.UQ_ContactRequests_FamilyProfileId_CaregiverProfileId`, `ContractScheduleSlots.IX_ContractScheduleSlots_ContractId`, `ContractScheduleSlots.UQ_ContractScheduleSlots`, `Contracts.IX_Contracts_BookingRecordId`, `Contracts.IX_Contracts_ContractTemplateId`, `ConversationParticipants.IX_ConversationParticipants_UserId`, `ConversationParticipants.UQ_ConversationParticipants_ConversationId_UserId`, `Conversations.IX_Conversations_LastMessageAt`, `CustomerSupportRequestNotes.IX_CustomerSupportRequestNotes_RequestId_CreatedAt`, `CustomerSupportRequests.IX_CustomerSupportRequests_AssignedSupportUserId`, `CustomerSupportRequests.IX_CustomerSupportRequests_RequesterUserId`, `CustomerSupportRequests.IX_CustomerSupportRequests_Status_CreatedAt`, `ElderProfiles.IX_ElderProfiles_FamilyProfileId`, `FAQs.IX_FAQs_Category_IsActive`, `FamilyProfiles.UQ_FamilyProfiles_UserId`, `FavoriteCareRequests.IX_FavoriteCareRequests_CareRequestId`, `FavoriteCareRequests.UQ_FavoriteCareRequests_CaregiverProfileId_CareRequestId`, `FavoriteCaregivers.IX_FavoriteCaregivers_CaregiverProfileId`, `FavoriteCaregivers.UQ_FavoriteCaregivers_FamilyProfileId_CaregiverProfileId`, `Messages.IX_Messages_ConversationId_CreatedAt`, `Messages.IX_Messages_RelatedEntity`, `Messages.IX_Messages_SenderUserId`, `Notifications.IX_Notifications_UserId_IsRead`, `OtpCodes.IX_OtpCodes_UserId`, `RefreshTokens.IX_RefreshTokens_UserId`, `RefreshTokens.UQ_RefreshTokens_Token`, `Reports.IX_Reports_Entity`, `Reports.IX_Reports_EscalatedBy`, `Reports.IX_Reports_HandledBy`, `Reports.IX_Reports_ManagerDecidedBy`, `Reports.IX_Reports_ReporterUserId`, `Reports.IX_Reports_Status_CreatedAt`, `Reports.IX_Reports_Status_Severity_CreatedAt`, `Reviews.IX_Reviews_BookingRecordId`, `Reviews.IX_Reviews_RevieweeUserId`, `Reviews.UQ_Reviews_ReviewerUserId_BookingRecordId`, `Roles.UQ_Roles_Name`, `Skills.UQ_Skills_Name`, `SystemSettings.UQ_SystemSettings_Key`, `Transactions.IX_Transactions_Status`, `Transactions.IX_Transactions_UserId_CreatedAt`, `UserAccountStatusHistories.IX_UserAccountStatusHistories_UserId_CreatedAt`, `UserRoles.IX_UserRoles_RoleId`, `UserRoles.UQ_UserRoles_UserId_RoleId`, `UserSubscriptions.IX_UserSubscriptions_EndDate`, `UserSubscriptions.IX_UserSubscriptions_SubscriptionPlanId`, `UserSubscriptions.IX_UserSubscriptions_UserId_Status`, `Users.IX_Users_Coordinates`, `Users.IX_Users_Location`, `Users.IX_Users_LockedUntilUtc`, `Users.IX_Users_Status`, `Users.UQ_Users_Email`, `Users.UQ_Users_PhoneNumber`, `VerificationDocuments.IX_VerificationDocuments_VerificationRequestId`, `VerificationRequests.IX_VerificationRequests_CaregiverCertificateId_Status`, `VerificationRequests.IX_VerificationRequests_CaregiverProfileId_Status`, `VerificationRequests.IX_VerificationRequests_ReviewedBy`.

Chỉ ở file đính kèm:

- `Transactions.IX_Transactions_FinanceReport`: `CREATE NONCLUSTERED INDEX [IX_Transactions_FinanceReport] ON [dbo].[Transactions]( [PaymentProvider] ASC, [Status] ASC, [CompletedAt] ASC ) WHERE ([IsDeleted]=(0))`
- `Transactions.UX_Transactions_PaymentGatewayTransactionId`: `CREATE UNIQUE NONCLUSTERED INDEX [UX_Transactions_PaymentGatewayTransactionId] ON [dbo].[Transactions]( [PaymentGatewayTransactionId] ASC ) WHERE ([PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted]=(0))`
- `UserSubscriptions.UX_UserSubscriptions_PaymentTransactionId`: `CREATE UNIQUE NONCLUSTERED INDEX [UX_UserSubscriptions_PaymentTransactionId] ON [dbo].[UserSubscriptions]( [PaymentTransactionId] ASC ) WHERE ([PaymentTransactionId] IS NOT NULL AND [IsDeleted]=(0))`

Chỉ ở baseline:

- `UserSubscriptions.IX_UserSubscriptions_PaymentTransactionId`: `CREATE NONCLUSTERED INDEX [IX_UserSubscriptions_PaymentTransactionId] ON [dbo].[UserSubscriptions]( [PaymentTransactionId] ASC )`

### check

Giống: 18; chỉ ở file đính kèm: 0; chỉ ở baseline: 0.

Giống: `BookingRecords.CK_BookingRecords_Status`, `CareTaskEvidences.CK_CareTaskEvidences_Duration`, `CareTaskEvidences.CK_CareTaskEvidences_FileSize`, `CareTaskEvidences.CK_CareTaskEvidences_MediaType`, `CareTaskOccurrences.CK_CareTaskOccurrences_Status`, `CareTaskOccurrences.CK_CareTaskOccurrences_TimeRange`, `CareTaskStatusHistories.CK_CareTaskStatusHistories_NewStatus`, `CareTaskStatusHistories.CK_CareTaskStatusHistories_PreviousStatus`, `CareTaskTemplates.CK_CareTaskTemplates_DateRange`, `CareTaskTemplates.CK_CareTaskTemplates_DaysOfWeekMask`, `CareTaskTemplates.CK_CareTaskTemplates_ReminderOffset`, `CareTaskTemplates.CK_CareTaskTemplates_RepeatPattern`, `CareTaskTemplates.CK_CareTaskTemplates_TimeRange`, `ContractScheduleSlots.CK_ContractScheduleSlots_DayOfWeek`, `ContractScheduleSlots.CK_ContractScheduleSlots_TimeSlot`, `Contracts.CK_Contracts_Status`, `CustomerSupportRequests.CK_CustomerSupportRequests_Status`, `Reports.CK_Reports_Severity`.

### default

Giống: 115; chỉ ở file đính kèm: 1; chỉ ở baseline: 0.

Giống: `AuditLogs.CreatedAt`, `AuditLogs.Id`, `BlogCategories.CreatedAt`, `BlogCategories.Id`, `Blogs.CreatedAt`, `Blogs.Id`, `BookingRecords.CreatedAt`, `BookingRecords.Id`, `CareApplications.CreatedAt`, `CareApplications.Id`, `CareRequests.CreatedAt`, `CareRequests.Id`, `CareRequirements.CreatedAt`, `CareRequirements.Id`, `CareRequirements.IsRequired`, `CareScheduleRequirements.CreatedAt`, `CareScheduleRequirements.Id`, `CareScheduleRequirements.IsRequired`, `CareTaskEvidences.IsDeleted`, `CareTaskEvidences.StorageProvider`, `CareTaskOccurrences.IsDeleted`, `CareTaskOccurrences.Status`, `CareTaskTemplates.IsActive`, `CareTaskTemplates.IsDeleted`, `CareTaskTemplates.ReminderOffsetMinutes`, `CareTaskTemplates.TimeZoneId`, `CaregiverAvailabilities.CreatedAt`, `CaregiverAvailabilities.Id`, `CaregiverAvailabilities.IsAvailable`, `CaregiverCertificates.CreatedAt`, `CaregiverCertificates.Id`, `CaregiverProfiles.CreatedAt`, `CaregiverProfiles.Id`, `CaregiverSkills.CreatedAt`, `CaregiverSkills.Id`, `Consultations.CreatedAt`, `Consultations.Id`, `ContactRequests.CreatedAt`, `ContactRequests.Id`, `ContractScheduleSlots.CreatedAt`, `ContractScheduleSlots.Id`, `ContractScheduleSlots.IsDeleted`, `ContractTemplates.CreatedAt`, `ContractTemplates.Id`, `ContractTemplates.IsActive`, `Contracts.CreatedAt`, `Contracts.Id`, `ConversationParticipants.CreatedAt`, `ConversationParticipants.Id`, `ConversationParticipants.JoinedAt`, `Conversations.CreatedAt`, `Conversations.Id`, `CustomerSupportRequestNotes.CreatedAt`, `CustomerSupportRequestNotes.IsDeleted`, `CustomerSupportRequestNotes.IsInternal`, `CustomerSupportRequests.CreatedAt`, `CustomerSupportRequests.IsDeleted`, `CustomerSupportRequests.Status`, `ElderProfiles.CreatedAt`, `ElderProfiles.Id`, `FAQs.CreatedAt`, `FAQs.Id`, `FAQs.IsActive`, `FamilyProfiles.CreatedAt`, `FamilyProfiles.Id`, `FavoriteCareRequests.CreatedAt`, `FavoriteCareRequests.Id`, `FavoriteCaregivers.CreatedAt`, `FavoriteCaregivers.Id`, `Messages.CreatedAt`, `Messages.Id`, `Notifications.CreatedAt`, `Notifications.Id`, `OtpCodes.CreatedAt`, `OtpCodes.Id`, `Permissions.CreatedAt`, `Permissions.IsDeleted`, `RefreshTokens.CreatedAt`, `RefreshTokens.Id`, `Reports.CreatedAt`, `Reports.Id`, `Reports.Severity`, `Reviews.CreatedAt`, `Reviews.Id`, `Reviews.IsVisible`, `RolePermissions.CreatedAt`, `RolePermissions.IsDeleted`, `Roles.CreatedAt`, `Roles.Id`, `Skills.CreatedAt`, `Skills.Id`, `Skills.IsActive`, `SubscriptionPlans.CanUseRecommendation`, `SubscriptionPlans.CreatedAt`, `SubscriptionPlans.Id`, `SubscriptionPlans.IsActive`, `SystemSettings.CreatedAt`, `SystemSettings.Id`, `Transactions.CreatedAt`, `Transactions.Id`, `UserAccountStatusHistories.CreatedAt`, `UserAccountStatusHistories.IsDeleted`, `UserRoles.CreatedAt`, `UserRoles.Id`, `UserSubscriptions.CreatedAt`, `UserSubscriptions.Id`, `Users.CreatedAt`, `Users.FailedLoginCount`, `Users.Id`, `Users.Status`, `VerificationDocuments.CreatedAt`, `VerificationDocuments.Id`, `VerificationRequests.CreatedAt`, `VerificationRequests.Id`, `VerificationRequests.RequestType`.

Chỉ ở file đính kèm:

- `Transactions.PaymentProvider`: `((0))`

## So với `Database\AzureSQL\01_CareNestDB.Schema.Azure.sql`

Bảng: nguồn 50, đối chiếu 39.

### tables

Giống: 32; chỉ ở file đính kèm: 11; chỉ ở baseline: 0.

Giống: `AuditLogs`, `BlogCategories`, `Blogs`, `CareApplications`, `CareRequests`, `CareRequirements`, `CareScheduleRequirements`, `CaregiverAvailabilities`, `CaregiverCertificates`, `CaregiverProfiles`, `CaregiverSkills`, `Consultations`, `ContactRequests`, `ContractTemplates`, `ConversationParticipants`, `Conversations`, `ElderProfiles`, `FAQs`, `FamilyProfiles`, `FavoriteCareRequests`, `FavoriteCaregivers`, `Notifications`, `OtpCodes`, `RefreshTokens`, `Reviews`, `Roles`, `Skills`, `SubscriptionPlans`, `SystemSettings`, `UserRoles`, `UserSubscriptions`, `VerificationDocuments`.

Chỉ ở file đính kèm:

- `CareTaskEvidences`: `{"Id": "[uniqueidentifier] NOT NULL", "CareTaskOccurrenceId": "[uniqueidentifier] NOT NULL", "MediaType": "[tinyint] NOT NULL", "StorageProvider": "[nvarchar](50) NOT NULL", "StorageKey": "[nvarchar](500) NOT NULL", "FileName": "[nvarchar](255) NOT NULL", "MimeType": "[nvarchar](100) NOT NULL", "FileSizeBytes": "[bigint] NOT NULL", "DurationSeconds": "[int] NULL", "UploadedAt": "[datetime2](7) NOT NULL", "UploadedByUserId": "[uniqueidentifier] NOT NULL", "IsDeleted": "[bit] NOT NULL"}`
- `CareTaskOccurrences`: `{"Id": "[uniqueidentifier] NOT NULL", "CareTaskTemplateId": "[uniqueidentifier] NOT NULL", "ScheduledStartAtUtc": "[datetime2](7) NOT NULL", "ScheduledEndAtUtc": "[datetime2](7) NULL", "Status": "[tinyint] NOT NULL", "ReminderSentAt": "[datetime2](7) NULL", "CompletedAt": "[datetime2](7) NULL", "CompletedByUserId": "[uniqueidentifier] NULL", "CompletionNote": "[nvarchar](1000) NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `CareTaskStatusHistories`: `{"Id": "[uniqueidentifier] NOT NULL", "CareTaskOccurrenceId": "[uniqueidentifier] NOT NULL", "PreviousStatus": "[tinyint] NULL", "NewStatus": "[tinyint] NOT NULL", "ActionType": "[nvarchar](50) NOT NULL", "Note": "[nvarchar](1000) NULL", "PerformedByUserId": "[uniqueidentifier] NULL", "CreatedAt": "[datetime2](7) NOT NULL"}`
- `CareTaskTemplates`: `{"Id": "[uniqueidentifier] NOT NULL", "ContractId": "[uniqueidentifier] NOT NULL", "ElderProfileId": "[uniqueidentifier] NOT NULL", "Title": "[nvarchar](200) NOT NULL", "Description": "[nvarchar](1000) NULL", "RepeatPattern": "[tinyint] NOT NULL", "StartDate": "[date] NOT NULL", "EndDate": "[date] NULL", "ScheduledStartTime": "[time](0) NOT NULL", "ScheduledEndTime": "[time](0) NULL", "DaysOfWeekMask": "[tinyint] NULL", "TimeZoneId": "[nvarchar](100) NOT NULL", "ReminderOffsetMinutes": "[int] NOT NULL", "IsActive": "[bit] NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `ContractScheduleSlots`: `{"Id": "[uniqueidentifier] NOT NULL", "ContractId": "[uniqueidentifier] NOT NULL", "DayOfWeek": "[int] NOT NULL", "TimeSlot": "[int] NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `CustomerSupportRequestNotes`: `{"Id": "[uniqueidentifier] NOT NULL", "CustomerSupportRequestId": "[uniqueidentifier] NOT NULL", "AuthorUserId": "[uniqueidentifier] NOT NULL", "Content": "[nvarchar](max) NOT NULL", "IsInternal": "[bit] NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `CustomerSupportRequests`: `{"Id": "[uniqueidentifier] NOT NULL", "RequesterUserId": "[uniqueidentifier] NOT NULL", "AssignedSupportUserId": "[uniqueidentifier] NULL", "RelatedEntityId": "[uniqueidentifier] NULL", "RelatedEntityType": "[nvarchar](50) NULL", "Category": "[nvarchar](50) NOT NULL", "Subject": "[nvarchar](200) NOT NULL", "Description": "[nvarchar](max) NOT NULL", "Status": "[int] NOT NULL", "Resolution": "[nvarchar](max) NULL", "ResolvedAt": "[datetime2](7) NULL", "ClosedAt": "[datetime2](7) NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `Permissions`: `{"Id": "[uniqueidentifier] NOT NULL", "Code": "[nvarchar](100) NOT NULL", "Name": "[nvarchar](150) NOT NULL", "Description": "[nvarchar](500) NULL", "Module": "[nvarchar](100) NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `RoleConsolidationUserRoleBackup`: `{"UserRoleId": "[uniqueidentifier] NOT NULL", "UserId": "[uniqueidentifier] NOT NULL", "OldRoleId": "[uniqueidentifier] NOT NULL", "OldRoleName": "[nvarchar](50) NOT NULL", "PreviousUserStatus": "[int] NOT NULL", "PreviousUserIsDeleted": "[bit] NOT NULL", "MigrationAction": "[nvarchar](50) NOT NULL", "MigratedAtUtc": "[datetime2](7) NOT NULL"}`
- `RolePermissions`: `{"Id": "[uniqueidentifier] NOT NULL", "RoleId": "[uniqueidentifier] NOT NULL", "PermissionId": "[uniqueidentifier] NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`
- `UserAccountStatusHistories`: `{"Id": "[uniqueidentifier] NOT NULL", "UserId": "[uniqueidentifier] NOT NULL", "PreviousStatus": "[int] NOT NULL", "NewStatus": "[int] NOT NULL", "Reason": "[nvarchar](1000) NOT NULL", "CreatedAt": "[datetime2](7) NOT NULL", "CreatedBy": "[uniqueidentifier] NOT NULL", "UpdatedAt": "[datetime2](7) NULL", "UpdatedBy": "[uniqueidentifier] NULL", "IsDeleted": "[bit] NOT NULL"}`

#### BookingRecords

| Cột | Baseline | File đính kèm |
|---|---|---|
| `AgreedRate` | `THIẾU` | `[decimal](18, 2) NULL` |
| `CaregiverDeclineReason` | `THIẾU` | `[nvarchar](500) NULL` |
| `CaregiverDeclinedAt` | `THIẾU` | `[datetime2](7) NULL` |

#### Contracts

| Cột | Baseline | File đính kèm |
|---|---|---|
| `CaregiverSignedAt` | `THIẾU` | `[datetime2](7) NULL` |
| `FamilySignedAt` | `THIẾU` | `[datetime2](7) NULL` |

#### Messages

| Cột | Baseline | File đính kèm |
|---|---|---|
| `RelatedEntityId` | `THIẾU` | `[uniqueidentifier] NULL` |
| `RelatedEntityType` | `THIẾU` | `[nvarchar](50) NULL` |

#### Reports

| Cột | Baseline | File đính kèm |
|---|---|---|
| `EscalatedAt` | `THIẾU` | `[datetime2](7) NULL` |
| `EscalatedBy` | `THIẾU` | `[uniqueidentifier] NULL` |
| `EscalationReason` | `THIẾU` | `[nvarchar](1000) NULL` |
| `ManagerDecidedAt` | `THIẾU` | `[datetime2](7) NULL` |
| `ManagerDecidedBy` | `THIẾU` | `[uniqueidentifier] NULL` |
| `ManagerDecision` | `THIẾU` | `[nvarchar](50) NULL` |
| `ManagerDecisionNote` | `THIẾU` | `[nvarchar](1000) NULL` |
| `ModeratorRecommendation` | `THIẾU` | `[nvarchar](1000) NULL` |
| `Severity` | `THIẾU` | `[int] NOT NULL` |

#### Transactions

| Cột | Baseline | File đính kèm |
|---|---|---|
| `RowVersion` | `THIẾU` | `[timestamp] NOT NULL` |

#### Users

| Cột | Baseline | File đính kèm |
|---|---|---|
| `FailedLoginCount` | `THIẾU` | `[int] NOT NULL` |
| `LockedUntilUtc` | `THIẾU` | `[datetime2](7) NULL` |

#### VerificationRequests

| Cột | Baseline | File đính kèm |
|---|---|---|
| `CaregiverCertificateId` | `THIẾU` | `[uniqueidentifier] NULL` |

### pk

Giống: 39; chỉ ở file đính kèm: 13; chỉ ở baseline: 0.

Giống: `AuditLogs.PK_AuditLogs`, `BlogCategories.PK_BlogCategories`, `Blogs.PK_Blogs`, `BookingRecords.PK_BookingRecords`, `CareApplications.PK_CareApplications`, `CareRequests.PK_CareRequests`, `CareRequirements.PK_CareRequirements`, `CareScheduleRequirements.PK_CareScheduleRequirements`, `CaregiverAvailabilities.PK_CaregiverAvailabilities`, `CaregiverCertificates.PK_CaregiverCertificates`, `CaregiverProfiles.PK_CaregiverProfiles`, `CaregiverSkills.PK_CaregiverSkills`, `Consultations.PK_Consultations`, `ContactRequests.PK_ContactRequests`, `ContractTemplates.PK_ContractTemplates`, `Contracts.PK_Contracts`, `ConversationParticipants.PK_ConversationParticipants`, `Conversations.PK_Conversations`, `ElderProfiles.PK_ElderProfiles`, `FAQs.PK_FAQs`, `FamilyProfiles.PK_FamilyProfiles`, `FavoriteCareRequests.PK_FavoriteCareRequests`, `FavoriteCaregivers.PK_FavoriteCaregivers`, `Messages.PK_Messages`, `Notifications.PK_Notifications`, `OtpCodes.PK_OtpCodes`, `RefreshTokens.PK_RefreshTokens`, `Reports.PK_Reports`, `Reviews.PK_Reviews`, `Roles.PK_Roles`, `Skills.PK_Skills`, `SubscriptionPlans.PK_SubscriptionPlans`, `SystemSettings.PK_SystemSettings`, `Transactions.PK_Transactions`, `UserRoles.PK_UserRoles`, `UserSubscriptions.PK_UserSubscriptions`, `Users.PK_Users`, `VerificationDocuments.PK_VerificationDocuments`, `VerificationRequests.PK_VerificationRequests`.

Chỉ ở file đính kèm:

- `CareTaskEvidences.PK_CareTaskEvidences`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CareTaskOccurrences.PK_CareTaskOccurrences`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CareTaskStatusHistories.PK_CareTaskStatusHistories`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CareTaskTemplates.PK_CareTaskTemplates`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `ContractScheduleSlots.PK_ContractScheduleSlots`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CustomerSupportRequestNotes.PK_CustomerSupportRequestNotes`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `CustomerSupportRequests.PK_CustomerSupportRequests`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `Permissions.PK_Permissions`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `Permissions.UQ_Permissions_Code`: `UNIQUE NONCLUSTERED ( [Code] ASC`
- `RoleConsolidationUserRoleBackup.PK_RoleConsolidationUserRoleBackup`: `PRIMARY KEY CLUSTERED ( [UserRoleId] ASC`
- `RolePermissions.PK_RolePermissions`: `PRIMARY KEY CLUSTERED ( [Id] ASC`
- `RolePermissions.UQ_RolePermissions_RoleId_PermissionId`: `UNIQUE NONCLUSTERED ( [RoleId] ASC, [PermissionId] ASC`
- `UserAccountStatusHistories.PK_UserAccountStatusHistories`: `PRIMARY KEY CLUSTERED ( [Id] ASC`

### fk

Giống: 55; chỉ ở file đính kèm: 26; chỉ ở baseline: 0.

Giống: `AuditLogs.FK_AuditLogs_Users`, `Blogs.FK_Blogs_BlogCategories`, `Blogs.FK_Blogs_Users`, `BookingRecords.FK_BookingRecords_CareApplications`, `BookingRecords.FK_BookingRecords_CaregiverProfiles`, `BookingRecords.FK_BookingRecords_ContractTemplates`, `BookingRecords.FK_BookingRecords_FamilyProfiles`, `CareApplications.FK_CareApplications_CareRequests`, `CareApplications.FK_CareApplications_CaregiverProfiles`, `CareRequests.FK_CareRequests_ElderProfiles`, `CareRequests.FK_CareRequests_FamilyProfiles`, `CareRequests.FK_CareRequests_ModeratedBy`, `CareRequirements.FK_CareRequirements_CareRequests`, `CareRequirements.FK_CareRequirements_Skills`, `CareScheduleRequirements.FK_CareScheduleRequirements_CareRequests`, `CaregiverAvailabilities.FK_CaregiverAvailabilities_CaregiverProfiles`, `CaregiverCertificates.FK_CaregiverCertificates_CaregiverProfiles`, `CaregiverProfiles.FK_CaregiverProfiles_Users`, `CaregiverProfiles.FK_CaregiverProfiles_VerifiedBy`, `CaregiverSkills.FK_CaregiverSkills_CaregiverProfiles`, `CaregiverSkills.FK_CaregiverSkills_Skills`, `Consultations.FK_Consultations_CareApplications`, `Consultations.FK_Consultations_CaregiverProfiles`, `Consultations.FK_Consultations_FamilyProfiles`, `ContactRequests.FK_ContactRequests_CaregiverProfiles`, `ContactRequests.FK_ContactRequests_FamilyProfiles`, `Contracts.FK_Contracts_BookingRecords`, `Contracts.FK_Contracts_ContractTemplates`, `ConversationParticipants.FK_ConversationParticipants_Conversations`, `ConversationParticipants.FK_ConversationParticipants_Users`, `ElderProfiles.FK_ElderProfiles_FamilyProfiles`, `FamilyProfiles.FK_FamilyProfiles_Users`, `FavoriteCareRequests.FK_FavoriteCareRequests_CareRequests`, `FavoriteCareRequests.FK_FavoriteCareRequests_CaregiverProfiles`, `FavoriteCaregivers.FK_FavoriteCaregivers_CaregiverProfiles`, `FavoriteCaregivers.FK_FavoriteCaregivers_FamilyProfiles`, `Messages.FK_Messages_Conversations`, `Messages.FK_Messages_Users`, `Notifications.FK_Notifications_Users`, `OtpCodes.FK_OtpCodes_Users`, `RefreshTokens.FK_RefreshTokens_Users`, `Reports.FK_Reports_HandledBy`, `Reports.FK_Reports_Reporter`, `Reviews.FK_Reviews_BookingRecords`, `Reviews.FK_Reviews_Reviewee`, `Reviews.FK_Reviews_Reviewer`, `Transactions.FK_Transactions_Users`, `UserRoles.FK_UserRoles_Roles`, `UserRoles.FK_UserRoles_Users`, `UserSubscriptions.FK_UserSubscriptions_SubscriptionPlans`, `UserSubscriptions.FK_UserSubscriptions_Transactions`, `UserSubscriptions.FK_UserSubscriptions_Users`, `VerificationDocuments.FK_VerificationDocuments_VerificationRequests`, `VerificationRequests.FK_VerificationRequests_CaregiverProfiles`, `VerificationRequests.FK_VerificationRequests_Users`.

Chỉ ở file đính kèm:

- `CareTaskEvidences.FK_CareTaskEvidences_CareTaskOccurrences`: `FOREIGN KEY([CareTaskOccurrenceId]) REFERENCES [dbo].[CareTaskOccurrences] ([Id])`
- `CareTaskEvidences.FK_CareTaskEvidences_UploadedBy`: `FOREIGN KEY([UploadedByUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskOccurrences.FK_CareTaskOccurrences_CareTaskTemplates`: `FOREIGN KEY([CareTaskTemplateId]) REFERENCES [dbo].[CareTaskTemplates] ([Id])`
- `CareTaskOccurrences.FK_CareTaskOccurrences_CompletedBy`: `FOREIGN KEY([CompletedByUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskOccurrences.FK_CareTaskOccurrences_CreatedBy`: `FOREIGN KEY([CreatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskOccurrences.FK_CareTaskOccurrences_UpdatedBy`: `FOREIGN KEY([UpdatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskStatusHistories.FK_CareTaskStatusHistories_CareTaskOccurrences`: `FOREIGN KEY([CareTaskOccurrenceId]) REFERENCES [dbo].[CareTaskOccurrences] ([Id])`
- `CareTaskStatusHistories.FK_CareTaskStatusHistories_PerformedBy`: `FOREIGN KEY([PerformedByUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskTemplates.FK_CareTaskTemplates_Contracts`: `FOREIGN KEY([ContractId]) REFERENCES [dbo].[Contracts] ([Id])`
- `CareTaskTemplates.FK_CareTaskTemplates_CreatedBy`: `FOREIGN KEY([CreatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `CareTaskTemplates.FK_CareTaskTemplates_ElderProfiles`: `FOREIGN KEY([ElderProfileId]) REFERENCES [dbo].[ElderProfiles] ([Id])`
- `CareTaskTemplates.FK_CareTaskTemplates_UpdatedBy`: `FOREIGN KEY([UpdatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `ContractScheduleSlots.FK_ContractScheduleSlots_Contracts`: `FOREIGN KEY([ContractId]) REFERENCES [dbo].[Contracts] ([Id])`
- `ContractScheduleSlots.FK_ContractScheduleSlots_CreatedBy`: `FOREIGN KEY([CreatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `ContractScheduleSlots.FK_ContractScheduleSlots_UpdatedBy`: `FOREIGN KEY([UpdatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `CustomerSupportRequestNotes.FK_CustomerSupportRequestNotes_Author`: `FOREIGN KEY([AuthorUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CustomerSupportRequestNotes.FK_CustomerSupportRequestNotes_Request`: `FOREIGN KEY([CustomerSupportRequestId]) REFERENCES [dbo].[CustomerSupportRequests] ([Id])`
- `CustomerSupportRequests.FK_CustomerSupportRequests_AssignedSupport`: `FOREIGN KEY([AssignedSupportUserId]) REFERENCES [dbo].[Users] ([Id])`
- `CustomerSupportRequests.FK_CustomerSupportRequests_Requester`: `FOREIGN KEY([RequesterUserId]) REFERENCES [dbo].[Users] ([Id])`
- `Reports.FK_Reports_EscalatedBy`: `FOREIGN KEY([EscalatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `Reports.FK_Reports_ManagerDecidedBy`: `FOREIGN KEY([ManagerDecidedBy]) REFERENCES [dbo].[Users] ([Id])`
- `RolePermissions.FK_RolePermissions_Permissions`: `FOREIGN KEY([PermissionId]) REFERENCES [dbo].[Permissions] ([Id])`
- `RolePermissions.FK_RolePermissions_Roles`: `FOREIGN KEY([RoleId]) REFERENCES [dbo].[Roles] ([Id])`
- `UserAccountStatusHistories.FK_UserAccountStatusHistories_ChangedBy`: `FOREIGN KEY([CreatedBy]) REFERENCES [dbo].[Users] ([Id])`
- `UserAccountStatusHistories.FK_UserAccountStatusHistories_User`: `FOREIGN KEY([UserId]) REFERENCES [dbo].[Users] ([Id])`
- `VerificationRequests.FK_VerificationRequests_CaregiverCertificates`: `FOREIGN KEY([CaregiverCertificateId]) REFERENCES [dbo].[CaregiverCertificates] ([Id])`

### index

Giống: 92; chỉ ở file đính kèm: 24; chỉ ở baseline: 1.

Giống: `AuditLogs.IX_AuditLogs_Action_CreatedAt`, `AuditLogs.IX_AuditLogs_UserId_CreatedAt`, `BlogCategories.UQ_BlogCategories_Slug`, `Blogs.IX_Blogs_AuthorUserId`, `Blogs.IX_Blogs_CategoryId`, `Blogs.IX_Blogs_Status_PublishedAt`, `Blogs.UQ_Blogs_Slug`, `BookingRecords.IX_BookingRecords_CareApplicationId`, `BookingRecords.IX_BookingRecords_CaregiverProfileId`, `BookingRecords.IX_BookingRecords_ContractTemplateId`, `BookingRecords.IX_BookingRecords_FamilyProfileId`, `BookingRecords.IX_BookingRecords_Status`, `CareApplications.IX_CareApplications_CareRequestId`, `CareApplications.IX_CareApplications_CaregiverProfileId`, `CareApplications.IX_CareApplications_Status`, `CareApplications.UQ_CareApplications_CareRequestId_CaregiverProfileId`, `CareRequests.IX_CareRequests_Coordinates`, `CareRequests.IX_CareRequests_ElderProfileId`, `CareRequests.IX_CareRequests_FamilyProfileId`, `CareRequests.IX_CareRequests_Location`, `CareRequests.IX_CareRequests_ModeratedBy`, `CareRequests.IX_CareRequests_Rate`, `CareRequests.IX_CareRequests_Search`, `CareRequests.IX_CareRequests_Status`, `CareRequests.IX_CareRequests_StatusFilter`, `CareRequirements.IX_CareRequirements_CareRequest`, `CareRequirements.IX_CareRequirements_SkillId`, `CareRequirements.UQ_CareRequirements_CareRequestId_SkillId`, `CareScheduleRequirements.IX_CareScheduleRequirements_Lookup`, `CareScheduleRequirements.UQ_CareScheduleRequirements`, `CaregiverAvailabilities.IX_CaregiverAvailabilities_Lookup`, `CaregiverAvailabilities.UQ_CaregiverAvailabilities_CaregiverProfileId_DayOfWeek_TimeSlot`, `CaregiverCertificates.IX_CaregiverCertificates_CaregiverProfileId`, `CaregiverProfiles.IX_CaregiverProfiles_AverageRating`, `CaregiverProfiles.IX_CaregiverProfiles_ExpectedRate`, `CaregiverProfiles.IX_CaregiverProfiles_Rate`, `CaregiverProfiles.IX_CaregiverProfiles_UserId`, `CaregiverProfiles.IX_CaregiverProfiles_VerificationFilter`, `CaregiverProfiles.IX_CaregiverProfiles_VerificationStatus`, `CaregiverProfiles.IX_CaregiverProfiles_VerifiedBy`, `CaregiverProfiles.UQ_CaregiverProfiles_UserId`, `CaregiverSkills.IX_CaregiverSkills_Profile`, `CaregiverSkills.IX_CaregiverSkills_SkillId`, `CaregiverSkills.UQ_CaregiverSkills_CaregiverProfileId_SkillId`, `Consultations.IX_Consultations_CareApplicationId`, `Consultations.IX_Consultations_CaregiverProfileId`, `Consultations.IX_Consultations_FamilyProfileId`, `ContactRequests.IX_ContactRequests_CaregiverProfileId`, `ContactRequests.UQ_ContactRequests_FamilyProfileId_CaregiverProfileId`, `Contracts.IX_Contracts_BookingRecordId`, `Contracts.IX_Contracts_ContractTemplateId`, `ConversationParticipants.IX_ConversationParticipants_UserId`, `ConversationParticipants.UQ_ConversationParticipants_ConversationId_UserId`, `Conversations.IX_Conversations_LastMessageAt`, `ElderProfiles.IX_ElderProfiles_FamilyProfileId`, `FAQs.IX_FAQs_Category_IsActive`, `FamilyProfiles.UQ_FamilyProfiles_UserId`, `FavoriteCareRequests.IX_FavoriteCareRequests_CareRequestId`, `FavoriteCareRequests.UQ_FavoriteCareRequests_CaregiverProfileId_CareRequestId`, `FavoriteCaregivers.IX_FavoriteCaregivers_CaregiverProfileId`, `FavoriteCaregivers.UQ_FavoriteCaregivers_FamilyProfileId_CaregiverProfileId`, `Messages.IX_Messages_ConversationId_CreatedAt`, `Messages.IX_Messages_SenderUserId`, `Notifications.IX_Notifications_UserId_IsRead`, `OtpCodes.IX_OtpCodes_UserId`, `RefreshTokens.IX_RefreshTokens_UserId`, `RefreshTokens.UQ_RefreshTokens_Token`, `Reports.IX_Reports_Entity`, `Reports.IX_Reports_HandledBy`, `Reports.IX_Reports_ReporterUserId`, `Reports.IX_Reports_Status_CreatedAt`, `Reviews.IX_Reviews_BookingRecordId`, `Reviews.IX_Reviews_RevieweeUserId`, `Reviews.UQ_Reviews_ReviewerUserId_BookingRecordId`, `Roles.UQ_Roles_Name`, `Skills.UQ_Skills_Name`, `SystemSettings.UQ_SystemSettings_Key`, `Transactions.IX_Transactions_Status`, `Transactions.IX_Transactions_UserId_CreatedAt`, `UserRoles.IX_UserRoles_RoleId`, `UserRoles.UQ_UserRoles_UserId_RoleId`, `UserSubscriptions.IX_UserSubscriptions_EndDate`, `UserSubscriptions.IX_UserSubscriptions_SubscriptionPlanId`, `UserSubscriptions.IX_UserSubscriptions_UserId_Status`, `Users.IX_Users_Coordinates`, `Users.IX_Users_Location`, `Users.IX_Users_Status`, `Users.UQ_Users_Email`, `Users.UQ_Users_PhoneNumber`, `VerificationDocuments.IX_VerificationDocuments_VerificationRequestId`, `VerificationRequests.IX_VerificationRequests_CaregiverProfileId_Status`, `VerificationRequests.IX_VerificationRequests_ReviewedBy`.

Chỉ ở file đính kèm:

- `AuditLogs.IX_AuditLogs_EntityType_EntityId_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_AuditLogs_EntityType_EntityId_CreatedAt] ON [dbo].[AuditLogs]( [EntityType] ASC, [EntityId] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `CareTaskEvidences.IX_CareTaskEvidences_OccurrenceId`: `CREATE NONCLUSTERED INDEX [IX_CareTaskEvidences_OccurrenceId] ON [dbo].[CareTaskEvidences]( [CareTaskOccurrenceId] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskEvidences.UQ_CareTaskEvidences_StorageKey`: `CREATE UNIQUE NONCLUSTERED INDEX [UQ_CareTaskEvidences_StorageKey] ON [dbo].[CareTaskEvidences]( [StorageProvider] ASC, [StorageKey] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskOccurrences.IX_CareTaskOccurrences_Status_ScheduledStart`: `CREATE NONCLUSTERED INDEX [IX_CareTaskOccurrences_Status_ScheduledStart] ON [dbo].[CareTaskOccurrences]( [Status] ASC, [ScheduledStartAtUtc] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskOccurrences.UQ_CareTaskOccurrences_Template_ScheduledStart`: `CREATE UNIQUE NONCLUSTERED INDEX [UQ_CareTaskOccurrences_Template_ScheduledStart] ON [dbo].[CareTaskOccurrences]( [CareTaskTemplateId] ASC, [ScheduledStartAtUtc] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskStatusHistories.IX_CareTaskStatusHistories_Occurrence_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_CareTaskStatusHistories_Occurrence_CreatedAt] ON [dbo].[CareTaskStatusHistories]( [CareTaskOccurrenceId] ASC, [CreatedAt] DESC )`
- `CareTaskTemplates.IX_CareTaskTemplates_ContractId_IsActive`: `CREATE NONCLUSTERED INDEX [IX_CareTaskTemplates_ContractId_IsActive] ON [dbo].[CareTaskTemplates]( [ContractId] ASC, [IsActive] ASC ) WHERE ([IsDeleted]=(0))`
- `CareTaskTemplates.IX_CareTaskTemplates_ElderProfileId`: `CREATE NONCLUSTERED INDEX [IX_CareTaskTemplates_ElderProfileId] ON [dbo].[CareTaskTemplates]( [ElderProfileId] ASC ) WHERE ([IsDeleted]=(0))`
- `ContractScheduleSlots.IX_ContractScheduleSlots_ContractId`: `CREATE NONCLUSTERED INDEX [IX_ContractScheduleSlots_ContractId] ON [dbo].[ContractScheduleSlots]( [ContractId] ASC ) WHERE ([IsDeleted]=(0))`
- `ContractScheduleSlots.UQ_ContractScheduleSlots`: `CREATE UNIQUE NONCLUSTERED INDEX [UQ_ContractScheduleSlots] ON [dbo].[ContractScheduleSlots]( [ContractId] ASC, [DayOfWeek] ASC, [TimeSlot] ASC ) WHERE ([IsDeleted]=(0))`
- `CustomerSupportRequestNotes.IX_CustomerSupportRequestNotes_RequestId_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequestNotes_RequestId_CreatedAt] ON [dbo].[CustomerSupportRequestNotes]( [CustomerSupportRequestId] ASC, [CreatedAt] ASC ) WHERE ([IsDeleted]=(0))`
- `CustomerSupportRequests.IX_CustomerSupportRequests_AssignedSupportUserId`: `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequests_AssignedSupportUserId] ON [dbo].[CustomerSupportRequests]( [AssignedSupportUserId] ASC, [Status] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `CustomerSupportRequests.IX_CustomerSupportRequests_RequesterUserId`: `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequests_RequesterUserId] ON [dbo].[CustomerSupportRequests]( [RequesterUserId] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `CustomerSupportRequests.IX_CustomerSupportRequests_Status_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequests_Status_CreatedAt] ON [dbo].[CustomerSupportRequests]( [Status] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `Messages.IX_Messages_RelatedEntity`: `CREATE NONCLUSTERED INDEX [IX_Messages_RelatedEntity] ON [dbo].[Messages]( [RelatedEntityType] ASC, [RelatedEntityId] ASC ) WHERE ([IsDeleted]=(0) AND [RelatedEntityId] IS NOT NULL)`
- `Reports.IX_Reports_EscalatedBy`: `CREATE NONCLUSTERED INDEX [IX_Reports_EscalatedBy] ON [dbo].[Reports]( [EscalatedBy] ASC )`
- `Reports.IX_Reports_ManagerDecidedBy`: `CREATE NONCLUSTERED INDEX [IX_Reports_ManagerDecidedBy] ON [dbo].[Reports]( [ManagerDecidedBy] ASC )`
- `Reports.IX_Reports_Status_Severity_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_Reports_Status_Severity_CreatedAt] ON [dbo].[Reports]( [Status] ASC, [Severity] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `Transactions.IX_Transactions_FinanceReport`: `CREATE NONCLUSTERED INDEX [IX_Transactions_FinanceReport] ON [dbo].[Transactions]( [PaymentProvider] ASC, [Status] ASC, [CompletedAt] ASC ) WHERE ([IsDeleted]=(0))`
- `Transactions.UX_Transactions_PaymentGatewayTransactionId`: `CREATE UNIQUE NONCLUSTERED INDEX [UX_Transactions_PaymentGatewayTransactionId] ON [dbo].[Transactions]( [PaymentGatewayTransactionId] ASC ) WHERE ([PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted]=(0))`
- `UserAccountStatusHistories.IX_UserAccountStatusHistories_UserId_CreatedAt`: `CREATE NONCLUSTERED INDEX [IX_UserAccountStatusHistories_UserId_CreatedAt] ON [dbo].[UserAccountStatusHistories]( [UserId] ASC, [CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`
- `UserSubscriptions.UX_UserSubscriptions_PaymentTransactionId`: `CREATE UNIQUE NONCLUSTERED INDEX [UX_UserSubscriptions_PaymentTransactionId] ON [dbo].[UserSubscriptions]( [PaymentTransactionId] ASC ) WHERE ([PaymentTransactionId] IS NOT NULL AND [IsDeleted]=(0))`
- `Users.IX_Users_LockedUntilUtc`: `CREATE NONCLUSTERED INDEX [IX_Users_LockedUntilUtc] ON [dbo].[Users]( [LockedUntilUtc] ASC ) WHERE ([IsDeleted]=(0) AND [LockedUntilUtc] IS NOT NULL)`
- `VerificationRequests.IX_VerificationRequests_CaregiverCertificateId_Status`: `CREATE NONCLUSTERED INDEX [IX_VerificationRequests_CaregiverCertificateId_Status] ON [dbo].[VerificationRequests]( [CaregiverCertificateId] ASC, [Status] ASC ) WHERE ([IsDeleted]=(0))`

Chỉ ở baseline:

- `UserSubscriptions.IX_UserSubscriptions_PaymentTransactionId`: `CREATE NONCLUSTERED INDEX [IX_UserSubscriptions_PaymentTransactionId] ON [dbo].[UserSubscriptions]( [PaymentTransactionId] ASC )`

### check

Giống: 0; chỉ ở file đính kèm: 18; chỉ ở baseline: 0.

Giống: không có.

Chỉ ở file đính kèm:

- `BookingRecords.CK_BookingRecords_Status`: `CHECK (([Status]=(2) OR [Status]=(1) OR [Status]=(0)))`
- `CareTaskEvidences.CK_CareTaskEvidences_Duration`: `CHECK (([DurationSeconds] IS NULL OR [DurationSeconds]>=(0)))`
- `CareTaskEvidences.CK_CareTaskEvidences_FileSize`: `CHECK (([FileSizeBytes]>(0)))`
- `CareTaskEvidences.CK_CareTaskEvidences_MediaType`: `CHECK (([MediaType]=(2) OR [MediaType]=(1)))`
- `CareTaskOccurrences.CK_CareTaskOccurrences_Status`: `CHECK (([Status]=(4) OR [Status]=(3) OR [Status]=(2) OR [Status]=(1) OR [Status]=(0)))`
- `CareTaskOccurrences.CK_CareTaskOccurrences_TimeRange`: `CHECK (([ScheduledEndAtUtc] IS NULL OR [ScheduledEndAtUtc]>[ScheduledStartAtUtc]))`
- `CareTaskStatusHistories.CK_CareTaskStatusHistories_NewStatus`: `CHECK (([NewStatus]=(4) OR [NewStatus]=(3) OR [NewStatus]=(2) OR [NewStatus]=(1) OR [NewStatus]=(0)))`
- `CareTaskStatusHistories.CK_CareTaskStatusHistories_PreviousStatus`: `CHECK (([PreviousStatus] IS NULL OR ([PreviousStatus]=(4) OR [PreviousStatus]=(3) OR [PreviousStatus]=(2) OR [PreviousStatus]=(1) OR [PreviousStatus]=(0))))`
- `CareTaskTemplates.CK_CareTaskTemplates_DateRange`: `CHECK (([EndDate] IS NULL OR [EndDate]>=[StartDate]))`
- `CareTaskTemplates.CK_CareTaskTemplates_DaysOfWeekMask`: `CHECK (([DaysOfWeekMask] IS NULL OR [DaysOfWeekMask]>=(1) AND [DaysOfWeekMask]<=(127)))`
- `CareTaskTemplates.CK_CareTaskTemplates_ReminderOffset`: `CHECK (([ReminderOffsetMinutes]>=(0) AND [ReminderOffsetMinutes]<=(1440)))`
- `CareTaskTemplates.CK_CareTaskTemplates_RepeatPattern`: `CHECK (([RepeatPattern]=(2) OR [RepeatPattern]=(1) OR [RepeatPattern]=(0)))`
- `CareTaskTemplates.CK_CareTaskTemplates_TimeRange`: `CHECK (([ScheduledEndTime] IS NULL OR [ScheduledEndTime]>[ScheduledStartTime]))`
- `ContractScheduleSlots.CK_ContractScheduleSlots_DayOfWeek`: `CHECK (([DayOfWeek]>=(0) AND [DayOfWeek]<=(6)))`
- `ContractScheduleSlots.CK_ContractScheduleSlots_TimeSlot`: `CHECK (([TimeSlot]>=(0) AND [TimeSlot]<=(3)))`
- `Contracts.CK_Contracts_Status`: `CHECK (([Status]=(2) OR [Status]=(1) OR [Status]=(0)))`
- `CustomerSupportRequests.CK_CustomerSupportRequests_Status`: `CHECK (([Status]=(3) OR [Status]=(2) OR [Status]=(1) OR [Status]=(0)))`
- `Reports.CK_Reports_Severity`: `CHECK (([Severity]=(2) OR [Severity]=(1) OR [Severity]=(0)))`

### default

Giống: 91; chỉ ở file đính kèm: 25; chỉ ở baseline: 0.

Giống: `AuditLogs.CreatedAt`, `AuditLogs.Id`, `BlogCategories.CreatedAt`, `BlogCategories.Id`, `Blogs.CreatedAt`, `Blogs.Id`, `BookingRecords.CreatedAt`, `BookingRecords.Id`, `CareApplications.CreatedAt`, `CareApplications.Id`, `CareRequests.CreatedAt`, `CareRequests.Id`, `CareRequirements.CreatedAt`, `CareRequirements.Id`, `CareRequirements.IsRequired`, `CareScheduleRequirements.CreatedAt`, `CareScheduleRequirements.Id`, `CareScheduleRequirements.IsRequired`, `CaregiverAvailabilities.CreatedAt`, `CaregiverAvailabilities.Id`, `CaregiverAvailabilities.IsAvailable`, `CaregiverCertificates.CreatedAt`, `CaregiverCertificates.Id`, `CaregiverProfiles.CreatedAt`, `CaregiverProfiles.Id`, `CaregiverSkills.CreatedAt`, `CaregiverSkills.Id`, `Consultations.CreatedAt`, `Consultations.Id`, `ContactRequests.CreatedAt`, `ContactRequests.Id`, `ContractTemplates.CreatedAt`, `ContractTemplates.Id`, `ContractTemplates.IsActive`, `Contracts.CreatedAt`, `Contracts.Id`, `ConversationParticipants.CreatedAt`, `ConversationParticipants.Id`, `ConversationParticipants.JoinedAt`, `Conversations.CreatedAt`, `Conversations.Id`, `ElderProfiles.CreatedAt`, `ElderProfiles.Id`, `FAQs.CreatedAt`, `FAQs.Id`, `FAQs.IsActive`, `FamilyProfiles.CreatedAt`, `FamilyProfiles.Id`, `FavoriteCareRequests.CreatedAt`, `FavoriteCareRequests.Id`, `FavoriteCaregivers.CreatedAt`, `FavoriteCaregivers.Id`, `Messages.CreatedAt`, `Messages.Id`, `Notifications.CreatedAt`, `Notifications.Id`, `OtpCodes.CreatedAt`, `OtpCodes.Id`, `RefreshTokens.CreatedAt`, `RefreshTokens.Id`, `Reports.CreatedAt`, `Reports.Id`, `Reviews.CreatedAt`, `Reviews.Id`, `Reviews.IsVisible`, `Roles.CreatedAt`, `Roles.Id`, `Skills.CreatedAt`, `Skills.Id`, `Skills.IsActive`, `SubscriptionPlans.CanUseRecommendation`, `SubscriptionPlans.CreatedAt`, `SubscriptionPlans.Id`, `SubscriptionPlans.IsActive`, `SystemSettings.CreatedAt`, `SystemSettings.Id`, `Transactions.CreatedAt`, `Transactions.Id`, `Transactions.PaymentProvider`, `UserRoles.CreatedAt`, `UserRoles.Id`, `UserSubscriptions.CreatedAt`, `UserSubscriptions.Id`, `Users.CreatedAt`, `Users.Id`, `Users.Status`, `VerificationDocuments.CreatedAt`, `VerificationDocuments.Id`, `VerificationRequests.CreatedAt`, `VerificationRequests.Id`, `VerificationRequests.RequestType`.

Chỉ ở file đính kèm:

- `CareTaskEvidences.IsDeleted`: `((0))`
- `CareTaskEvidences.StorageProvider`: `(N'AzureBlob')`
- `CareTaskOccurrences.IsDeleted`: `((0))`
- `CareTaskOccurrences.Status`: `((0))`
- `CareTaskTemplates.IsActive`: `((1))`
- `CareTaskTemplates.IsDeleted`: `((0))`
- `CareTaskTemplates.ReminderOffsetMinutes`: `((0))`
- `CareTaskTemplates.TimeZoneId`: `(N'SE Asia Standard Time')`
- `ContractScheduleSlots.CreatedAt`: `(getutcdate())`
- `ContractScheduleSlots.Id`: `(newid())`
- `ContractScheduleSlots.IsDeleted`: `((0))`
- `CustomerSupportRequestNotes.CreatedAt`: `(sysutcdatetime())`
- `CustomerSupportRequestNotes.IsDeleted`: `((0))`
- `CustomerSupportRequestNotes.IsInternal`: `((1))`
- `CustomerSupportRequests.CreatedAt`: `(sysutcdatetime())`
- `CustomerSupportRequests.IsDeleted`: `((0))`
- `CustomerSupportRequests.Status`: `((0))`
- `Permissions.CreatedAt`: `(sysutcdatetime())`
- `Permissions.IsDeleted`: `((0))`
- `Reports.Severity`: `((0))`
- `RolePermissions.CreatedAt`: `(sysutcdatetime())`
- `RolePermissions.IsDeleted`: `((0))`
- `UserAccountStatusHistories.CreatedAt`: `(sysutcdatetime())`
- `UserAccountStatusHistories.IsDeleted`: `((0))`
- `Users.FailedLoginCount`: `((0))`
