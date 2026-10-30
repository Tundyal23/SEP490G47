# Đối chiếu model EF Core hiện tại với file đính kèm

Model được tạo trực tiếp từ Models/*.cs và CareNestDbContext.cs bằng EF Core 8.0.23, không mở kết nối SQL. Khác biệt default/index không tự động đồng nghĩa lỗi; EF có convention tạo index và default phía client.

## CareTaskEvidences

| Cột | EF | File SQL |
|---|---|---|
| `FileName` | `nvarchar(510) NOT NULL` | `[nvarchar](255) NOT NULL` |
| `MimeType` | `nvarchar(200) NOT NULL` | `[nvarchar](100) NOT NULL` |
| `StorageKey` | `nvarchar(1000) NOT NULL` | `[nvarchar](500) NOT NULL` |
| `StorageProvider` | `nvarchar(100) NOT NULL` | `[nvarchar](50) NOT NULL` |

CareTaskEvidences — Indexes chỉ ở model: `IX_CareTaskEvidences_UploadedByUserId`.

## CareTaskOccurrences

| Cột | EF | File SQL |
|---|---|---|
| `CompletionNote` | `nvarchar(2000) NULL` | `[nvarchar](1000) NULL` |

CareTaskOccurrences — Indexes chỉ ở model: `IX_CareTaskOccurrences_CompletedByUserId`, `IX_CareTaskOccurrences_CreatedBy`, `IX_CareTaskOccurrences_UpdatedBy`.

## CareTaskStatusHistories

| Cột | EF | File SQL |
|---|---|---|
| `ActionType` | `nvarchar(100) NOT NULL` | `[nvarchar](50) NOT NULL` |
| `Note` | `nvarchar(2000) NULL` | `[nvarchar](1000) NULL` |

CareTaskStatusHistories — Indexes chỉ ở model: `IX_CareTaskStatusHistories_PerformedByUserId`.

## CareTaskTemplates

| Cột | EF | File SQL |
|---|---|---|
| `Description` | `nvarchar(2000) NULL` | `[nvarchar](1000) NULL` |
| `ScheduledEndTime` | `time NULL` | `[time](0) NULL` |
| `ScheduledStartTime` | `time NOT NULL` | `[time](0) NOT NULL` |
| `TimeZoneId` | `nvarchar(200) NOT NULL` | `[nvarchar](100) NOT NULL` |
| `Title` | `nvarchar(400) NOT NULL` | `[nvarchar](200) NOT NULL` |

CareTaskTemplates — Indexes chỉ ở model: `IX_CareTaskTemplates_ContractId`, `IX_CareTaskTemplates_CreatedBy`, `IX_CareTaskTemplates_UpdatedBy`.

## Contracts

| Cột | EF | File SQL |
|---|---|---|
| `ContractContent` | `nvarchar(4000) NOT NULL` | `[nvarchar](max) NOT NULL` |

ContractScheduleSlots — Indexes chỉ ở model: `IX_ContractScheduleSlots_CreatedBy`, `IX_ContractScheduleSlots_UpdatedBy`.

CustomerSupportRequestNotes — Indexes chỉ ở model: `IX_CustomerSupportRequestNotes_AuthorUserId`.

## CustomerSupportRequests

| Cột | EF | File SQL |
|---|---|---|
| `Category` | `nvarchar(100) NOT NULL` | `[nvarchar](50) NOT NULL` |
| `RelatedEntityType` | `nvarchar(100) NULL` | `[nvarchar](50) NULL` |
| `Subject` | `nvarchar(400) NOT NULL` | `[nvarchar](200) NOT NULL` |

## Messages

| Cột | EF | File SQL |
|---|---|---|
| `RelatedEntityId` | không map | `[uniqueidentifier] NULL` |
| `RelatedEntityType` | không map | `[nvarchar](50) NULL` |

Bảng chỉ ở file SQL: Permissions, RoleConsolidationUserRoleBackup, RolePermissions, UserAccountStatusHistories.

## Khác biệt định nghĩa key, index và quan hệ

Các khác biệt dưới đây là đối chiếu metadata; tên convention, default phía client, và index bao phủ cần đánh giá riêng.

- Default `CaregiverAvailabilities.IsAvailable`: SQL `(CONVERT([bit],(1)))`; EF `True`.
- Default `CareRequirements.IsRequired`: SQL `(CONVERT([bit],(1)))`; EF `True`.
- Default `CareScheduleRequirements.IsRequired`: SQL `(CONVERT([bit],(1)))`; EF `True`.
- Default `CareTaskEvidences.Id`: SQL `không có`; EF `(newid())`.
- Default `CareTaskEvidences.IsDeleted`: SQL `((0))`; EF `không cấu hình`.
- Default `CareTaskEvidences.StorageProvider`: SQL `(N'AzureBlob')`; EF `AzureBlob`.
- Default `CareTaskEvidences.UploadedAt`: SQL `không có`; EF `(getutcdate())`.
- Default `CareTaskOccurrences.Id`: SQL `không có`; EF `(newid())`.
- Default `CareTaskOccurrences.CreatedAt`: SQL `không có`; EF `(getutcdate())`.
- Default `CareTaskOccurrences.IsDeleted`: SQL `((0))`; EF `không cấu hình`.
- Default `CareTaskOccurrences.Status`: SQL `((0))`; EF `không cấu hình`.
- Index `CareTaskStatusHistories.IX_CareTaskStatusHistories_Occurrence_CreatedAt`: SQL `CREATE NONCLUSTERED INDEX [IX_CareTaskStatusHistories_Occurrence_CreatedAt] ON [dbo].[CareTaskStatusHistories]( 	[CareTaskOccurrenceId] ASC, 	[CreatedAt] DESC )`; EF `{"Name": "IX_CareTaskStatusHistories_Occurrence_CreatedAt", "IsUnique": false, "Filter": null, "Columns": ["CareTaskOccurrenceId", "CreatedAt"], "IsDescending": null}`.
- Default `CareTaskStatusHistories.Id`: SQL `không có`; EF `(newid())`.
- Default `CareTaskStatusHistories.CreatedAt`: SQL `không có`; EF `(getutcdate())`.
- Index `CareTaskTemplates.IX_CareTaskTemplates_ElderProfileId`: SQL `CREATE NONCLUSTERED INDEX [IX_CareTaskTemplates_ElderProfileId] ON [dbo].[CareTaskTemplates]( 	[ElderProfileId] ASC ) WHERE ([IsDeleted]=(0))`; EF `{"Name": "IX_CareTaskTemplates_ElderProfileId", "IsUnique": false, "Filter": null, "Columns": ["ElderProfileId"], "IsDescending": null}`.
- Default `CareTaskTemplates.Id`: SQL `không có`; EF `(newid())`.
- Default `CareTaskTemplates.CreatedAt`: SQL `không có`; EF `(getutcdate())`.
- Default `CareTaskTemplates.IsActive`: SQL `((1))`; EF `True`.
- Default `CareTaskTemplates.IsDeleted`: SQL `((0))`; EF `không cấu hình`.
- Default `CareTaskTemplates.ReminderOffsetMinutes`: SQL `((0))`; EF `không cấu hình`.
- Default `CareTaskTemplates.TimeZoneId`: SQL `(N'SE Asia Standard Time')`; EF `SE Asia Standard Time`.
- Default `ContractScheduleSlots.IsDeleted`: SQL `((0))`; EF `False`.
- Default `ContractTemplates.IsActive`: SQL `(CONVERT([bit],(1)))`; EF `True`.
- Default `CustomerSupportRequestNotes.Id`: SQL `không có`; EF `(newid())`.
- Default `CustomerSupportRequestNotes.IsDeleted`: SQL `((0))`; EF `không cấu hình`.
- Default `CustomerSupportRequestNotes.IsInternal`: SQL `((1))`; EF `True`.
- Index `CustomerSupportRequests.IX_CustomerSupportRequests_AssignedSupportUserId`: SQL `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequests_AssignedSupportUserId] ON [dbo].[CustomerSupportRequests]( 	[AssignedSupportUserId] ASC, 	[Status] ASC, 	[CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`; EF `{"Name": "IX_CustomerSupportRequests_AssignedSupportUserId", "IsUnique": false, "Filter": "([IsDeleted]=(0))", "Columns": ["AssignedSupportUserId"], "IsDescending": null}`.
- Index `CustomerSupportRequests.IX_CustomerSupportRequests_RequesterUserId`: SQL `CREATE NONCLUSTERED INDEX [IX_CustomerSupportRequests_RequesterUserId] ON [dbo].[CustomerSupportRequests]( 	[RequesterUserId] ASC, 	[CreatedAt] DESC ) WHERE ([IsDeleted]=(0))`; EF `{"Name": "IX_CustomerSupportRequests_RequesterUserId", "IsUnique": false, "Filter": "([IsDeleted]=(0))", "Columns": ["RequesterUserId"], "IsDescending": null}`.
- Default `CustomerSupportRequests.Id`: SQL `không có`; EF `(newid())`.
- Default `CustomerSupportRequests.IsDeleted`: SQL `((0))`; EF `không cấu hình`.
- Default `FAQs.IsActive`: SQL `(CONVERT([bit],(1)))`; EF `True`.
- Default `Reports.Severity`: SQL `((0))`; EF `không cấu hình`.
- Default `Reviews.IsVisible`: SQL `(CONVERT([bit],(1)))`; EF `True`.
- Default `Skills.IsActive`: SQL `(CONVERT([bit],(1)))`; EF `True`.
- Default `SubscriptionPlans.CanUseRecommendation`: SQL `((0))`; EF `không cấu hình`.
- Default `SubscriptionPlans.IsActive`: SQL `(CONVERT([bit],(1)))`; EF `True`.