# CareNest — Full System Audit

Ngày kiểm tra: **30/10/2026 — Asia/Saigon**. Branch: **develop**, HEAD: **0ae250c**. Phạm vi là checkout local hiện tại, bao gồm các thay đổi chưa commit có sẵn; không đại diện cho Production hay một clean checkout chỉ gồm HEAD.

## 1. Executive Summary

**Kết luận: NOT READY** để coi toàn hệ thống ổn định hoặc tiếp tục mở rộng tính năng mà chưa xử lý các chặn ưu tiên P0/P1 dưới đây. Có nhiều chức năng đọc dữ liệu và xác thực chạy được thực tế, nhưng thành công của login/build không phản ánh độ hoàn thiện của Booking, Contract, Payment, Verification hay các màn hình Flutter còn thiếu.

Phát hiện nghiêm trọng nhất là **public profile trả thông tin chăm sóc người cao tuổi cho request không đăng nhập**. Đã tái hiện chỉ trên tài khoản seed, không truy cập hồ sơ người dùng thật và không lưu nội dung cá nhân. Ba vấn đề xác thực khác đã được kiểm chứng: reset mật khẩu không thu hồi phiên; verify email có thể kích hoạt lại tài khoản bị khóa; logout Flutter không thu hồi phiên server.

Những phần đã có bằng chứng hoạt động trong lượt audit:

- Restore/build Backend và ASP.NET Web; build Flutter Web.
- Login API bằng seed Family/Caregiver/Moderator; nhiều API GET đọc hồ sơ, booking, hợp đồng, thông báo, hội thoại, review.
- Refresh tuần tự: token cũ bị từ chối, refresh token không dùng lại được; API logout làm token hết hiệu lực.
- Flutter browser login và điều hướng tài khoản; ASP.NET Web login có anti-forgery, trang Family và logout.
- Kết nối SQL Server, đọc metadata của 50 bảng, đối chiếu model EF 46 entity.

Những phần **không được coi là hoàn tất**:

- Public/private profile separation, password/session revocation và account-state transitions có lỗi.
- Care Task và Verification GET gặp 500 vì dependency Azure Blob, dù database health 200.
- Hai gói trả phí có dữ liệu metadata cũ, không ánh xạ được vai trò; ASP.NET Subscription còn gọi API root cũ.
- Nhiều mục account Flutter chỉ dẫn đến placeholder; dashboard Moderator mặc định trống; luồng login/root không đi qua onboarding gate hiện có.
- Full Flutter quality gate thất bại; không có bằng chứng E2E cho giao dịch, booking lifecycle, ký hợp đồng, OTP/email, upload private evidence hay Android.

**Register: 24 phát hiện/rủi ro — 1 CRITICAL, 10 HIGH, 10 MEDIUM, 3 LOW.** Mỗi mục phân biệt CONFIRMED và RISK; không cộng các rủi ro thiết kế thành số lỗi runtime đã tái hiện.

### Phạm vi và nguyên tắc bằng chứng

Audit chỉ thêm báo cáo/phụ lục và ba file test an toàn. **Không sửa mã nghiệp vụ, không sửa cấu hình Production, không chạy migration, không cập nhật trực tiếp dữ liệu/schema, không commit/push/deploy.** Truy vấn SQL chỉ đọc metadata/tổng hợp và một tài khoản seed. Login/refresh/logout trên tài khoản seed là các thao tác xác thực được phép; chúng có ghi LastLogin/session theo cơ chế bình thường. Không tạo tài khoản, booking, hợp đồng, giao dịch, review, OTP hoặc thông báo.

Backend Development có sẵn được tái sử dụng; audit không khởi động lại Backend để tránh chạy thêm các tác vụ nền có ghi dữ liệu. ASP.NET Web và Flutter do audit khởi động được dừng khi hoàn tất. Tác vụ nền của Backend đã có sẵn vẫn nằm ngoài quyền kiểm soát dữ liệu chỉ đọc của audit.

### Repository và kiến trúc thực tế

| Thành phần | Thực tế tìm thấy |
|---|---|
| Backend | `Backend/CareNest_API`, ASP.NET Core net8.0, Controller → Service → Repository → EF SQL Server; 38 controller, 217 endpoint theo attribute |
| Backend tests | `Backend/CareNest_API.Tests`, net9.0/xUnit; fake repositories, policy middleware trong bộ nhớ và metadata/model tests |
| Flutter | `Mobile/carenestapp`; 80 file Dart trong `lib`; 40 widget có tên Screen/Page/Shell/Gate, bao gồm helper; state chủ yếu `setState`/`FutureBuilder` và service/client |
| ASP.NET Web | `UI/CareNest_Web`, MVC net9.0; 82 Razor view/partial/import, server-side session, typed `HttpClient` |
| Database | SQL schema/seed/manual patches trong `Database` và `Backend`; EF migrations/snapshot trong `Backend/CareNest_API/Data/Migrations` |
| Tích hợp ngoài | Azure Blob, Azure OpenAI embeddings, SMTP, Google sign-in, PayOS, Casso, Nominatim/OSM; không thấy dependency Redis bắt buộc trong cấu hình/DI được kiểm tra |
| Runtime config | Profile HTTP Backend và các file `.run` truyền API URL qua file define; URL đúng cho Web hiện tại: `http://localhost:5005/api` |

Trạng thái Git ban đầu đã dirty ở cấu hình Backend/API URL, navigation/UI Flutter, test Subscription, README và các file mới từ các lượt sửa trước. Không checkout/reset/merge hoặc hoàn tác các thay đổi đó. Không suy luận mọi lỗi là do git pull: các vấn đề có thể nằm trong local config, code đã tồn tại hoặc dữ liệu database độc lập với Git. Xem kiểm tra bảo toàn source tại phụ lục.

## 2. Build & Test Results

| Kiểm tra | Kết quả | Bằng chứng/phạm vi |
|---|---|---|
| `dotnet restore Backend/CareNest_BackEnd.sln` | PASS | Restore thành công; lần chạy bị hạn chế ban đầu không hoàn tất, đã chạy lại trong môi trường có quyền phù hợp |
| `dotnet build Backend/CareNest_BackEnd.sln --no-restore` | PASS | 0 warning, 0 error |
| `dotnet restore UI/CareNest_Web.sln` | PASS | Dependencies up-to-date |
| `dotnet build UI/CareNest_Web.sln --no-restore` | PASS | 0 warning, 0 error |
| Backend test baseline | PASS | **390/390**, 0 skipped, trước khi thêm regression audit |
| Backend test sau audit | **FAIL** | **390 PASS / 4 FAIL / 394 total**; bốn case mới tái hiện lỗi privacy/reset/verify-state, không phải lỗi compile |
| `flutter pub get` | PASS | Không nâng dependency; 24 package có phiên bản mới không nằm trong constraint hiện tại, không tự coi đó là lỗi |
| `flutter analyze --no-pub` | **FAIL** | **0 error, 16 warning, 16 info**; lệnh exit 1 với tổng 32 vấn đề |
| Full Flutter test baseline | **FAIL** | **87 PASS / 2 FAIL / 89 total**; cả hai lỗi ở `test/widget_test.dart` |
| Regression enum audit | **FAIL** | **0 PASS / 1 FAIL**; Backend status 0 bị hiển thị `Chưa xác định` thay vì `Hết hạn` |
| Flutter full suite cuối audit | **FAIL** | Đã chạy lại cùng một lệnh cho **90 case: 87 PASS / 3 FAIL**; hai lỗi baseline và một regression enum mới |
| Analyze riêng test Dart mới | PASS | Không có vấn đề mới trong file regression audit |
| `flutter build web --no-pub --dart-define-from-file=.dart_tool/carenest-development.json` | PASS | Build thành công, Wasm dry run thành công; không phải kiểm thử Wasm runtime |
| NuGet vulnerability scan Backend | **FAIL security gate** | Transitive `System.Security.Cryptography.Pkcs` 8.0.1 có một advisory High và một Moderate; lệnh scan exit 0 không có nghĩa không có lỗ hổng |
| NuGet vulnerability scan ASP.NET Web | PASS trong phạm vi scan | Không liệt kê package NuGet bị ảnh hưởng; không đánh giá toàn bộ runtime/OS |
| Backend runtime | PASS có giới hạn | Listener Development có sẵn, Swagger và `/health/db` phản hồi; không cold-restart Backend trong audit |
| API smoke | Kết quả hỗn hợp | 59 request hợp lệ: 47 HTTP 200, 6 HTTP 401, 3 HTTP 403, 1 HTTP 400 dự kiến theo vai trò, **2 HTTP 500 lỗi Azure** |
| Public profile privacy | **FAIL** | Một request 200 không đăng nhập trả trường dữ liệu riêng tư; kiểm tra này nằm riêng với 59 request trên |
| Flutter browser E2E | PASS cho login, FAIL cho mức hoàn thiện account flow | Login seed thành công; menu booking dẫn đến placeholder; logout local không revoke server |
| ASP.NET Web HTTP E2E | PASS cho auth/read | GET login 200 → POST login có anti-forgery 302 `/Family` → Family 200 → logout 302 → protected page redirect login |
| Android emulator/thiết bị thật | NOT TESTED | `flutter devices` chỉ thấy Windows, Chrome, Edge; không có Android kết nối |
| Booking/contract/payment/OTP/upload mutation E2E | NOT TESTED | Không có môi trường dữ liệu được đánh dấu disposable cho các thao tác nghiệp vụ; không dùng dữ liệu thật để thử ghi |

Các 401/403 trong smoke test là kết quả kiểm tra quyền/thu hồi token có chủ đích, không phải lỗi kết nối. HTTP 400 ở `/api/Profile/completeness` với Moderator không chứng minh lỗi module Family/Caregiver. Ba probe công khai sai đường dẫn do bước khám phá audit đã được loại khỏi thống kê và lưu riêng trong `EXCLUDED_AUDIT_PROBES.json`; không đưa chúng vào bug register của ứng dụng.

### Chất lượng và giới hạn bộ test

- **292/390** case baseline Backend thuộc `SubscriptionAuthorizationTests`: kiểm tra attribute/policy bằng authentication handler giả và middleware trong bộ nhớ, không chạy toàn bộ startup/DB/JWT thật. Đây là bằng chứng policy có ích, nhưng không phải 292 luồng nghiệp vụ E2E.
- `RoleAuthorizationTests`, fake service/repository tests và JWT claim tests cũng không kiểm chứng tính nguyên tử của refresh/reset trên SQL Server.
- `PaymentIdempotencyModelTests` dựng model SQL Server để kiểm tra metadata; không gửi webhook thật và không tạo hai transaction đồng thời trên database thật.
- `UnitTest1.Test1` có body rỗng; không đóng góp bằng chứng nghiệp vụ.
- Flutter profile/onboarding/subscription tests dùng `MockClient`/fixtures/SharedPreferences giả và golden files; giá/trạng thái mang tên “real” trong test là dữ liệu fixture từ mock, không phải API thật.
- Hai lỗi baseline Flutter: root/login `pumpAndSettle` timeout; Moderator test kỳ vọng nhãn cũ `Quản lý bài viết`, trong khi code có `Quản lý blog`, kèm overflow trong môi trường font test. Chưa kết luận các overflow Ahem đó là lỗi giao diện Production.
- Ba file audit mới **cố ý giữ assertion an toàn và đang FAIL vì lỗi có sẵn**, không sửa assertion để biến thành PASS: `AuditAuthenticationRegressionTests.cs` (3 case), `AuditPublicProfilePrivacyTests.cs` (1 case), `audit_subscription_status_test.dart` (1 case).

## 3. Backend Assessment

| Module | Đã kiểm tra | Đánh giá hiện tại |
|---|---|---|
| Authentication | DTO/routes; BCrypt; JWT issuer/audience/signature/lifetime; session check; login/refresh/logout runtime | Login và sequential refresh/logout hoạt động. Reset revocation và verify-state có lỗi HIGH; concurrent refresh là rủi ro chưa tái hiện |
| User/roles/permissions | Controller attributes, role-selection service/repository lock; policy tests; seed role-denial requests | Boundary Family/Caregiver/Moderator được kiểm tra một phần; không mặc định toàn bộ object-level authorization đã đúng |
| Profile/family/elder | DTO, owner repositories, current profile GET, public profile source và anonymous seed request | Private current-profile read được; **public DTO lộ thông tin riêng tư CRITICAL** |
| Caregiver/onboarding | Options/status/profile reads, form/widget tests, role/gate navigation | API/DTO và nhiều bước form đã có; actual new-user/OTP/onboarding E2E chưa kiểm chứng; gate chưa nối đúng entry |
| Discovery/favorites | Public caregiver list và Family favorites GET; source route matching | Có backend/client thật; toggle favorite và toàn bộ filter/ranking chưa E2E |
| Care requests/applications/contact | Role routes, owner-scoped queries, Family list GET, DTO/client paths | Read paths có bằng chứng; create/update/apply/approve/cancel chưa kiểm thử ghi |
| Booking/schedules | Family/Caregiver GET, approved-applications GET; owner filters trong BookingRepository | Read API hoạt động với seed. Không chứng minh chống double booking, lịch chồng lấn hoặc toàn lifecycle |
| Contracts | Owner-scoped Family/Caregiver queries, GET lists, schema content/schedule slots | Read lists hoạt động; sign/PDF agreement lifecycle và lưu nội dung dài chưa kiểm chứng |
| Care tasks | DI graph, authenticated GET, DTO/schema limits | GET Family contracts **500** do Blob dependency; validation cho phép chuỗi dài hơn cột thật |
| Verification/files | Azure/Development avatar service, validation tests; Caregiver verification GET | Avatar có fallback Development riêng; private verification/evidence không có fallback tương đương và GET **500** |
| Subscription | API/policy/ownership source, application lock, SQL metadata, mock tests | New Flutter client đúng route; paid-plan metadata Unknown; Web controller route sai; enum history sai |
| Payment/finance | PayOS HMAC, Casso authorization, transaction rowversion/unique key, locks/pagination, unit tests | Có các biện pháp consistency ở source/model. Không tạo payment session, transfer, webhook, refund hoặc reconciliation thật |
| Notifications/communication | GET notifications/conversations, participant checks, SignalR attributes/group join/rate limiter | REST reads hoạt động; send/mark-read/broadcast realtime không thử để tránh gửi thông báo/nghiệp vụ |
| Reviews | Family/Caregiver read endpoints; DTO and owner query inspection | GET hoạt động; create/update/delete và booking eligibility edge cases chưa E2E |
| Blog/FAQ/categories | Correct public GET routes, moderator source/client, tests/UI build | Public GET hoạt động. Publishing/content moderation CRUD chưa thử ghi |
| Manager/Admin/Finance | Route/role metadata, ASP.NET Staff bindings, subscription policy tests | Có implementation thực; không có bằng chứng runtime cho mọi màn hình/quyền nội bộ |
| Recommendation | Service/embedding interface/config fallback source | Azure OpenAI có optional fallback; external semantic ranking và chi phí/network behavior NOT TESTED |
| Background services | DI and code paths, prior/current configuration, GET failures caused by same dependencies | OTP cleanup/subscription reminder/task workers tồn tại. Không tự khởi động lại để kích hoạt thêm ghi dữ liệu; cần readiness/observability tốt hơn |

### Middleware, validation và exception handling

`Program.cs` cấu hình CORS → authentication → authorization → rate limiter và controllers/SignalR. JWT middleware xác thực account active và kiểm tra một refresh-session record có `JwtId` tương ứng, mỗi request có thêm hai DB checks. Logout/rotation server hiệu lực được xác minh bằng request thật.

Không thấy một global exception-to-JSON handler riêng trong pipeline Backend được kiểm tra. Lỗi khởi tạo dependency xảy ra trước action `try/catch`, vì vậy trả 500 không theo envelope nghiệp vụ. Startup vẫn có thể lên vì worker bắt lỗi và factory Blob chỉ ném khi được resolve. `/health/db` không phải readiness check cho mọi module.

DTO có DataAnnotations và service validation trong nhiều module; không coi đó là đủ khi schema thật khác. Hai truy vấn raw được tìm thấy dùng `FromSqlInterpolated`/`ExecuteSqlInterpolated` với parameterization (role/subscription locks); không tìm thấy bằng chứng SQL injection từ các truy vấn này. Đây không phải chứng nhận an toàn tuyệt đối cho mọi input.

## 4. Frontend Assessment

Danh sách từng widget/view tại **[SCREEN_INVENTORY.md](audit/SCREEN_INVENTORY.md)**: 40 Flutter widget được nhận diện, 82 Razor view/partial/import. Danh sách có cả helper; import được từ `main.dart` không đồng nghĩa người dùng có route để truy cập.

### Flutter

| Nhóm màn hình | Tình trạng |
|---|---|
| Home/login/account trigger | Browser seed login PASS trong audit; homepage và account state hiện đúng |
| Register/verify/forgot/reset | Screen/client có thật; SMTP/OTP/password change thật NOT TESTED; không tạo account mới |
| Role selection/onboarding | Có `RoleSelectionScreen`, `SessionGate`, form nhiều bước và widget tests; actual login/root bỏ qua gate |
| Profile | Tồn tại song song `features/home` legacy service/screen và `features/profile` dùng ApiClient mới; nhiều form đã mock-test, update thật chưa thử |
| Caregiver discovery/jobs/blog/FAQ | Có route và API integration; public GET backend hoạt động, không chứng nhận mọi filter/detail/CTA |
| “Gói của tôi” | Dùng `SubscriptionScreen`; loading/error/history đã có test. Hai paid plans bị loại do metadata; enum expired có lỗi |
| PaymentResult | UI/session polling và state mapping có mock test; external return URL/provider/browser flow chưa E2E |
| Business account menus | Bookings/contracts/applications/reviews/contact… nhiều mục mở `ProfileDetailScreen` placeholder, không phải dữ liệu thật |
| Moderator | Blog/FAQ management có implementation; dashboard mặc định `SizedBox.expand()` trống |
| Legacy/unreachable | `MyPackagesScreen`, `ChooseRoleScreen` không ở import graph entry hiện tại; sáu file business screen 0 byte; conditional web Google button không bị coi là dead code |

Một số raw-http service ngoài `ApiClient` tự lấy token từ SessionStore nhưng không đi qua refresh/retry thống nhất; 401/timeout có thể được xử lý khác nhau, thậm chí thành empty/null. Chưa tuyên bố mọi module tiếp tục hoạt động sau 30 phút chỉ vì reload khôi phục được local user.

Ảnh browser audit (chỉ là tài khoản seed, không có token/password):

![Menu booking Flutter đang dẫn đến placeholder](audit/FLUTTER_BOOKING_PLACEHOLDER.jpg)

### ASP.NET Web

Public Home/Login/Caregivers/Blog/FAQ trả HTTP 200. Auth form anti-forgery, Family page và server logout đã smoke-test bằng HTTP với cookie session. Các POST controller được rà soát có `ValidateAntiForgeryToken`; role checks chủ yếu qua `RolePageController` và Backend token/policy.

Có views/controllers cho Family/Caregiver profile, care requests, applications/contact, booking, contracts, tasks, messages, notifications, reviews, moderator và staff. **View biên dịch thành công không chứng minh chức năng ghi đúng.** Subscription Web có route mismatch đã xác minh. Task/verification phụ thuộc Backend đang lỗi Blob.

### Web / Android / thiết bị thật

- Web: dùng `.run/main.dart.run.xml` hoặc Development profile với `--dart-define-from-file=.dart_tool/carenest-development.json`; API hiện tại là HTTP `localhost:5005/api`. Không đổi source URL trong audit.
- Emulator: fallback `10.0.2.2` chỉ có tác dụng nếu không có explicit `API_BASE_URL`. Dùng profile Web trên emulator vẫn bị override sang localhost của emulator.
- Thiết bị thật: cần host có thể truy cập từ thiết bị; localhost/10.0.2.2 không đại diện máy phát triển trên mọi thiết bị.
- Manifest chính cho cleartext toàn cục; release build đang dùng debug signing. Không thay đổi các cấu hình này trong audit; Android không có thiết bị để kiểm thử.

## 5. API Integration Matrix

**[API_INTEGRATION_MATRIX.md](audit/API_INTEGRATION_MATRIX.md)** chứa 305 dòng literal/template/call được kiểm kê, gồm biến thể và một số trùng lặp; **không phải 305 endpoint độc lập hoặc 305 test PASS**. JSON kèm vị trí, handler và DTO/query type ở mức reflection. **[BACKEND_ENDPOINT_INVENTORY.md](audit/BACKEND_ENDPOINT_INVENTORY.md)** liệt kê 217 endpoint và attribute policy; [OPENAPI.json](audit/OPENAPI.json) là snapshot runtime.

| Luồng | FE screen/service | API → handler | DTO/response/authorization đã kiểm tra | Kết quả thực tế |
|---|---|---|---|---|
| Login | LoginScreen → AuthService; MVC AuthController → CareNestApiClient | POST `/api/Auth/login` → AuthController.Login | Email/Password; `success/data/accessToken/refreshToken/user`; public login, session check trên API private | Seed login API + Flutter browser + Web HTTP PASS |
| Refresh | ApiClient; AuthSessionService | POST `/api/Auth/refresh` → RefreshTokenAsync | AccessToken + RefreshToken; replacement session envelope | Sequential rotation/replay/old token tests runtime PASS; concurrent race NOT TESTED |
| Logout | Flutter AuthService; MVC logout | POST `/api/Auth/logout` → LogoutAsync | RefreshToken; server revoke | Server/MVC PASS; Flutter không gọi endpoint, COUNT phiên còn 1 sau logout |
| Current profile | ProfileScreen/home ProfileService; ProfileCompleteness/ProfileEdit/new ProfileService | GET/PUT `/api/Profile`, GET completeness/elderly | Owner from JWT; update DTO/form fixtures reviewed | GET smoke PASS; PUT/elder writes NOT TESTED |
| Public profile | Caregiver detail/public-profile path | GET `/api/Profile/public/{userId}` → GetPublicProfileAsync | Anonymous + private DTO reuse | **FAIL privacy**, không lưu nội dung private |
| Onboarding | Family/Caregiver form, RoleSelection, SessionGate | `/api/Onboarding/*`, `/api/onboarding/family/*`, set-role | Role/step/skills/schedule payloads covered by mock fixtures | Service APIs present; main-entry navigation gap; real new-account E2E NOT TESTED |
| Discovery/favorites | CaregiverDiscoveryPage, FavoriteCaregiversScreen | `/api/caregivers`, favorites/me/toggle | List query/source authorization | GET smoke PASS; toggle/query combinations NOT TESTED |
| Care requests/apply | JobsPage → CareRequestService; Web CareRequests/Caregiver controllers | `/api/care-requests/*`, `/api/care-applications/*`, discovery | JWT role + request/query type inspected; ownership code sampled | Family list GET PASS; lifecycle writes NOT TESTED |
| Booking | Flutter menu; Web BookingsController | `/api/bookings/family`, caregiver, approved-applications, create/respond | Source Create/Update/Respond DTO; owner filters found | GET lists PASS; Flutter menu placeholder; mutations NOT TESTED |
| Contracts | Flutter menu; Web Bookings/contract views | `/api/contracts/*`, sign/download | Owner query filters and role attributes; schedule fields/schema | List GET PASS; sign/download lifecycle NOT TESTED |
| Care tasks | Web CareTasks; no complete Flutter management menu | `/api/care-tasks/*` → CareTaskService | DTO max 400/2000 vs smaller SQL columns; storage dependency | Authenticated read **500**; writes NOT TESTED |
| Verification/upload | Caregiver profile/verification APIs; Web moderator pages | `/api/caregiver-verifications/*`, `/api/moderation/verifications/*` | Private storage refs, MIME/size tests, role policy | Caregiver GET **500** Blob; uploads/approvals NOT TESTED |
| Subscription Flutter | SubscriptionScreen → SubscriptionService → ApiClient | `/api/subscriptions/context`, transaction-page, history | Token current user; role-specific plans/benefits; owner-scoped queries | Paths match; mock states PASS; plan metadata + status enum FAIL |
| Subscription Web | SubscriptionsController → two Web clients | root `plans`, `me`, `history`, etc. | Backend expects `/api/subscriptions/*`; payload type otherwise exists | **FAIL route mismatch**; public root plans 404 |
| Payment | PaymentResultScreen/Web payment views | create-payment/status/mark-transferred/webhooks | Model/HMAC/fake tests, rowversion/unique code and app locks | Provider/network/real money workflows NOT TESTED |
| Notifications/messages | Header CTA/menu; Web messages/notifications | `/api/notifications/*`, `/api/communication/*`, `/hubs/chat` | Participant checks, auth, send-message limiter | REST reads PASS; Flutter CTAs incomplete; realtime/send NOT TESTED |
| Reviews | Flutter menu; Web ReviewsController | `/api/reviews/*` | Family/Caregiver policies, owner-scoped reads | GET PASS; Flutter placeholder; CRUD NOT TESTED |
| Blog/FAQ | Flutter pages/moderator editor; Web views | `/api/Blog`, `/api/Faq/public`, management routes | Public vs moderator policy; DTO shape/source reviewed | Public API/Web GET PASS; publish/update/delete NOT TESTED |
| Staff/master data/reporting | ASP.NET Staff controller; no full Flutter staff portal | admin/manager/finance route families | Policy/route inventory; dynamic module path requires manual expansion | Build/static evidence only for most staff operations |

Các dòng static “MATCH” chỉ xác nhận route/method có thể đối chiếu, **không chứng nhận từng field DTO hay từng business rule**. Các conditional/dynamic paths ở Bookings/Staff/moderator actions được đánh dấu manual review, không tự động kết luận là route sai. API response anonymous khiến OpenAPI không mô tả đầy đủ nhiều envelope; phải giữ contract tests riêng.

## 6. Database Assessment

Bằng chứng: [EF_MODEL.json](audit/EF_MODEL.json), [DATABASE_METADATA.json](audit/DATABASE_METADATA.json), [SCHEMA_COMPARISON.json](audit/SCHEMA_COMPARISON.json), [DATABASE_AGGREGATES.json](audit/DATABASE_AGGREGATES.json).

- SQL có **50 bảng, 646 cột, 81 foreign key**; 46 entity EF không thiếu bảng/cột tương ứng trong metadata đã kiểm tra. Không thấy nullable mismatch ở các cột được so sánh.
- Bốn bảng ngoài EF: Permissions, RolePermissions, RoleConsolidationUserRoleBackup, UserAccountStatusHistories. Không tự coi bảng ngoài model là lỗi; có thể là hạ tầng/legacy/manual SQL.
- 81 FK được bật và trusted; kiểm tra duplicate active email và orphan UserRoles trả 0 nhóm/0 dòng. Đây không phải một scan nội dung mọi bảng hay chứng nhận dữ liệu hoàn hảo.
- **14 khác biệt cột có ý nghĩa**, gồm 13 cột SQL text ngắn hơn EF và ContractContent SQL max so với EF 4000. Chi tiết từng cột dưới đây. `rowversion`/`timestamp` là alias, đã loại khỏi danh sách lỗi.
- DTO task Title tối đa 400, Description/CompletionNote 2000, trong khi SQL có các giới hạn 200/1000: nguy cơ insert/update thất bại là có cơ sở. Không thử ghi chuỗi dài trên dữ liệu thật.
- ContractContent hiện dài tối đa 86 ký tự, 0 dòng vượt 4000; không tuyên bố có dữ liệu hợp đồng đang bị mất/truncate.
- 13 index EF không có key tương đương chính xác; 3 đã được index khác bao phủ prefix, còn **10 không có leading-key prefix tương ứng**. Chưa lấy execution plans/load để kết luận ảnh hưởng latency.
- Unique filtered indexes cho active email, phone, refresh token và gateway transaction code có thật. Transactions.RowVersion tồn tại; đây là bằng chứng schema, không phải thử nghiệm payment concurrency.
- Current model có PaymentProvider/RowVersion vắng ở migration snapshot; database hiện có cả hai, nhưng không có bảng `__EFMigrationsHistory`. Không chạy EF migration để “sửa” vì có thể gây xung đột baseline/schema.

| Bảng.cột | EF | SQL thật | Nullable EF/SQL |
|---|---|---|---|
| CareTaskEvidences.FileName | nvarchar(510) | nvarchar(255) | false/false |
| CareTaskEvidences.MimeType | nvarchar(200) | nvarchar(100) | false/false |
| CareTaskEvidences.StorageKey | nvarchar(1000) | nvarchar(500) | false/false |
| CareTaskEvidences.StorageProvider | nvarchar(100) | nvarchar(50) | false/false |
| CareTaskOccurrences.CompletionNote | nvarchar(2000) | nvarchar(1000) | true/true |
| CareTaskStatusHistories.ActionType | nvarchar(100) | nvarchar(50) | false/false |
| CareTaskStatusHistories.Note | nvarchar(2000) | nvarchar(1000) | true/true |
| CareTaskTemplates.Description | nvarchar(2000) | nvarchar(1000) | true/true |
| CareTaskTemplates.TimeZoneId | nvarchar(200) | nvarchar(100) | false/false |
| CareTaskTemplates.Title | nvarchar(400) | nvarchar(200) | false/false |
| Contracts.ContractContent | nvarchar(4000) | nvarchar(max) | false/false |
| CustomerSupportRequests.Category | nvarchar(100) | nvarchar(50) | false/false |
| CustomerSupportRequests.RelatedEntityType | nvarchar(100) | nvarchar(50) | true/true |
| CustomerSupportRequests.Subject | nvarchar(400) | nvarchar(200) | false/false |

## 7. Security Assessment

### Những kiểm soát có bằng chứng

JWT validate issuer/audience/signature/lifetime, account active và session record được bật. Runtime sequential refresh/replay/logout và các request sai vai trò đã cho kết quả đúng. Role-selection dùng repository lock; public role self-assignment không cho internal roles. Booking/contract repository có predicate user ownership; communication checks participant trước khi join/read/send. ASP.NET POST có anti-forgery trong các controller được kiểm kê; server-side session cookie là HttpOnly. Avatar Development tạo tên file GUID và kiểm tra đường dẫn khi xóa; private Blob functions dùng signed read links/validation khi được cấu hình.

### Những chặn/rủi ro

Ưu tiên tuyệt đối AUD-PRIV-01. Tiếp theo là password reset/change revocation, verification state và Flutter logout. Refresh/OTP concurrency chưa kiểm thử DB song song; không nhầm sequential replay PASS với atomicity PASS. SessionStore giữ refresh token trong SharedPreferences; không có bằng chứng XSS/device compromise trong audit, nhưng blast radius và thiết kế storage cần được xem xét.

REST CORS cho mọi origin trong mọi môi trường; điều này không tự vô hiệu bearer authentication. SignalR có allowlist riêng nhưng arbitrary Flutter dev port và Web port phải được đối chiếu khi triển khai realtime; không phát notification/message để thử. Per-message SignalR behavior sau logout/account ban chưa kiểm chứng. Login có account lockout và OTP có attempt limit, nhưng rate-limit policy nhìn thấy trong controllers chỉ áp dụng gửi message; chống spam email/unknown-user requests cần một review riêng trước public exposure.

Không tìm thấy JWT key/API secret được commit trong các appsettings **được Git theo dõi hiện tại** của phạm vi scan; file local/user secrets/environment không được đưa vào báo cáo. Không thực hiện forensic toàn Git history hoặc xác nhận deployment secret rotation. Connection-string values, credentials, cookies, access/refresh token và nội dung hồ sơ không được lưu trong các phụ lục audit.

NuGet phát hiện chain **MailKit → MimeKit 4.16.0 → System.Security.Cryptography.Pkcs 8.0.1**. Advisory [GHSA-846f-f764-76mx](https://github.com/advisories/GHSA-846f-f764-76mx) (High) và [GHSA-2fmv-rv2c-59x7](https://github.com/advisories/GHSA-2fmv-rv2c-59x7) (Moderate) liệt kê 8.0.1 là affected, 8.0.2 là bản vá cho nhánh 8.x. Chưa chứng minh CareNest có đường HTTP trực tiếp kích hoạt lỗi CMS này; không gửi payload tấn công và không tự nâng package.

## 8. Subscription Assessment

### Nguyên nhân paid plans không hiển thị

Database đang có hai gói active Basic/Premium. Features dùng dạng legacy chỉ chứa `contactLimit`/`featured`; thiếu `targetRole`, `code`, danh sách feature và benefits theo contract mới. `SubscriptionPlanMetadataHelper` không lấy được metadata vai trò hợp lệ, còn `inferTargetRole` không thể suy ra Family/Caregiver từ dữ liệu tên/mô tả đó. `getContext` lọc `Plans` theo vai trò hiện tại nên cả hai gói đều bị loại. Không nên bỏ bộ lọc role để “hiện lại gói”: điều đó làm sai quyền lợi/đối tượng mua.

### Phần đã có và phần thiếu

- Flutter dùng đúng service `/api/subscriptions`, access token và user identity từ Backend. Không gửi một user ID cố định.
- Current/default plan, benefits, history/pagination, retry và payment-result navigation có widget/service tests. Không coi mock checkout là chứng nhận cổng thanh toán thật.
- Backend status 0 là expired; Flutter history đang hiển thị unknown (regression audit FAIL). Live database có một record status 0.
- ASP.NET Web vẫn dùng root legacy paths, độc lập với vấn đề metadata. Cần xử lý cả route và dữ liệu cấu hình; sửa chỉ một bên chưa đủ.
- `getContext`/history/current có thể expire subscription/pending transactions theo service code. Audit tránh gọi những GET này chỉ để xem thử trạng thái; dùng metadata chỉ đọc, public plans và bằng chứng integration từ lượt trước. Không mua/hủy/gia hạn gói trong audit.
- App locks, transaction owner lookup, rowversion và gateway-code unique index hiện hữu. Real duplicate callbacks, provider outage/retry, concurrent purchases và reconciliation: NOT TESTED.

## 9. Bug & Risk Register

`CONFIRMED` nghĩa là có bằng chứng source/test/runtime ghi rõ bên dưới; không nhất thiết đã tái hiện bằng request ghi database. `RISK` là vấn đề thiết kế/cấu hình chưa được khai thác hoặc load-test. Mức độ là ưu tiên xử lý, không phải xác suất khai thác đã đo.

| Mã | Mức độ | Module | Phát hiện | Bằng chứng |
|---|---|---|---|---|
| AUD-PRIV-01 | CRITICAL | Public profile | Anonymous public profile exposes private elder-care data | CONFIRMED: runtime + regression FAIL |
| AUD-AUTH-01 | HIGH | Password reset/change | Password updates do not revoke issued sessions | CONFIRMED: regression FAIL |
| AUD-AUTH-02 | HIGH | Email verification/account status | Valid verification OTP can reactivate disabled or banned accounts | CONFIRMED: two regression cases FAIL |
| AUD-AUTH-03 | HIGH | Flutter logout | Flutter logout clears local storage but leaves server session active | CONFIRMED: source + runtime COUNT |
| AUD-RUN-01 | HIGH | Azure storage/DI/background tasks | Missing optional Development Blob configuration breaks read-only modules | CONFIRMED: two authenticated HTTP 500 |
| AUD-SUB-01 | HIGH | Subscription configuration | Both active paid plans map to Unknown target role | CONFIRMED: database read + source |
| AUD-WEB-01 | HIGH | ASP.NET Subscription integration | ASP.NET Subscription controller still uses root legacy API paths | CONFIRMED: source + runtime 404 |
| AUD-DB-01 | HIGH | EF/SQL schema | Fourteen column contracts differ between EF and live SQL | CONFIRMED: metadata; write failure NOT TESTED |
| AUD-FE-01 | HIGH | Flutter account/business navigation | Booking/contracts/reviews/contact/application account entries lead to placeholders | CONFIRMED: browser + source |
| AUD-FE-02 | HIGH | Flutter registration/onboarding navigation | Current login/root flow bypasses the existing role/onboarding gate | CONFIRMED: static trace; new-user E2E NOT TESTED |
| AUD-DEP-01 | HIGH | Backend dependencies | Transitive System.Security.Cryptography.Pkcs 8.0.1 has published advisories | CONFIRMED: NuGet advisory; exploitability NOT TESTED |
| AUD-SUB-02 | MEDIUM | Subscription enums | Expired status zero is shown as unknown in Flutter | CONFIRMED: Dart regression FAIL |
| AUD-DB-02 | MEDIUM | Migration/deployment reproducibility | Current EF model and migration snapshot diverge | CONFIRMED: metadata; clean provisioning NOT TESTED |
| AUD-AUTH-04 | MEDIUM | Refresh/OTP concurrency | Refresh token consumption has no visible atomic guard | RISK: source; concurrent DB test NOT TESTED |
| AUD-SEC-01 | MEDIUM | Client token storage | Long-lived credentials are stored in SharedPreferences | RISK: architecture; no token exfiltration attempted |
| AUD-SEC-02 | MEDIUM | CORS | REST CORS allows any origin in all environments | RISK: configuration; intended clients work |
| AUD-ENV-01 | MEDIUM | Web/Android configuration | Web-only IDE API define overrides Android emulator fallback | CONFIRMED: static configuration; Android NOT TESTED |
| AUD-TEST-01 | MEDIUM | Flutter test suite | Two existing widget tests fail in the full suite | CONFIRMED: baseline test run FAIL |
| AUD-PERF-01 | MEDIUM | SQL indexes/performance | Ten EF FK-index key prefixes are absent in SQL metadata | RISK: confirmed metadata; load test NOT TESTED |
| AUD-FE-03 | MEDIUM | Moderator Flutter dashboard | Moderator default dashboard has no content/data request | CONFIRMED: source |
| AUD-LINT-01 | LOW | Static analysis/code maintenance | Flutter analyze has 16 warnings and 16 infos | CONFIRMED: analyze exit 1 |
| AUD-LEGACY-01 | LOW | Duplicate Flutter clients/screens | Legacy Subscription client probes wrong roots and hides failures | CONFIRMED: source; legacy screen not active |
| AUD-DOC-01 | LOW | Documentation/test quality | README and empty test overstate/underdescribe actual system | CONFIRMED: source |
| AUD-ANDROID-02 | MEDIUM | Android release packaging | Android release uses debug signing and globally permits cleartext | CONFIRMED: configuration; APK/release NOT TESTED |

### AUD-PRIV-01 — CRITICAL — Anonymous public profile exposes private elder-care data

- **Trạng thái:** CONFIRMED: runtime + regression FAIL
- **Module:** Public profile
- **Vị trí:** `Backend/CareNest_API/Services/ProfileService.cs:53`
- **Bằng chứng:** PUBLIC_PROFILE_PRIVACY_CHECK.json: anonymous HTTP 200 includes email, dateOfBirth, elders and private care-field names; no private values retained. AuditPublicProfilePrivacyTests fails. ProfileController.cs has AllowAnonymous on public/{userId}.
- **Cách tái hiện:** Use only a seed account ID: GET /api/Profile/public/<seed-family-id> without Authorization. Inspect field presence, not actual private contents.
- **Ảnh hưởng:** Anyone knowing a profile user ID can receive private family/elder care data. No access to non-test profiles was attempted.
- **Hướng xử lý:** Use a dedicated public DTO with an explicit field whitelist; restrict family/elder details to owner or an explicitly authorized relationship. Add anonymous/other-user/owner tests before reopening the endpoint.

### AUD-AUTH-01 — HIGH — Password updates do not revoke issued sessions

- **Trạng thái:** CONFIRMED: regression FAIL
- **Module:** Password reset/change
- **Vị trí:** `Backend/CareNest_API/Services/AuthService.cs:455`
- **Bằng chứng:** UpdatePasswordAsync saves PasswordHash only. Both ChangePasswordAsync and ResetPasswordAsync call it. PasswordResetMustRevokePreviouslyIssuedSessions fails (0 revocations).
- **Cách tái hiện:** Run AuditAuthenticationRegressionTests; all repositories/OTP/user data are in memory. No real password was changed.
- **Ảnh hưởng:** Previously issued refresh/access sessions can remain usable after a password reset or change.
- **Hướng xử lý:** Update the password and revoke relevant sessions atomically; cover both change-password and reset-password with real JWT middleware integration tests.

### AUD-AUTH-02 — HIGH — Valid verification OTP can reactivate disabled or banned accounts

- **Trạng thái:** CONFIRMED: two regression cases FAIL
- **Module:** Email verification/account status
- **Vị trí:** `Backend/CareNest_API/Services/AuthService.cs:269`
- **Bằng chứng:** The method accepts a validated OTP and unconditionally sets Status=Active. In-memory cases status 2 and 4 become 1.
- **Cách tái hiện:** Model a pending OTP issued before an administrative ban/deactivation, then verify it. Run the two audit theory cases; no real OTP/email used.
- **Ảnh hưởng:** Administrative account restrictions can be undone while a previously issued verification OTP remains valid.
- **Hướng xử lý:** Require an allowed pending verification state and OTP ownership; do not transition banned/inactive accounts through public email verification.

### AUD-AUTH-03 — HIGH — Flutter logout clears local storage but leaves server session active

- **Trạng thái:** CONFIRMED: source + runtime COUNT
- **Module:** Flutter logout
- **Vị trí:** `Mobile/carenestapp/lib/features/auth/data/auth_service.dart:18`
- **Bằng chứng:** FLUTTER_LOGOUT_CHECK.json: active seed server sessions 1 before and 1 after UI logout; UI is logged out. Backend API logout separately correctly revokes sessions.
- **Cách tái hiện:** Log in with a seed account, count active seed sessions using read-only SQL, click Flutter logout, count again. No token values read.
- **Ảnh hưởng:** A copied token/session is not revoked by Flutter logout. The local UI state gives stronger assurance than the server state.
- **Hướng xử lý:** Call the existing Backend logout endpoint with the current refresh token and then clear local state; handle network failure explicitly. Audit sessions were subsequently revoked through normal Auth API.

### AUD-RUN-01 — HIGH — Missing optional Development Blob configuration breaks read-only modules

- **Trạng thái:** CONFIRMED: two authenticated HTTP 500
- **Module:** Azure storage/DI/background tasks
- **Vị trí:** `Backend/CareNest_API/Program.cs:32`
- **Bằng chứng:** RUNTIME_API_RESULTS.json: Family GET /api/care-tasks/family/contracts and Caregiver GET /api/caregiver-verifications/me return 500 with Azure configuration error. CareTaskService eagerly depends on storage; hosted task services resolve the same graph.
- **Cách tái hiện:** With current Development settings, use existing seed roles to GET those endpoints. No upload or task change is needed.
- **Ảnh hưởng:** Care-task and verification reads fail even when no file is uploaded; related background workers repeatedly log errors. Database health 200 does not reflect this readiness failure.
- **Hướng xử lý:** Provide valid private test storage or separate storage-dependent operations behind an explicit unavailable capability; add startup/readiness checks and read-endpoint DI tests. Do not use publicly readable fake storage for private evidence.

### AUD-SUB-01 — HIGH — Both active paid plans map to Unknown target role

- **Trạng thái:** CONFIRMED: database read + source
- **Module:** Subscription configuration
- **Vị trí:** `Backend/CareNest_API/Services/SubscriptionService.cs:64`
- **Bằng chứng:** DATABASE_METADATA.json contains two active plans with legacy contactLimit/featured-only Features. Neither has targetRole/code/structured benefits; names and descriptions do not resolve Family/Caregiver. Filtering excludes both.
- **Cách tái hiện:** Read active SubscriptionPlans metadata and follow mapPlan -> inferTargetRole -> getContext role filter. No plan data was edited.
- **Ảnh hưởng:** Paid plans do not appear for either supported public role; the UI configuration warning is accurate, not a network failure.
- **Hướng xử lý:** Prepare and review explicit per-role plan metadata through existing management paths or an approved data correction; keep existing subscription/transaction associations intact.

### AUD-WEB-01 — HIGH — ASP.NET Subscription controller still uses root legacy API paths

- **Trạng thái:** CONFIRMED: source + runtime 404
- **Module:** ASP.NET Subscription integration
- **Vị trí:** `UI/CareNest_Web/Controllers/SubscriptionsController.cs:13`
- **Bằng chứng:** Controller sends plans, me, history, transactions, create-payment, payment-status/{id}, mark-transferred/{id} to API root. Actual routes are /api/subscriptions/*. WEB_SUBSCRIPTION_ROUTE_CHECK.json confirms root /plans 404; frontend page itself returns 200.
- **Cách tái hiện:** GET /Subscriptions and compare its server-side paths to SubscriptionController routes/OpenAPI. Do not call payment POSTs.
- **Ảnh hưởng:** ASP.NET plan/current/history/payment flows cannot reach their intended endpoints. Empty 404 body may produce an empty error message in CareNestApiClient.
- **Hướng xử lý:** Update the Web controller paths to existing /api/subscriptions endpoints, ensure non-success empty responses have a useful message, and test both read and mocked payment navigation.

### AUD-DB-01 — HIGH — Fourteen column contracts differ between EF and live SQL

- **Trạng thái:** CONFIRMED: metadata; write failure NOT TESTED
- **Module:** EF/SQL schema
- **Vị trí:** `Backend/CareNest_API/Data/CareNestDbContext.cs:261`
- **Bằng chứng:** SCHEMA_COMPARISON.json: 13 SQL text lengths are smaller than EF, including task Title 200 vs EF/DTO 400 and CompletionNote 1000 vs EF/DTO 2000; Contracts.ContractContent is SQL max vs EF 4000. rowversion/timestamp alias excluded.
- **Cách tái hiện:** Compare EF metadata exported without connection to sys.columns metadata. Values at larger DTO limits were not written to the database.
- **Ảnh hưởng:** Requests accepted by validation may fail at persistence or be constrained inconsistently. Existing sample contracts are short; no current truncation was claimed.
- **Hướng xử lý:** Agree on canonical schema/DTO lengths, back up and review an explicit migration/data plan, then test boundary writes in an isolated database. Do not run migrations against this database during audit.

### AUD-FE-01 — HIGH — Booking/contracts/reviews/contact/application account entries lead to placeholders

- **Trạng thái:** CONFIRMED: browser + source
- **Module:** Flutter account/business navigation
- **Vị trí:** `Mobile/carenestapp/lib/features/home/presentation/account_screens.dart:185`
- **Bằng chứng:** Browser audit: Lịch sử thuê người chăm sóc opens ProfileDetailScreen with Màn hình ... rather than bookings. Six associated screen files are zero bytes; shared menu default routes to a construction placeholder. Screenshot: FLUTTER_BOOKING_PLACEHOLDER.jpg.
- **Cách tái hiện:** Log in as seed Family/Caregiver, open account menu and a non-profile/non-subscription business item. Read only.
- **Ảnh hưởng:** Important business flows are not operable through these Flutter menus although Backend/ASP.NET counterparts exist.
- **Hướng xử lý:** Wire existing usable pages/services where present; implement missing Flutter pages in a later scoped task. Do not label these modules complete from API existence alone.

### AUD-FE-02 — HIGH — Current login/root flow bypasses the existing role/onboarding gate

- **Trạng thái:** CONFIRMED: static trace; new-user E2E NOT TESTED
- **Module:** Flutter registration/onboarding navigation
- **Vị trí:** `Mobile/carenestapp/lib/features/auth/presentation/auth_navigation.dart:13`
- **Bằng chứng:** Login navigates to / for every non-moderator user. main.dart restores user and builds HomePage without SessionGate. Existing SessionGate selects role/onboarding, but only older profile flows invoke it. Account menu treats non-caregiver as Family.
- **Cách tái hiện:** Trace login -> navigateAfterAuthentication -> _SessionEntry -> HomePage. No new account or real OTP was created.
- **Ảnh hưởng:** An unassigned/incomplete account can reach the home UI without the intended role-selection/resume flow; onboarding completion is not established by existing isolated gate tests.
- **Hướng xử lý:** Integrate the existing gate into the actual entry/return routes with tests for roleless, incomplete Family/Caregiver, moderator and internal users. Keep Backend authorization unchanged.

### AUD-DEP-01 — HIGH — Transitive System.Security.Cryptography.Pkcs 8.0.1 has published advisories

- **Trạng thái:** CONFIRMED: NuGet advisory; exploitability NOT TESTED
- **Module:** Backend dependencies
- **Vị trí:** `Backend/CareNest_API/CareNest_API.csproj:22`
- **Bằng chứng:** NuGet vulnerable scan reports Pkcs 8.0.1 with High GHSA-846f-f764-76mx and Moderate GHSA-2fmv-rv2c-59x7. Advisory package fix for 8.x is 8.0.2. See carenest-audit-nuget-backend.json.
- **Cách tái hiện:** Run dotnet list Backend/CareNest_API/CareNest_API.csproj package --vulnerable --include-transitive --format json. No malicious CMS payload was sent.
- **Ảnh hưởng:** Affected cryptographic dependency is present; network-reachable triggering path in CareNest has not been demonstrated.
- **Hướng xử lý:** Review a compatible patched dependency/parent-package update and regression-test mail/certificate handling. Do not silently upgrade during audit.

### AUD-SUB-02 — MEDIUM — Expired status zero is shown as unknown in Flutter

- **Trạng thái:** CONFIRMED: Dart regression FAIL
- **Module:** Subscription enums
- **Vị trí:** `Mobile/carenestapp/lib/features/subscription/models/subscription_models.dart:154`
- **Bằng chứng:** Backend Inactive=0 means expired; Flutter maps 3 to expired and lets 0 fall through. audit_subscription_status_test.dart fails: expected Hết hạn, got Chưa xác định. Live data contains status 0.
- **Cách tái hiện:** Run the new audit subscription status test using a minimal in-memory plan/subscription.
- **Ảnh hưởng:** Historical subscription status is misleading even when the response is valid.
- **Hướng xử lý:** Align Flutter mapping with Backend enum and explicitly test every supported status and the unknown fallback.

### AUD-DB-02 — MEDIUM — Current EF model and migration snapshot diverge

- **Trạng thái:** CONFIRMED: metadata; clean provisioning NOT TESTED
- **Module:** Migration/deployment reproducibility
- **Vị trí:** `Backend/CareNest_API/Data/CareNestDbContext.cs:1024`
- **Bằng chứng:** Current model has Transactions.PaymentProvider and RowVersion absent from snapshot. Both columns exist in the inspected SQL database; no __EFMigrationsHistory table was found. Manual SQL patches are present.
- **Cách tái hiện:** Compare EF_MODEL.json Current vs Snapshot and DATABASE_METADATA.json migration-history table presence.
- **Ảnh hưởng:** A fresh setup or future migration may not reproduce the current database; this is not evidence those two columns are missing now.
- **Hướng xử lý:** Document and test a canonical baseline plus ordered SQL/migration strategy in a disposable database before applying any change to current data.

### AUD-AUTH-04 — MEDIUM — Refresh token consumption has no visible atomic guard

- **Trạng thái:** RISK: source; concurrent DB test NOT TESTED
- **Module:** Refresh/OTP concurrency
- **Vị trí:** `Backend/CareNest_API/Services/AuthService.cs:151`
- **Bằng chứng:** Refresh reads IsUsed, later sets it and creates a replacement; RefreshToken has no concurrency token or atomic conditional consume. Sequential replay is correctly rejected in runtime tests. OTP validation likewise uses read/update without an explicit lock.
- **Cách tái hiện:** Review two independent requests/DbContexts at the read-before-save boundary; no concurrent replay/stress was run.
- **Ảnh hưởng:** A race could issue multiple replacement sessions or consume a code twice; not presented as a reproduced SQL exploit.
- **Hướng xử lý:** Add an atomic consume/transaction/concurrency mechanism and a real-database parallel regression test.

### AUD-SEC-01 — MEDIUM — Long-lived credentials are stored in SharedPreferences

- **Trạng thái:** RISK: architecture; no token exfiltration attempted
- **Module:** Client token storage
- **Vị trí:** `Mobile/carenestapp/lib/core/network/session_store.dart:25`
- **Bằng chứng:** auth_session stores access and refresh token plus user data. Web preferences are browser-accessible storage; Android uses ordinary preferences. No XSS exploit or device compromise was tested.
- **Cách tái hiện:** Inspect SessionStore.save/read and platform-specific shared_preferences behavior. Do not print stored credentials.
- **Ảnh hưởng:** A script execution/device-storage compromise could expose refresh credentials; logout revocation gap amplifies this risk.
- **Hướng xử lý:** Choose a documented platform-specific storage/session strategy, restrict token lifetime and ensure server revocation; harden CSP/output handling and test the chosen design.

### AUD-SEC-02 — MEDIUM — REST CORS allows any origin in all environments

- **Trạng thái:** RISK: configuration; intended clients work
- **Module:** CORS
- **Vị trí:** `Backend/CareNest_API/Program.cs:312`
- **Bằng chứng:** RestApi policy permits any origin/method/header without an environment-specific allowlist; bearer authentication remains enabled. SignalR has a separate origin allowlist.
- **Cách tái hiện:** Inspect policy registration/middleware. No cross-origin attack or production traffic test was performed.
- **Ảnh hưởng:** Broader browser access surface than required. This does not bypass bearer token validation by itself.
- **Hướng xử lý:** Define intended per-environment origins and test REST/SignalR preflights. Do not weaken auth or disable browser security.

### AUD-ENV-01 — MEDIUM — Web-only IDE API define overrides Android emulator fallback

- **Trạng thái:** CONFIRMED: static configuration; Android NOT TESTED
- **Module:** Web/Android configuration
- **Vị trí:** `Mobile/carenestapp/.run/main.dart.run.xml:3`
- **Bằng chứng:** main.dart run configuration supplies API_BASE_URL=http://localhost:5005/api through generated JSON. ApiConfig returns any explicit define before its Android 10.0.2.2 fallback. No Android device/emulator is connected.
- **Cách tái hiện:** Select an Android device with the same main.dart run configuration: the explicit localhost define still takes precedence. Actual device execution not performed.
- **Ảnh hưởng:** The successful Web configuration is not evidence of Android connectivity; localhost points to the emulator/device itself.
- **Hướng xử lý:** Provide separate platform run configurations; generate emulator host URL from the same Backend profile and use a reachable host address for a real device. Review release cleartext/debug signing separately.

### AUD-TEST-01 — MEDIUM — Two existing widget tests fail in the full suite

- **Trạng thái:** CONFIRMED: baseline test run FAIL
- **Module:** Flutter test suite
- **Vị trí:** `Mobile/carenestapp/test/widget_test.dart:10`
- **Bằng chứng:** Baseline full suite: 87 pass / 2 fail. Login render test pumpAndSettle times out; moderator test expects Quản lý bài viết while UI uses Quản lý blog and also reports Ahem-font layout overflows.
- **Cách tái hiện:** Run flutter test --no-pub --dart-define-from-file=.dart_tool/carenest-development.json before adding the audit enum test.
- **Ảnh hưởng:** Selective 42-test PASS did not establish full-suite health. Test assumptions/fixtures need review; font-only overflow is not asserted as a proven production layout failure.
- **Hướng xử lý:** Update tests only after confirming intended route/UI behavior; inject preferences/network/font fixtures and keep meaningful navigation assertions.

### AUD-PERF-01 — MEDIUM — Ten EF FK-index key prefixes are absent in SQL metadata

- **Trạng thái:** RISK: confirmed metadata; load test NOT TESTED
- **Module:** SQL indexes/performance
- **Vị trí:** `Backend/CareNest_API/Data/CareNestDbContext.cs:111`
- **Bằng chứng:** 13 EF indexes have no exact key equivalent; 3 have prefix coverage in other indexes, leaving 10 without a matching leading prefix, mainly task audit-user FKs. JWT middleware also does two DB checks per authenticated API request.
- **Cách tái hiện:** Inspect SCHEMA_COMPARISON.json and current index key order. No load/stress or execution-plan collection was performed.
- **Ảnh hưởng:** Potential scans/degradation as history grows; severity does not claim current latency failure.
- **Hướng xử lý:** Measure real query plans/row counts and add only justified indexes through an approved migration; do not duplicate existing prefix-covered indexes.

### AUD-FE-03 — MEDIUM — Moderator default dashboard has no content/data request

- **Trạng thái:** CONFIRMED: source
- **Module:** Moderator Flutter dashboard
- **Vị trí:** `Mobile/carenestapp/lib/features/moderator/presentation/moderator_shell.dart:33`
- **Bằng chứng:** The default dashboard maps to an empty widget; blog and FAQ management are implemented separately. Backend /moderator/dashboard exists.
- **Cách tái hiện:** Sign in as a moderator or inspect the default _page switch; no moderation action needed.
- **Ảnh hưởng:** A dashboard title/sidebar can appear while no overview is implemented.
- **Hướng xử lý:** Connect a scoped dashboard implementation to the existing endpoint or explicitly mark the section unavailable until ready.

### AUD-LINT-01 — LOW — Flutter analyze has 16 warnings and 16 infos

- **Trạng thái:** CONFIRMED: analyze exit 1
- **Module:** Static analysis/code maintenance
- **Vị trí:** `Mobile/carenestapp/lib/features/home/presentation/home_page.dart:1`
- **Bằng chứng:** Whole-project analysis reports 32 issues: unused imports/elements/parameters and deprecated/style uses; zero analyzer errors. Output summary is in ANALYZE_SUMMARY.json.
- **Cách tái hiện:** Run flutter analyze --no-pub.
- **Ảnh hưởng:** Build can pass while quality gate fails; dead parallel menu/helper implementations increase ambiguity.
- **Hướng xử lý:** Remove or reconcile unused code in a dedicated change; address deprecated controls and make CI severity policy explicit.

### AUD-LEGACY-01 — LOW — Legacy Subscription client probes wrong roots and hides failures

- **Trạng thái:** CONFIRMED: source; legacy screen not active
- **Module:** Duplicate Flutter clients/screens
- **Vị trí:** `Mobile/carenestapp/lib/features/home/data/profile_service.dart:546`
- **Bằng chứng:** Legacy client probes /plans, /me, /transactions then falls back to /api/subscriptions; catch handlers return empty/null. MyPackagesScreen is no longer reachable from active menus. Separate profile services use different refresh/error behavior.
- **Cách tái hiện:** Inspect API_INTEGRATION_MATRIX unresolved legacy rows and current menu destinations.
- **Ảnh hưởng:** Unnecessary 404s if legacy code is reused; empty UI can be confused with a confirmed no-data state.
- **Hướng xử lý:** Consolidate ownership of client contracts in a later scoped cleanup after navigation/API coverage; do not delete user code during audit.

### AUD-DOC-01 — LOW — README and empty test overstate/underdescribe actual system

- **Trạng thái:** CONFIRMED: source
- **Module:** Documentation/test quality
- **Vị trí:** `README.md:10`
- **Bằng chứng:** Root README still says Mobile is to be developed; Mobile README is Flutter boilerplate. UnitTest1.Test1 has an empty body. No repository E2E/real-DB automated test harness was found.
- **Cách tái hiện:** Read repository READMEs and Backend/CareNest_API.Tests/UnitTest1.cs.
- **Ảnh hưởng:** New developers cannot reliably infer implemented modules, provisioning or test confidence from documentation/test count alone.
- **Hướng xử lý:** Replace boilerplate with environment/setup/module-state instructions and remove or replace tautological tests after this audit.

### AUD-ANDROID-02 — MEDIUM — Android release uses debug signing and globally permits cleartext

- **Trạng thái:** CONFIRMED: configuration; APK/release NOT TESTED
- **Module:** Android release packaging
- **Vị trí:** `Mobile/carenestapp/android/app/build.gradle.kts:36`, `Mobile/carenestapp/android/app/src/main/AndroidManifest.xml:7`
- **Bằng chứng:** Release build type selects the debug signing config. Main manifest has usesCleartextTraffic=true, not only a Development manifest override. No release APK was built or distributed.
- **Cách tái hiện:** Inspect the release signing block and manifest; no device interaction or deployment required.
- **Ảnh hưởng:** Current Android configuration is a development baseline, not a production release configuration.
- **Hướng xử lý:** Prepare private release signing outside Git and restrict cleartext allowances to approved Development targets before an Android release.


## 10. Recommended Fix Order

1. **P0 — Public profile privacy:** thống nhất public/private DTO và chặn private elder data ở Backend; thêm anonymous/other-user/owner tests. Không chỉ ẩn field ở Flutter. Chủ dự án quyết định biện pháp hạn chế tiếp cận endpoint/môi trường thật; audit không tự deploy/chỉnh quyền.
2. **P1 — Session/account security:** thu hồi phiên khi reset/change password, chặn verify email kích hoạt banned/inactive, nối Flutter logout với server. Sau đó xử lý refresh/OTP atomicity bằng integration test SQL riêng.
3. **P1 — Dependency advisory:** chọn bản vá tương thích cho Pkcs/parent dependency, chạy lại mail/crypto tests và vulnerability scan; không cập nhật mù toàn bộ package.
4. **P1 — Runtime dependencies/readiness:** thiết lập private test storage hoặc capability unavailable có kiểm soát; bảo đảm read endpoints không crash do dependency upload chưa cấu hình; kiểm tra background jobs mà không spam dữ liệu/thông báo.
5. **P1 — Schema baseline và boundary validation:** rà soát 14 column contracts, snapshot/manual patches, backup và kế hoạch migrate có review. Chỉ thử ghi ở database disposable trước; không sửa trực tiếp database này.
6. **P1 — Subscription contract:** sửa đường dẫn Web theo API hiện có; lập kế hoạch metadata Family/Caregiver bảo toàn dữ liệu cũ; đồng bộ enum status. Kiểm tra paid/free/history/role boundaries trước khi thử gateway.
7. **P2 — Actual Flutter entry và business navigation:** nối SessionGate hoặc flow tương đương vào entry thực; phân loại rõ placeholder; hoàn thiện các luồng booking/contracts/verification/reviews trong nhiệm vụ riêng sau khi security/data gates đạt.
8. **P2 — Quality gates:** sửa hai baseline widget test dựa trên UI/route được chấp nhận; duy trì các regression audit cho đến khi lỗi thực sự được sửa; thêm HTTP-host + real-SQL isolated tests, không thay chúng bằng thêm mock count.
9. **P2/P3 — Environment/performance/docs:** tách Web/emulator/device config, release signing/cleartext, CORS/storage strategy; lấy query plans để chọn index; cập nhật README/module matrix và loại test rỗng.

Không có thứ tự nào ở trên là ủy quyền chạy migration, sửa dữ liệu hay deploy: các thay đổi đó cần nhiệm vụ được duyệt và bằng chứng rollback/validation riêng.

## 11. Release Readiness

### **NOT READY**

Điều kiện tối thiểu để đổi sang **READY WITH BLOCKERS**:

- CRITICAL public-profile exposure được sửa và regression privacy PASS.
- Password/session/account-state regressions PASS; Backend và Flutter logout cùng đáp ứng contract thu hồi phiên.
- Không còn API GET cốt lõi crash do DI; readiness phản ánh cấu hình external services.
- Có schema/provisioning baseline được kiểm thử, không áp migration dựa trên snapshot lệch mà thiếu review.
- Subscription paid plans/role mapping và Web route được xử lý, enum thống nhất.
- Full test suite và static-analysis policy có kết quả rõ; không bỏ qua failure để đạt màu xanh.
- Một phạm vi chức năng chấp nhận được được chủ dự án xác định; những Flutter menu placeholder được hoàn thiện hoặc được loại khỏi tuyên bố sẵn sàng.

**READY FOR FURTHER DEVELOPMENT** chỉ phù hợp sau khi các chặn trên được giải quyết và có môi trường test dữ liệu disposable cho các luồng ghi. Có thể tiếp tục các nhiệm vụ sửa lỗi/audit-isolated tests ngay; không nên xếp thêm feature mới lên giả định rằng toàn bộ hệ thống đã ổn định.

## 12. Limitations

- Đây là audit theo inventory toàn repo và review sâu theo rủi ro, không phải chứng nhận mọi nhánh business rule của mọi service. DTO/property mapping ở tất cả conditional/dynamic requests chưa được kiểm thử field-by-field.
- Chỉ môi trường Development local, không có truy cập/đánh giá Production, infrastructure, backup recovery, disaster recovery hoặc secret rotation thực tế.
- Backend process có sẵn được tái sử dụng; không cold-start/restart host trong audit vì hosted jobs có thể ghi dữ liệu. Source và runtime OpenAPI đã được đối chiếu, không bảo đảm mọi loaded component đã được redeploy từ build mới.
- SQL kiểm tra metadata/aggregates/seed-only privacy/session count, không dump toàn bộ data, không chạy migration, không dò nội dung người dùng thật. Không có snapshot isolation toàn database nên background activity của host có sẵn có thể làm số đếm thay đổi theo thời gian.
- Không stress test, SQL concurrency attack, XSS exploit, forged JWT, malicious file/CMS payload, penetration test hay đo latency dưới tải.
- Không thực hiện thanh toán, webhook ngoài, refund, booking lifecycle, ký hợp đồng, sửa hồ sơ/review, upload tài liệu y tế, gửi email/OTP/notification thật.
- Không Android emulator/device, Android build/release, iOS build hoặc Wasm browser execution. Không đánh đồng Web localhost với host của thiết bị.
- Sequential auth API smoke và browser login không chứng minh refresh race, password-reset revocation hay retention của tất cả raw clients; các regression bổ sung cho thấy chính bộ test baseline đã bỏ sót lỗi.
- Ba probe URL sai trong giai đoạn khám phá audit được lưu riêng và loại khỏi kết luận route của ứng dụng. Các 404 được xác nhận trong register đến từ path thật trong source Web/legacy client.
- Không đưa password, token, cookie, connection string hoặc private profile content vào report/evidence. Ảnh và privacy probe chỉ dùng tài khoản seed được tài liệu xác định là test.

### Phụ lục và tái kiểm tra

- [Bug/risk JSON](audit/BUG_RISK_REGISTER.json), [API matrix](audit/API_INTEGRATION_MATRIX.md), [screen/view inventory](audit/SCREEN_INVENTORY.md), [controller endpoints](audit/BACKEND_ENDPOINT_INVENTORY.md).
- [Runtime API results](audit/RUNTIME_API_RESULTS.json), [Web public pages](audit/RUNTIME_WEB_RESULTS.json), [Web auth](audit/WEB_AUTH_RESULTS.json), [Web Subscription path check](audit/WEB_SUBSCRIPTION_ROUTE_CHECK.json).
- [Public profile presence-only check](audit/PUBLIC_PROFILE_PRIVACY_CHECK.json), [Flutter logout count-only check](audit/FLUTTER_LOGOUT_CHECK.json), [Flutter E2E summary](audit/FLUTTER_E2E_RESULTS.json).
- [EF model/snapshot](audit/EF_MODEL.json), [SQL metadata](audit/DATABASE_METADATA.json), [schema comparison](audit/SCHEMA_COMPARISON.json), [aggregate checks](audit/DATABASE_AGGREGATES.json).
- [Analyzer counts](audit/ANALYZE_SUMMARY.json), [Backend test counts](audit/BACKEND_TEST_COUNTS.json), [NuGet Backend](audit/carenest-audit-nuget-backend.json), [NuGet Web](audit/carenest-audit-nuget-web.json), [tracked config presence-only scan](audit/TRACKED_CONFIGURATION_CHECK.json).
- [Source preservation](audit/SOURCE_PRESERVATION.json). Các file hash dùng để đối chiếu, không chứa nội dung source/config.

Lệnh chạy lại từ thư mục gốc trên Windows (các test audit sẽ còn FAIL cho đến khi lỗi được sửa):

```powershell
dotnet restore Backend/CareNest_BackEnd.sln
dotnet build Backend/CareNest_BackEnd.sln --no-restore
dotnet test Backend/CareNest_API.Tests/CareNest_API.Tests.csproj --no-restore
dotnet restore UI/CareNest_Web.sln
dotnet build UI/CareNest_Web.sln --no-restore

# Chỉ tạo lại file URL local nếu đã flutter clean hoặc đổi profile Backend:
powershell -ExecutionPolicy Bypass -File .\scripts\run-development.ps1 -Target Configure
Set-Location .\Mobile\carenestapp
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --dart-define-from-file=.dart_tool/carenest-development.json
flutter build web --no-pub --dart-define-from-file=.dart_tool/carenest-development.json
```

Không chạy `database update`, SQL patch hoặc seed scripts như một phần lệnh audit này.
