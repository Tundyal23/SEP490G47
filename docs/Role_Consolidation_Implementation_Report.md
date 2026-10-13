# Role Consolidation Implementation Report

Date: 2026-10-13. Scope: CareNest backend and local SQL Server. Azure has not been migrated.

## Implemented

- Active roles are Family, Caregiver, Moderator, and Manager. Registration and self-service role selection cannot assign retired/internal roles.
- Added Manager account list/detail/create/update/role-change/soft-delete/restore APIs with self-role and last-active-Manager safeguards, audit logs, and refresh-token revocation.
- Added Moderator account lock/unlock for Family/Caregiver only, with mandatory reason, audit history, notification, and refresh-token revocation.
- Manager now owns audit logs, Skills, Contract Templates, system announcements, subscription plans, dashboard, and business report export.
- Moderator is the final report resolver and can classify severity during resolution. Manager report decision and Moderator escalation routes and service methods are retired. Historical Escalated reports remain resolvable by Moderator.
- Retired Admin, Customer Support, and removed Manager overview API routes. Historical support records and retired role links are retained.
- JWT/OTP/email settings now come from deployment configuration rather than editable database settings.
- Added an idempotent SQL migration and updated local/Azure seed scripts.

## Local Verification

- Local database backup: `C:\SQL\MSSQL16.MSSQLSERVER\MSSQL\Backup\CareNestDB_PreRoleConsolidation_20261013.bak`.
- Migration ran three times successfully. One historical Admin link is soft-deleted; that account has one active Manager link. There are zero active Admin/CustomerSupport assignments and one active Manager.
- `dotnet test Backend\CareNest_BackEnd.sln -c Release --no-restore`: 10 passed, 0 failed. One pre-existing duplicate-using compiler warning remains.
- Direct API login succeeded for Manager, Moderator, Family, and Caregiver.
- Manager-only account/audit/announcement/subscription routes returned 200 for Manager and 403 for Moderator/Family. Skills and Contract Templates returned 200 after fixing concurrent use of a scoped `DbContext`.
- Manager self-role change and deletion of the last active Manager returned 409. Retired Admin role assignment returned 400. Manager create, change-role, and soft-delete operations succeeded for a temporary account.
- Moderator ban/unban of a Family returned 200; the account is Active again. Audit and notifications were persisted. Moderator lock of Manager returned 409.
- Moderator account list contained Family/Caregiver only; Manager detail returned 404 and `role=Manager` filter returned 400.
- A Caregiver created a local test report; Moderator resolved it with `severity=2` (Critical). API and database showed final status `ResolvedByModerator` with Critical severity. The test report was then soft-hidden; its audit history remains.
- Retired routes returned 404. Swagger contained 180 paths and no retired Admin, Customer Support, Manager report/overview, or Moderator escalation paths.

## Not Yet Verified

- Azure SQL migration and staging deployment. Back up Azure SQL and review the CustomerSupport-to-Moderator allow-list before running the migration there.
- Flutter navigation/route guards: no Flutter source is present in this repository checkout.
- Resolution of a pre-existing legacy `Escalated` report was not exercised because the local database had no such record. New Critical-report resolution was tested directly.
- Full Family/Caregiver regression, payment gateway, OAuth, Azure Blob, email, and background-job integration were not run as part of this role refactor.

The local API process used for smoke testing was stopped after verification.
