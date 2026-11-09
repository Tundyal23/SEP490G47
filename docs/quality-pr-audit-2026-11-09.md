# CareNest quality and PR audit – 09/11/2026

## Scope and synchronization
- Working branch: DungVT. The backup branch was not modified.
- Integrated origin/develop a34b387 (two new commits since the previous audit). Resolved account_screens.dart by retaining the mobile side panel and desktop menu with the stable test key on both. Resolved pubspec.yaml by keeping one camera dependency. API port and camera changes already present on both branches were deduplicated by Git; no duplicate declarations were introduced.
- No database model, migration, SQL script, backend configuration or secret was changed by this quality pass.

## Analyzer classification (all 37 original diagnostics)
| Severity | Rule | Count | Resolution |
| --- | --- | ---: | --- |
| warning | unused_element | 13 | Removed unreachable private widgets/helpers superseded by the current home, caregiver, jobs and notification views. Removed dependent private helpers only after confirming no remaining callers. |
| warning | unused_element_parameter | 1 | Removed obsolete optional argument with its unused detail-row widget. |
| warning | unused_import | 5 | Removed unused page/account imports. |
| warning | unused_field | 1 | Removed the map generation counter that was incremented but never read. |
| warning | unnecessary_non_null_assertion | 1 | Removed redundant assertion after flow promotion. |
| info | deprecated_member_use | 6 | Replaced DropdownButtonFormField.value with initialValue. |
| info | use_null_aware_elements | 8 | Replaced nullable conditional collection entries with null-aware entries; payload omission semantics preserved. |
| info | curly_braces_in_flow_control_structures | 2 | Added braces without changing conditions. |

Analyzer also caught a pre-existing unbraced conditional exposed by formatting; it was fixed. No lint configuration or test exclusions were added. Final flutter analyze exits 0: No issues found.

Removed obsolete declarations include _DetailRow, _dayVietnamese, _slotVietnamese, _MobileWideLink, _UserAvatar, old popup-menu helpers, _PageIntro, _SearchToolbar and its private filter helpers, _Pill, _PosterProfileDialog and its private row helper, _DetailHeading and unused notification application shortcut methods. Current account menus, job history/application dialogs and notification navigation remain in use.

## Local validation
- Flutter 3.47.7 stable / Dart 3.13.5.
- flutter pub get: PASS; lockfile unchanged. Newer packages outside current constraints were not upgraded.
- flutter analyze: PASS, 0 errors / 0 warnings / 0 info.
- flutter test: PASS, 131 passed / 0 failed; no deleted/skipped tests.
- flutter build web --dart-define-from-file=config/carenest-web-development.json: PASS.
- Backend restore/build Release: PASS, 0 warnings/errors.
- Backend tests Release: PASS, 530 passed / 0 failed / 0 skipped.
- ASP.NET UI restore/build Release: PASS, 0 warnings/errors.
- git diff --check: PASS.

Existing tests cover anonymous/private routing, moderator login/restoration, subscription and payment state, Family/Caregiver menu navigation, verification ownership/authorization/uploads, session revocation/transport and public-profile privacy. This is automated unit/widget/in-memory coverage, not a live full-system E2E result.

## API, database and security review
- Subscription/payment reads use current-user ownership and Family/Caregiver authorization. PayOS webhook signature and Casso secure-token checks remain intact; existing tests include payment signature/idempotency and subscription authorization.
- Verification routes match Flutter's /caregiver-verifications paths; backend requires Caregiver and passes authenticated user ID into ownership checks. Document read URLs remain no-store.
- Web development now uses https://localhost:7249/api from the latest develop config; Android emulator uses http://10.0.2.2:5005/api. Explicit API_BASE_URL overrides defaults. HTTPS requires the local backend certificate to be trusted.
- No API listener on ports 5005/7249 was observed during this pass. The API has background services that write business data, so it was not started against an unidentified live database just for this audit.
- Existing SQL Server configuration and migration files were inspected in source only; no migration, seed, payment or database mutation was executed. Schema compatibility against a running database was not verified.
- REST CORS is broad in the existing backend; bearer/role/ownership controls remain in place. Production origin/HTTPS policy should be reviewed separately. No new endpoint or permission relaxation was introduced.

## CI and PR
- Existing CI runs on push to develop/main and on PR targeting develop/main.
- Added a separate flutter-quality job using the locally verified Flutter version, with pub get, analyze, all tests and Web build. Existing .NET job and triggers are preserved.
- Existing PR #18 is reused: https://github.com/Tundyal23/SEP490G/pull/18. Requested title: Fix Flutter integration, routing and regression tests.
- GitHub reported develop protected=false and required status-check enforcement off with no required contexts. Rules endpoint returned HTTP 403 (plan restriction). Branch policy was not changed.
- First new CI run 42560662357: .NET job passed; Flutter had 127 passing tests and 4 golden test failures on Linux (1.25–2.91% pixel differences across the eight existing Windows reference images). The Flutter job now runs on Windows to match the reference rendering platform, keeping exact pixel comparisons, every test and all golden files unchanged. The final run is checked live on the PR and reported in the final response.
- No automatic merge was requested or enabled.

## Unverified E2E and remaining limitations
No live E2E claim is made for registration/login/logout/refresh across browser and real backend, database migrations/schema, email/Google credentials, PayOS/Casso callback, storage uploads or real-device camera. These require a known test environment and credentials/services. Production configuration and certificate/CORS behavior need environment-specific checks. Review and user approval remain necessary before merging.
