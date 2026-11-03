# Screen and View Inventory

Inventory covers every Screen/Page/Shell/Gate-named Flutter widget found (including helper widgets) and every Razor view. Import reachability is not navigation proof. Six additional empty Dart files contain no widget class.

## Flutter

| Widget | Source | State/evidence |
|---|---|---|
| CaregiverExperienceRegisterScreen | Mobile/carenestapp/lib/features/auth/presentation/caregiver_experience_register_screen.dart:8 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| CaregiverRegisterScreen | Mobile/carenestapp/lib/features/auth/presentation/caregiver_register_screen.dart:10 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| CaregiverScheduleRegisterScreen | Mobile/carenestapp/lib/features/auth/presentation/caregiver_schedule_register_screen.dart:7 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| CaregiverSkillsRegisterScreen | Mobile/carenestapp/lib/features/auth/presentation/caregiver_skills_register_screen.dart:7 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| ChooseRoleScreen | Mobile/carenestapp/lib/features/auth/presentation/choose_role_screen.dart:8 | Not imported from current main entry; legacy/unreachable candidate |
| FamilyEldersRegisterScreen | Mobile/carenestapp/lib/features/auth/presentation/family_elders_register_screen.dart:32 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| FamilyRegisterScreen | Mobile/carenestapp/lib/features/auth/presentation/family_register_screen.dart:10 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| ForgotPasswordScreen | Mobile/carenestapp/lib/features/auth/presentation/forgot_password_screen.dart:11 | Auth API present; real OTP/password changes NOT TESTED; see audit security regressions |
| LoginScreen | Mobile/carenestapp/lib/features/auth/presentation/login_screen.dart:15 | Current browser smoke PASS with seed login; business lifecycle not certified |
| RegisterScreen | Mobile/carenestapp/lib/features/auth/presentation/register_screen.dart:15 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| ResetPasswordScreen | Mobile/carenestapp/lib/features/auth/presentation/reset_password_screen.dart:13 | Auth API present; real OTP/password changes NOT TESTED; see audit security regressions |
| RoleSelectionScreen | Mobile/carenestapp/lib/features/auth/presentation/role_selection_screen.dart:9 | Implemented and mock-tested, but not used by actual login/root (AUD-FE-02) |
| SessionGate | Mobile/carenestapp/lib/features/auth/presentation/session_gate.dart:11 | Implemented and mock-tested, but not used by actual login/root (AUD-FE-02) |
| VerificationPendingScreen | Mobile/carenestapp/lib/features/auth/presentation/verification_pending_screen.dart:11 | Auth API present; real OTP/password changes NOT TESTED; see audit security regressions |
| WelcomeScreen | Mobile/carenestapp/lib/features/auth/presentation/welcome_screen.dart:10 | Source/import reachable; isolated screen/browser completion NOT TESTED |
| BlogPage | Mobile/carenestapp/lib/features/blog/presentation/blog_page.dart:15 | Public API GET smoke PASS; management writes NOT TESTED |
| BlogDetailPage | Mobile/carenestapp/lib/features/blog/presentation/blog_page.dart:272 | Public API GET smoke PASS; management writes NOT TESTED |
| CaregiverDiscoveryPage | Mobile/carenestapp/lib/features/caregivers/presentation/caregiver_discovery_page.dart:18 | API routes present and list endpoints smoke-reviewed; full search/apply mutation E2E NOT TESTED |
| _CaregiverPageHeader | Mobile/carenestapp/lib/features/caregivers/presentation/caregiver_discovery_page.dart:822 | Shared/helper widget; not an independent route |
| FaqPage | Mobile/carenestapp/lib/features/faq/presentation/faq_page.dart:13 | Public API GET smoke PASS; management writes NOT TESTED |
| ProfileDetailScreen | Mobile/carenestapp/lib/features/home/presentation/account_screens.dart:10 | PLACEHOLDER; browser verified for account booking menu (AUD-FE-01) |
| HomePage | Mobile/carenestapp/lib/features/home/presentation/home_page.dart:17 | Current browser smoke PASS with seed login; business lifecycle not certified |
| HomeScreen | Mobile/carenestapp/lib/features/home/presentation/home_screen.dart:8 | Legacy home path; current / uses HomePage |
| ChangePasswordScreen | Mobile/carenestapp/lib/features/home/presentation/screen/change_password_screen.dart:6 | Auth API present; real OTP/password changes NOT TESTED; see audit security regressions |
| FavoriteCaregiversScreen | Mobile/carenestapp/lib/features/home/presentation/screen/favorite_caregivers_screen.dart:5 | Source/import reachable; isolated screen/browser completion NOT TESTED |
| MyPackagesScreen | Mobile/carenestapp/lib/features/home/presentation/screen/my_packages_screen.dart:5 | Not imported from current main entry; legacy/unreachable candidate |
| ProfileScreen | Mobile/carenestapp/lib/features/home/presentation/screen/profile_screen.dart:7 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| JobsPage | Mobile/carenestapp/lib/features/jobs/presentation/jobs_page.dart:17 | API routes present and list endpoints smoke-reviewed; full search/apply mutation E2E NOT TESTED |
| _PageIntro | Mobile/carenestapp/lib/features/jobs/presentation/jobs_page.dart:1720 | Shared/helper widget; not an independent route |
| BlogManagementPage | Mobile/carenestapp/lib/features/moderator/presentation/blog_management_page.dart:8 | Public API GET smoke PASS; management writes NOT TESTED |
| _BlogEditorPage | Mobile/carenestapp/lib/features/moderator/presentation/blog_management_page.dart:1000 | Shared/helper widget; not an independent route |
| FaqManagementPage | Mobile/carenestapp/lib/features/moderator/presentation/faq_management_page.dart:8 | Public API GET smoke PASS; management writes NOT TESTED |
| _FaqEditorPage | Mobile/carenestapp/lib/features/moderator/presentation/faq_management_page.dart:873 | Shared/helper widget; not an independent route |
| ModeratorShell | Mobile/carenestapp/lib/features/moderator/presentation/moderator_shell.dart:12 | Blog/FAQ wired; default dashboard empty (AUD-FE-03) |
| ModeratorPageHeader | Mobile/carenestapp/lib/features/moderator/presentation/widgets/moderator_widgets.dart:5 | Shared/helper widget; not an independent route |
| ProfileCompletenessScreen | Mobile/carenestapp/lib/features/profile/presentation/profile_completeness_screen.dart:9 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| ProfileEditScreen | Mobile/carenestapp/lib/features/profile/presentation/profile_edit_screen.dart:7 | API integration source present; profile/onboarding tests mostly mocked; real writes/OTP E2E NOT TESTED |
| PaymentResultScreen | Mobile/carenestapp/lib/features/subscription/presentation/payment_result_screen.dart:14 | Widget tests/mock statuses only; no real payment/callback E2E |
| SubscriptionScreen | Mobile/carenestapp/lib/features/subscription/presentation/subscription_screen.dart:13 | Widget tests cover states/navigation; live metadata blocks paid plans; prior browser integration verified, audit avoids expiry-changing GET |
| AuthShell | Mobile/carenestapp/lib/shared/widgets/auth_shell.dart:6 | Shared/helper widget; not an independent route |

Empty legacy files: `application_history_screen.dart`, `contact_requests_screen.dart`, `contracts_screen.dart`, `hiring_history_screen.dart`, `saved_posts_screen.dart`, `verification_requests_screen.dart` (all in `features/home/presentation/screen`, all 0 bytes).

## ASP.NET Razor views

| View | Controller/service family | Runtime scope |
|---|---|---|
| UI/CareNest_Web/Views/Auth/ChangePassword.cshtml | Auth controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Auth/ChooseRole.cshtml | Auth controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Auth/ForgotPassword.cshtml | Auth controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Auth/Login.cshtml | Auth controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | GET 200; anti-forgery login POST 302; logout verified |
| UI/CareNest_Web/Views/Auth/Register.cshtml | Auth controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Auth/ResetPassword.cshtml | Auth controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Auth/VerifyEmail.cshtml | Auth controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Blog/Detail.cshtml | Blog controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Public index HTTP GET smoke 200; every detail/form NOT TESTED |
| UI/CareNest_Web/Views/Blog/Index.cshtml | Blog controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Public index HTTP GET smoke 200; every detail/form NOT TESTED |
| UI/CareNest_Web/Views/Bookings/Agreements.cshtml | Bookings controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Bookings/Create.cshtml | Bookings controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Bookings/Detail.cshtml | Bookings controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Bookings/Edit.cshtml | Bookings controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Bookings/Index.cshtml | Bookings controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/Applications.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/EditProfile.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/Index.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/Profile.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/Recommendations.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/Request.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/Requests.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/Schedule.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/Skills.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregiver/Verifications.cshtml | Caregiver controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Caregivers/Detail.cshtml | Caregivers controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Public index HTTP GET smoke 200; every detail/form NOT TESTED |
| UI/CareNest_Web/Views/Caregivers/List.cshtml | Caregivers controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Public index HTTP GET smoke 200; every detail/form NOT TESTED |
| UI/CareNest_Web/Views/Caregivers/Recommendations.cshtml | Caregivers controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Public index HTTP GET smoke 200; every detail/form NOT TESTED |
| UI/CareNest_Web/Views/CareRequests/Applications.cshtml | CareRequests controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/CareRequests/Detail.cshtml | CareRequests controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/CareRequests/Form.cshtml | CareRequests controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/CareRequests/Index.cshtml | CareRequests controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/CareRequests/Prerequisite.cshtml | CareRequests controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/CareTasks/Create.cshtml | CareTasks controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Read API blocked by Blob DI (AUD-RUN-01); view lifecycle NOT TESTED |
| UI/CareNest_Web/Views/CareTasks/Detail.cshtml | CareTasks controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Read API blocked by Blob DI (AUD-RUN-01); view lifecycle NOT TESTED |
| UI/CareNest_Web/Views/CareTasks/Index.cshtml | CareTasks controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Read API blocked by Blob DI (AUD-RUN-01); view lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Contacts/Index.cshtml | Contacts controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Family/Edit.cshtml | Family controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Family/ElderForm.cshtml | Family controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Family/Elders.cshtml | Family controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Family/Index.cshtml | Family controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Authenticated HTTP GET 200 after seed login |
| UI/CareNest_Web/Views/Family/Setup.cshtml | Family controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Faq/Index.cshtml | Faq controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Public index HTTP GET smoke 200; every detail/form NOT TESTED |
| UI/CareNest_Web/Views/Home/Index.cshtml | Home controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Public index HTTP GET smoke 200; every detail/form NOT TESTED |
| UI/CareNest_Web/Views/Home/Privacy.cshtml | Home controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Public index HTTP GET smoke 200; every detail/form NOT TESTED |
| UI/CareNest_Web/Views/Home/Session.cshtml | Home controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Public index HTTP GET smoke 200; every detail/form NOT TESTED |
| UI/CareNest_Web/Views/Messages/Conversation.cshtml | Messages controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Messages/Index.cshtml | Messages controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Moderator/CareRequest.cshtml | Moderator controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Moderator/CareRequests.cshtml | Moderator controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Moderator/Index.cshtml | Moderator controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Moderator/Report.cshtml | Moderator controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Moderator/Reports.cshtml | Moderator controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Moderator/Verification.cshtml | Moderator controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Moderator/Verifications.cshtml | Moderator controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorAccounts/Detail.cshtml | ModeratorAccounts controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorAccounts/Index.cshtml | ModeratorAccounts controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorBlog/Form.cshtml | ModeratorBlog controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorBlog/Index.cshtml | ModeratorBlog controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorBlogCategories/Form.cshtml | ModeratorBlogCategories controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorBlogCategories/Index.cshtml | ModeratorBlogCategories controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorFaq/Form.cshtml | ModeratorFaq controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorFaq/Index.cshtml | ModeratorFaq controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorNotices/Create.cshtml | ModeratorNotices controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/ModeratorNotices/Index.cshtml | ModeratorNotices controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Notifications/Index.cshtml | Notifications controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Reviews/Caregiver.cshtml | Reviews controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Reviews/Index.cshtml | Reviews controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Shared/AccessDenied.cshtml | Shared controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Shared layout/import helper; compiled only |
| UI/CareNest_Web/Views/Shared/Error.cshtml | Shared controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Shared layout/import helper; compiled only |
| UI/CareNest_Web/Views/Shared/_Layout.cshtml | Shared controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Shared layout/import helper; compiled only |
| UI/CareNest_Web/Views/Shared/_ValidationScriptsPartial.cshtml | Shared controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Shared layout/import helper; compiled only |
| UI/CareNest_Web/Views/Staff/Detail.cshtml | Staff controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Staff/Edit.cshtml | Staff controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Staff/FinanceIndex.cshtml | Staff controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Staff/Index.cshtml | Staff controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Staff/List.cshtml | Staff controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Staff/Reports.cshtml | Staff controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Compiled; corresponding GET/POST lifecycle NOT TESTED |
| UI/CareNest_Web/Views/Subscriptions/Index.cshtml | Subscriptions controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | BLOCKED by legacy API root routes (AUD-WEB-01) |
| UI/CareNest_Web/Views/Subscriptions/Payment.cshtml | Subscriptions controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | BLOCKED by legacy API root routes (AUD-WEB-01) |
| UI/CareNest_Web/Views/Subscriptions/PaymentStatus.cshtml | Subscriptions controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | BLOCKED by legacy API root routes (AUD-WEB-01) |
| UI/CareNest_Web/Views/_ViewImports.cshtml | _ViewImports.cshtml controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Shared layout/import helper; compiled only |
| UI/CareNest_Web/Views/_ViewStart.cshtml | _ViewStart.cshtml controller -> CareNestApiClient/FamilyApiService (shared views have no handler) | Shared layout/import helper; compiled only |