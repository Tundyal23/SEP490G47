# CareNest Role Consolidation - Detailed Backend Implementation Plan

Implementation status and actual verification results: [Role_Consolidation_Implementation_Report.md](Role_Consolidation_Implementation_Report.md).

## 1. Purpose

This document is the implementation handoff for consolidating CareNest administration roles and permissions. It is written for a new engineer or GPT-6 Sol to execute safely against the existing backend and database.

This is a **planned refactor**, not a request to delete data. The project already contains completed Family, Caregiver, Moderator, Manager, Admin, and Customer Support modules. The goal is to change the active business model without breaking historical records, existing core workflows, or database integrity.

## 2. Final Business Decisions

The following decisions are approved and must be treated as requirements:

1. Active business roles are `Family`, `Caregiver`, `Moderator`, and `Manager`.
2. The `Admin` role is retired. No endpoint, UI navigation, or permission assignment may rely on it after migration.
3. The `CustomerSupport` role is retired. Its operational workflows are removed from active use.
4. `Manager` manages all user accounts and role assignments. This is account CRUD plus changing the role of other accounts.
5. A Manager cannot change their own role.
6. The system must always retain at least one active Manager. The last active Manager cannot be deactivated, deleted, or changed to another role.
7. `Moderator` may lock or unlock only `Family` and `Caregiver` accounts. A reason is mandatory and the action must be audited.
8. Moderator has no authority to lock/unlock Managers or assign/change roles.
9. Moderator has final authority for all reports. Remove escalation to Manager and Manager report-decision APIs.
10. Manager owns Audit Log, Master Data restricted to Skills and Contract Templates, and System Announcements.
11. `System Configuration` is not exposed to Manager or any other business role. JWT, OTP, SMTP, login limits, and similar values stay as technical configuration in `appsettings`, User Secrets, and Azure App Settings.
12. Existing Admin accounts migrate to Manager. Existing Customer Support accounts are migrated to Moderator only when explicitly listed in an approved migration allow-list; all other Customer Support accounts are deactivated and have the retired role revoked.
13. Customer Support tables and their historical rows remain in the database but are not accessible through active business APIs or UI.

## 3. Target Permission Matrix

| Capability | Family | Caregiver | Moderator | Manager |
|---|---:|---:|---:|---:|
| Normal Family/Caregiver workflow | Own data only | Own data only | View where moderation requires it | View for account administration only |
| Moderate profiles, verification, care requests, FAQ/blog | No | No | Yes | No |
| Resolve reports, including severe reports | No | No | Yes, final decision | No |
| Lock/unlock Family and Caregiver accounts | No | No | Yes, reason required | No |
| Account CRUD for all accounts | No | No | No | Yes |
| Assign/change a user's role | No | No | No | Yes, never own role |
| Audit Log | No | No | No | Yes |
| Skills and Contract Templates | No | No | No | Yes |
| System Announcements | No | No | No | Yes |
| Subscription Plan Management | No | No | No | Yes |
| System Configuration | No | No | No | No |
| Customer Support modules | No | No | No | No |

## 4. Scope Mapping

### 4.1 Retain

- Family and Caregiver core workflows: profile, care request, application, booking, care agreement, care task, review, notification, subscription, and communication.
- Moderator dashboard, caregiver/profile moderation, verification review, care-request moderation, FAQ/blog management, moderation history, report management, and moderation notifications.
- Manager subscription plan management and business reporting/export.
- Audit log, Skills master data, Contract Templates, and system announcements after moving ownership to Manager.
- Historical data from the Admin and Customer Support modules.

### 4.2 Move to Manager

- `AdminAuditLogController` and related services.
- `AdminMasterDataController`, restricted to Skills and Contract Templates only.
- `AdminSystemAnnouncementController` and related services.
- Internal-staff management must be replaced by full account management for every account type.
- Legacy manager subscription routes currently named `/api/Admin/...` must be renamed to manager-owned routes.

### 4.3 Remove From Active Functionality

- `Admin` role and Admin-only authorization.
- Customer Support request, work queue, support history, customer information, login assistance, and support notification APIs.
- Manager Application and Booking Overview.
- Manager Contract Management Overview.
- Manager Customer Support Oversight.
- Manager Review Serious Reports and Moderator escalation to Manager.
- Admin System Configuration API and UI.

## 5. Safety Principles

1. Never hard-delete roles, users, audit rows, support requests, notifications, or reports during this refactor.
2. Use a new forward-only, idempotent SQL migration. Do not modify already-applied historical migrations.
3. Back up role assignments before changing any `UserRoles` rows.
4. Revoke refresh tokens for accounts whose role/status changes. Their next login must issue a fresh JWT containing only current role claims.
5. First migrate data, then deploy code that removes old endpoint access. Do not leave active users stranded with a removed role.
6. Preserve numeric notification types and historical audit actions unless a mapped display label is deliberately introduced.
7. Do not change unrelated Family/Caregiver features while consolidating roles.

## 6. Repository Areas Expected to Change

The exact filenames may vary slightly, but the current codebase contains these relevant areas.

| Area | Current files/components | Required change |
|---|---|---|
| API controllers | `AdminAuditLogController`, `AdminInternalStaffController`, `AdminMasterDataController`, `AdminSystemAnnouncementController`, `AdminSystemConfigurationController` | Move retained functions under Manager; remove System Configuration API; replace internal staff API with all-account management. |
| Customer Support API | `CustomerSupport*Controller` files | Retire from active routing and Swagger; do not drop database data. |
| Manager overview API | `ManagerApplicationBookingController`, `ManagerContractController`, `ManagerCustomerSupportController` | Retire routes/services/DI. |
| Report API | `ReportController` | Remove manager report APIs and moderator escalation API; retain moderator final resolution. |
| Account services | `AdminInternalStaffService`, `UserRepository`, auth/token services | Introduce Manager Account Management and enforce self/last-manager safeguards. |
| Moderator services | moderation/report/account-status services | Add target-role validation for lock/unlock and final report handling. |
| Configuration | `AdminSystemConfigurationService`, `SystemConfigurationRegistry` | Remove business management API. Keep runtime settings technical only. |
| Registration | `Program.cs` | Remove retired controller/service/repository registrations after all references are removed; register new Manager account service. |
| Constants/helpers | role constants, `AuditLogCatalog`, `NotificationTypes` | Centralize active roles and revise labels/actions without corrupting legacy history. |
| Data scripts | `Database/Migrations`, `CareNest_SeedData.sql`, `Database/AzureSQL/02_CareNestDB.Seed.Azure.sql` | Add consolidation migration and update seeds to remove Admin/CustomerSupport as active seed roles. |
| API documentation | Swagger, Postman collections, README/OpenAPI docs | Remove retired endpoints and document the new routes. |

## 7. Execution Plan

### Phase 0 - Preflight and Baseline

#### Objectives

- Establish a reproducible baseline before altering roles.
- Confirm every live account assigned to Admin or Customer Support.
- Identify data ownership and foreign-key dependencies before the migration.

#### Tasks

1. Create a working branch, for example `codex/role-consolidation`.
2. Record the current database schema and take a backup/snapshot for both local SQL Server and Azure SQL.
3. Export a pre-change list of users, roles, active status, and refresh token state.
4. Obtain an explicit `CustomerSupport -> Moderator` allow-list. Do not infer this mapping.
5. Run the existing backend build and test suite to capture baseline warnings/failures.
6. Generate Swagger/OpenAPI before the change and retain it as a comparison artifact.

#### Baseline SQL Checks

Adapt table/column names only if the actual schema differs:

```sql
SELECT r.Name AS RoleName, u.Id, u.Email, u.FirstName, u.LastName, u.Status, u.IsDeleted
FROM Users u
JOIN UserRoles ur ON ur.UserId = u.Id AND ur.IsDeleted = 0
JOIN Roles r ON r.Id = ur.RoleId
WHERE r.Name IN ('Admin', 'CustomerSupport', 'Customer Support')
ORDER BY r.Name, u.Email;

SELECT r.Name AS RoleName, COUNT(*) AS UserCount
FROM Roles r
LEFT JOIN UserRoles ur ON ur.RoleId = r.Id AND ur.IsDeleted = 0
GROUP BY r.Name
ORDER BY r.Name;

SELECT COUNT(*) AS SupportRequestCount FROM CustomerSupportRequests;
SELECT COUNT(*) AS SupportNoteCount FROM CustomerSupportRequestNotes;
```

#### Acceptance Criteria

- A database backup exists and can be restored in a non-production environment.
- The migration allow-list is approved.
- Current API behavior and test failures are documented before work begins.

### Phase 1 - Database Role Consolidation Migration

#### New File

Create a new idempotent migration, for example:

`C:\SEP490\CareNest\Database\Migrations\20261013_ConsolidateAdminAndCustomerSupportRoles.sql`

#### Required Migration Behavior

1. Start a transaction and use `TRY/CATCH` with rollback.
2. Confirm the roles `Manager`, `Moderator`, `Family`, and `Caregiver` exist and are active.
3. Create a backup/audit table, such as `RoleConsolidationUserRoleBackup`, containing user ID, old role ID/name, new role ID/name, migration timestamp, migration reason, and operator/script version.
4. Migrate every `Admin` role assignment to `Manager`.
5. Migrate only allow-listed Customer Support accounts to `Moderator`.
6. For non-allow-listed Customer Support accounts, remove/revoke the Customer Support role and set the account inactive or a clearly defined deactivated status. Preserve the user row.
7. Mark `Admin` and `CustomerSupport` roles inactive/retired. Do not hard-delete their role records.
8. Remove or deactivate `RolePermissions` rows for retired roles.
9. Revoke all unexpired refresh tokens for accounts affected by the migration.
10. Add audit entries for each role/status migration. Use an explicit migration action such as `System.RoleConsolidation`.
11. Leave Customer Support tables, old tickets, support notes, and notifications intact.
12. Commit only after all validation queries pass.

#### Required Guardrails

- Prevent duplicate role assignments.
- Prevent a user from receiving a retired role after the migration.
- Verify at least one active Manager remains before commit.
- Do not change the status of unrelated Family/Caregiver/Moderator/Manager users.

#### Seed Data Updates

Update `CareNest_SeedData.sql` and `AzureSQL/02_CareNestDB.Seed.Azure.sql`:

- Seed a Manager account instead of an Admin account.
- Seed only the four active roles.
- Do not seed active Customer Support permissions/routes.
- Keep any legacy role insert only when needed for historical test migration, and mark it inactive.

#### Migration Validation SQL

```sql
SELECT r.Name, COUNT(*) AS ActiveAssignments
FROM Roles r
JOIN UserRoles ur ON ur.RoleId = r.Id AND ur.IsDeleted = 0
JOIN Users u ON u.Id = ur.UserId
WHERE r.Name IN ('Admin', 'CustomerSupport', 'Customer Support')
  AND u.IsDeleted = 0 AND u.Status = 1
GROUP BY r.Name;

SELECT COUNT(*) AS ActiveManagers
FROM Users u
JOIN UserRoles ur ON ur.UserId = u.Id AND ur.IsDeleted = 0
JOIN Roles r ON r.Id = ur.RoleId
WHERE r.Name = 'Manager' AND r.IsDeleted = 0 AND u.IsDeleted = 0 AND u.Status = 1;
```

Expected result: retired roles have zero active assignments; `ActiveManagers >= 1`.

### Phase 2 - Centralize Active Roles and Authorization

#### Tasks

1. Introduce or update a single `RoleConstants`/`SystemRoles` class:

```csharp
public static class SystemRoles
{
    public const string Family = "Family";
    public const string Caregiver = "Caregiver";
    public const string Moderator = "Moderator";
    public const string Manager = "Manager";
}
```

2. Replace hard-coded active role names in controllers/services with the constants where practical.
3. Search the whole backend for `Admin`, `CustomerSupport`, `Customer Support`, `Families`, and `Caregivers`.
4. Correct old plural role comparisons to the actual database values `Family` and `Caregiver`.
5. Ensure no new or retained API has `[Authorize(Roles = "Admin")]` or `[Authorize(Roles = "CustomerSupport")]`.
6. Ensure JWT token generation reads roles from current assignments only; retired roles must not be emitted as claims.

#### Static Verification

```powershell
rg -n '\[Authorize\(Roles\s*=\s*"(Admin|CustomerSupport|Customer Support)' C:\SEP490\CareNest\Backend\CareNest_API
rg -n '"(Families|Caregivers)"' C:\SEP490\CareNest\Backend\CareNest_API
```

The first command should return no active authorization attributes after refactor. Any remaining references must be explicitly justified as legacy labels, migration scripts, or test fixtures.

### Phase 3 - Manager Account Management

#### Design

Do not simply rename `AdminInternalStaffController`. That module was limited to internal staff. Manager must manage all account types, including Family, Caregiver, Moderator, and Manager.

#### Suggested Components

- `Controllers/ManagerAccountController.cs`
- `Services/Interfaces/IManagerAccountService.cs`
- `Services/ManagerAccountService.cs`
- `Repositories/Interfaces/IManagerAccountRepository.cs` only if current patterns need it
- `DTOs/ManagerAccounts/` request/response DTOs
- Unit/integration tests under the project’s existing testing convention

#### Suggested Manager Routes

| Method | Route | Behavior |
|---|---|---|
| `GET` | `/api/manager/accounts` | Paginated account list; filter by role, status, keyword. |
| `GET` | `/api/manager/accounts/{userId}` | Full permitted account detail and role history summary. |
| `POST` | `/api/manager/accounts` | Create account; validate email/phone and assign one approved role. |
| `PUT` | `/api/manager/accounts/{userId}` | Update allowed profile/account fields. |
| `PATCH` | `/api/manager/accounts/{userId}/role` | Change target role under safeguards. |
| `DELETE` | `/api/manager/accounts/{userId}` | Soft-deactivate/delete under safeguards. |
| `PATCH` | `/api/manager/accounts/{userId}/restore` | Restore a soft-deactivated account where valid. |

#### Mandatory Service Rules

1. Manager can act on all account types but never change their own role.
2. Reject `Admin`, `CustomerSupport`, or any arbitrary role submitted by the client.
3. A role-change request must validate target role against the fixed four active roles.
4. Do not allow removal/deactivation/role change of the last active Manager.
5. Revoke target refresh tokens after role change, deactivation, or deletion.
6. Audit create, update, role change, deactivate, and restore actions, including actor, target, old/new values, reason where applicable, and timestamp.
7. Do not expose password hashes, refresh tokens, OTPs, verification raw documents, or private support-note content.
8. Enforce pagination and filtering server-side.

### Phase 4 - Moderator Account Status Management

#### Design

Create a dedicated moderator operation rather than sharing Manager account CRUD.

#### Suggested Route

`PATCH /api/moderator/accounts/{userId}/status`

Suggested request body:

```json
{
  "status": "Banned",
  "reason": "Repeated violation of community guidelines"
}
```

#### Service Rules

1. Caller must have `Moderator` role.
2. Target user must have exactly/primarily `Family` or `Caregiver` active role. Reject Moderator and Manager targets.
3. Status must be an allowed transition, for example Active <-> Banned or Active <-> Inactive according to current domain enums.
4. Require a non-empty reason with a server-side maximum length.
5. Record old status, new status, reason, actor ID, target ID, and timestamp in audit log and moderation history.
6. Revoke target refresh tokens immediately when locking/banning.
7. Send an account-status notification to the target when notification delivery is available.
8. Do not expose this endpoint to Family/Caregiver/Manager.

### Phase 5 - Transfer Retained Admin Capabilities to Manager

#### Audit Log

- Move/rewrite `AdminAuditLogController` as a Manager-protected route such as `GET /api/manager/audit-logs`.
- Keep log rows immutable and read-only.
- Update `AuditLogCatalog` to create Manager/Moderator action labels for new events.
- Render historical Admin/Customer Support events as `Legacy Admin` or `Legacy Customer Support`; do not rewrite old rows merely to rename them.

#### Master Data

- Move `AdminMasterDataController` to manager authorization and manager route namespace.
- Retain only Skills and Contract Templates.
- Remove/deprecate categories, locations/addresses, notification types, or unrelated master-data endpoints from this module unless another approved feature still owns them.
- Protect deletion when a Skill or Contract Template is referenced by active business data. Prefer inactive/soft delete.

#### System Announcements

- Move `AdminSystemAnnouncementController` to `ManagerSystemAnnouncementController` or a manager-protected equivalent.
- Support draft, publish, expiry, target audience, and audit logging if these already exist.
- Rename `NotificationTypes.AdminBroadcast` only if the numeric value remains compatible; a semantic name such as `SystemBroadcast` is preferable for new code.

#### System Configuration

- Retire `AdminSystemConfigurationController` and `AdminSystemConfigurationService` from public API/Swagger/DI.
- Do not expose an editable endpoint for JWT, refresh token, OTP, SMTP, or login limits.
- Retain runtime technical values in `appsettings*.json`, User Secrets, environment variables, and Azure App Settings.
- Remove `Auth.SupportOtpResendCooldownSeconds` from any editable registry/API surface; the application may still read it from configuration.

### Phase 6 - Moderator Final Report Resolution

#### Required Changes

1. In `ReportController`, retire manager routes such as:
   - `GET /api/reports/manager-view-report-list`
   - `GET /api/reports/manager-view-report-detail/{id}`
   - `PATCH /api/reports/manager-decide-report/{id}`
2. Retire `PATCH /api/reports/moderator-escalate-report/{id}`.
3. Keep and strengthen the moderator final resolve route.
4. Allow Moderator to resolve every severity level, record evidence/outcome/reason, and optionally perform an allowed Family/Caregiver account-status action through the dedicated policy.
5. Preserve any old `Escalated` report rows as historical state; provide a migration mapping/display label if they exist.
6. Remove Manager report decision services, DTOs, and DI registrations only after no controller/test references remain.

### Phase 7 - Retire Customer Support and Removed Manager Overview Modules

#### Customer Support

Retire active access to these components:

- `CustomerSupportRequestController`
- `CustomerSupportHistoryController`
- `CustomerSupportCustomerInformationController`
- `CustomerSupportLoginAssistanceController`
- `CustomerSupportNotificationController`
- `CustomerSupportWorkQueueController`
- matching services, repositories, DTOs, and `Program.cs` registrations

Do not drop Customer Support database tables or historical data. Add clear comments/documentation identifying them as legacy retained data.

#### Removed Manager Overview Modules

Retire:

- `ManagerApplicationBookingController` and supporting manager overview service.
- `ManagerContractController` and supporting manager overview service.
- `ManagerCustomerSupportController` and supporting manager overview service.

Core Family/Caregiver booking, contract, application, and support data must remain unchanged. Only the Manager overview API is removed.

### Phase 8 - Route, DI, Documentation, and Frontend Alignment

1. Update `Program.cs` registrations: add Manager account services; remove unused Admin, Customer Support, Manager overview, Manager serious-report, and System Configuration registrations.
2. Run the compiler after each removal wave; remove DTOs/services/repositories only when no reference remains.
3. Update Swagger/OpenAPI and Postman collections.
4. Update Flutter route guards, navigation menus, dashboard cards, and role routing:
   - remove Admin and Customer Support destinations;
   - expose Manager account/audit/master-data/announcement pages;
   - expose Moderator account-status action only on Family/Caregiver moderation views;
   - remove Manager application/booking, contract, support, and serious-report overview screens.
5. Update RBAC documentation, use cases, screen flow, permission matrix, and API inventory.

## 8. Detailed Test Plan

### 8.1 Build and Static Checks

```powershell
dotnet restore C:\SEP490\CareNest\Backend\CareNest_API
dotnet build C:\SEP490\CareNest\Backend\CareNest_API -c Release
dotnet test C:\SEP490\CareNest\Backend\CareNest_API -c Release
rg -n 'Authorize\(Roles.*(Admin|CustomerSupport|Customer Support)' C:\SEP490\CareNest\Backend\CareNest_API
rg -n 'ManagerApplicationBooking|ManagerContract|ManagerCustomerSupport|ModeratorEscalate' C:\SEP490\CareNest\Backend\CareNest_API
```

Expected: build succeeds; tests pass or pre-existing failures are separately recorded; no active authorization or route references remain for retired modules.

### 8.2 Database Migration Tests

Run the new migration against a restored production-like copy, then verify:

| Test | Expected Result |
|---|---|
| Admin user migration | Has Manager role, old Admin assignment retired, fresh login required. |
| Allow-listed Customer Support migration | Has Moderator role, fresh login required. |
| Non-allow-listed Customer Support migration | Customer Support role revoked and account inactive/deactivated. |
| Legacy support rows | Counts before/after are unchanged. |
| Last Manager safety | At least one active Manager remains. |
| Re-run migration | No duplicate `UserRoles`, no duplicate backup rows, no error. |
| Refresh tokens | Affected users cannot continue with old refresh tokens. |

### 8.3 RBAC API Matrix

Use separate JWTs for Family, Caregiver, Moderator, and Manager. Test every endpoint with valid, wrong-role, no-token, and retired-role tokens where applicable.

| Endpoint/Operation | Manager | Moderator | Family/Caregiver | Expected |
|---|---:|---:|---:|---|
| Manager account list/detail | 200 | 403 | 403 | Manager only |
| Manager creates account | 201 | 403 | 403 | Valid active role only |
| Manager changes another role | 200 | 403 | 403 | Audit and token revocation |
| Manager changes own role | 400/403 | n/a | n/a | Explicitly blocked |
| Manager changes last Manager role | 409/400 | n/a | n/a | Explicitly blocked |
| Moderator locks Family | 403 | 200 | 403 | Reason/audit/notification required |
| Moderator locks Caregiver | 403 | 200 | 403 | Reason/audit/notification required |
| Moderator locks Manager/Moderator | 403 | 400 | 403 | Explicitly blocked |
| Moderator resolves severe report | 403 | 200 | 403 | Final result, no escalation |
| Retired manager report endpoint | 404/410 | 404/410 | 404/410 | No active API |
| Audit Log | 200 | 403 | 403 | Manager only |
| Skills/templates | 200 | 403 | 403 | Manager only |
| System announcement | 200 | 403 | 403 | Manager only |
| System configuration | 404/410 | 404/410 | 404/410 | No business API |
| Customer Support endpoint | 404/410 | 404/410 | 404/410 | Retired |

### 8.4 Manager Account Management Cases

1. Create a Family, Caregiver, Moderator, and Manager account with valid inputs.
2. Reject duplicate email and phone values.
3. Reject role values `Admin`, `CustomerSupport`, unknown text, and multi-role payloads if the final policy is one business role per account.
4. Change Family to Caregiver and confirm old refresh token cannot be used.
5. Confirm Manager cannot change their own role.
6. Confirm the final active Manager cannot be deactivated, deleted, or moved to another role.
7. Confirm response payload never contains password hashes, OTPs, refresh token values, or private document content.
8. Confirm every state-changing action creates one correctly attributed audit event.

### 8.5 Moderator Status and Report Cases

1. Ban a Family with a valid reason; verify status, audit row, moderation-history row, notification, and token revocation.
2. Unban/unlock the same Family with a reason; verify equivalent history.
3. Attempt blank/too-long reason; expect validation error with no side effects.
4. Attempt to ban a Manager and Moderator; expect rejection with no side effects.
5. Resolve low, normal, and severe reports as Moderator; expect final status and no Manager involvement.
6. Confirm old escalation/Manager-decision endpoints are unavailable.

### 8.6 Regression Tests

Run representative happy paths after the RBAC refactor:

- Register, verify email, email login, Google OAuth login, reset/change password.
- Family creates and manages care requests; Moderator moderates them.
- Caregiver verification submission and Moderator verification decision.
- Family/Caregiver application, booking, and Care Agreement confirmation/PDF download.
- Care Task creation, reminder/status updates, evidence upload/download.
- Blog/FAQ moderation and notification flow.
- Subscription plan listing/purchase flow; Manager subscription plan administration.
- Existing notifications and SignalR/push notification pathways, if enabled.

### 8.7 API Smoke-Test Procedure

1. Start API with local configuration and test database.
2. Obtain test JWTs by logging in as each active role.
3. Execute the RBAC matrix with Postman/Newman or an integration-test project.
4. Check Swagger for removed endpoints.
5. Query database to validate audit rows, `UserRoles`, token revocation, and no unintended data deletion.
6. Repeat a subset against Azure staging with Azure App Settings configured.

## 9. Deployment Sequence

1. Deploy the migration to staging from a backup-restored data copy.
2. Run migration validation SQL and RBAC integration tests.
3. Deploy backend role-consolidation code to staging.
4. Deploy Flutter/web client changes so no retired route is presented.
5. Conduct role-by-role UAT using Manager, Moderator, Family, and Caregiver accounts.
6. Back up production.
7. Schedule a maintenance window if active Admin/Customer Support sessions exist.
8. Run production migration, validate active Manager count, then deploy API and client together.
9. Monitor auth failures, 403/404 rates, audit creation, refresh-token failures, and error logs for at least one business day.

## 10. Rollback Strategy

1. Before production migration, retain a full database backup and the role-assignment backup table.
2. If code deployment fails after migration, redeploy the prior API temporarily only if it can safely read retired-role state. Do not automatically restore retired roles.
3. If role mappings are wrong, use the backup table to restore assignments in a controlled corrective migration and revoke tokens again.
4. Do not drop tables or delete history as part of rollback.
5. Record all rollback/corrective changes in Audit Log.

## 11. Definition of Done

The refactor is complete only when all points below are true:

- Only `Family`, `Caregiver`, `Moderator`, and `Manager` can be assigned as active business roles.
- No active API endpoint authorizes `Admin` or `CustomerSupport`.
- Manager can safely manage all accounts and roles, without self-role change or last-Manager loss.
- Moderator can lock/unlock Family and Caregiver only, with mandatory reason, audit history, and session revocation.
- Moderator fully resolves every report; no escalation or Manager serious-report decision flow remains.
- Manager owns Audit Log, Skills, Contract Templates, System Announcements, Subscription Plans, and Business Report Export.
- System Configuration has no business-facing management API.
- Customer Support and removed Manager overview APIs are unavailable, while their database history is retained.
- Swagger, API documentation, Flutter navigation/guards, role matrix, and report documentation match the final model.
- Database migration, build, automated tests, RBAC tests, and regression smoke tests have passed in staging.

## 12. Recommended Implementation Order

1. Baseline backup, role inventory, allow-list approval, and test baseline.
2. Add role constants and write migration script; test it locally on copied data.
3. Implement Manager Account Management plus self/last-manager safeguards.
4. Implement Moderator Account Status Management.
5. Move Audit Log, Skills/Templates, and System Announcements to Manager.
6. Remove Manager report decision/escalation flow; make Moderator final resolver.
7. Retire Customer Support, removed Manager overview, and System Configuration endpoints/services/DI.
8. Update seeds, Swagger, documentation, Flutter navigation/guards, and API collections.
9. Run complete migration, RBAC, regression, staging, and deployment validation.

This order intentionally builds the new safe access paths before removing the old ones.
