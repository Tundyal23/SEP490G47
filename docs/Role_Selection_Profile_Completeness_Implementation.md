# Triển khai chọn vai trò và độ hoàn thiện hồ sơ

Ngày: 21/10/2026. Thư mục gốc: `D:\New folder (2)\SEP490G`.

## A. Kiến trúc

Giữ ASP.NET Core 8, EF Core SQL Server, Controller → Service → Repository. Flutter giữ StatefulWidget/setState, Navigator, package http, shared_preferences, theme CareNest và font Lato. Không thêm package, role, bảng hoặc migration.

Đối chiếu các bản SRS trong docs theo tên use case. Khi chưa chọn role, backend tiếp tục dùng danh sách roles rỗng; không thêm role Unassigned.

## B. Chọn vai trò

RoleSelectionScreen hiển thị hai thẻ Family/Caregiver, chỉ chọn một thẻ, kiểm tra lựa chọn, khóa nút khi đang gửi, và hiển thị lỗi máy chủ. Dùng POST /api/Auth/set-role hiện có. Chỉ chuyển màn sau khi lưu credentials trả về thành công.

AuthService chuẩn hóa role, chỉ nhận hai role công khai, yêu cầu email đã xác thực và tài khoản đang hoạt động, chặn role nội bộ, dữ liệu nhiều role bất thường và việc đổi role đã chọn. Gửi lại cùng role được xử lý idempotent về dữ liệu phân quyền, đồng thời cấp credentials mới.

UserRepository mở transaction và đọc Users bằng UPDLOCK/HOLDLOCK theo user ID trước khi kiểm tra role. Transaction bao gồm gán role, tạo refresh token và tạo profile mặc định nếu chưa có. Khóa tài khoản giúp tuần tự hóa các request chọn vai trò chạy đồng thời. Đây là SQL dành cho SQL Server hiện có, không phải SQL ghép chuỗi; user ID được parameterize.

SessionGate kiểm tra profile và onboarding từ backend sau đăng nhập hoặc mở lại app. Không có role → chọn role; có role và onboarding chưa đủ → màn thiết lập đúng vai trò; đủ onboarding → WelcomeScreen hiện có. WelcomeScreen có nút mở độ hoàn thiện hồ sơ và đăng xuất. Tài khoản nội bộ không được đưa vào onboarding công khai.

SessionStore đọc được các key cũ, rồi lưu phiên mới vào một entry auth_session để tránh ghép access token mới với refresh token cũ. ApiClient gắn Bearer token, refresh một lần khi gặp 401, chia sẻ refresh giữa các request đồng thời, retry request, và xóa phiên khi refresh bị từ chối. Lỗi mạng không tự xóa phiên. Không ghi token vào log.

## C. Độ hoàn thiện hồ sơ

GET /api/Profile/completeness chỉ dùng ID từ authenticated principal qua ProfileController. Response theo envelope hiện có, data gồm profile, role, percentage, isComplete và sections. Mỗi section gồm key, title, weight, missingFields, isComplete.

Chính sách được đề xuất trong kế hoạch và triển khai sau yêu cầu bắt đầu:

| Nhóm | Trọng số | Điều kiện |
|---|---:|---|
| Thông tin cá nhân | 30 | Họ, tên, email; điện thoại Việt Nam 10 chữ số; DOB đủ 18 tuổi; giới tính hợp lệ |
| Địa chỉ | 30 | City, District, Address không trống |
| Hồ sơ Family | 40 | Mô tả gia đình và số người cần chăm sóc 1–20 |
| Hồ sơ Caregiver | 40 | Bio; kinh nghiệm phù hợp tuổi; học vấn hợp lệ; min/max lương hợp lệ; khoảng cách 0–1000 km; ít nhất một skill và lịch làm việc đang hoạt động |

Mỗi nhóm được tính đủ trọng số khi toàn bộ điều kiện nhóm đạt, không chia đều điểm cho từng field. Một tài khoản chỉ có một nhóm hồ sơ theo vai trò. Phần trăm tính động, không lưu thêm vào database.

Không tính Elder Profile tùy chọn, avatar, Ward, chứng chỉ hay trạng thái phê duyệt vào điểm. Không suy luận việc được phép đăng Care Request từ phần trăm này. Không ghi đè cột CaregiverProfiles.ProfileCompleteness cũ; dashboard hiện tại còn dùng cột đó cần được nhóm tích hợp riêng nếu muốn thống nhất hiển thị.

ProfileCompletenessScreen hiển thị tên/email/điện thoại, phần trăm, progress bar, ba nhóm và thông tin thiếu. Có loading, lỗi/retry, kéo để tải lại, trạng thái hoàn tất. Khi API lỗi không hiển thị phần trăm giả. Sau khi quay về từ màn chỉnh sửa, luôn tải lại dữ liệu từ API.

Checkout chưa có màn onboarding/edit Flutter. ProfileEditScreen bổ sung đích tối thiểu dùng lại các API hiện có cho thông tin cá nhân, địa chỉ và hồ sơ vai trò. Caregiver có skill và lịch làm việc; onboarding có Lưu và thoát để lưu tiến độ rồi đăng xuất, lần đăng nhập sau tiếp tục theo dữ liệu backend. Phần Family chỉ lưu được khi có cả mô tả và số người vì contract hiện tại yêu cầu cả hai; không thông báo đã lưu phần dữ liệu mà API không thể nhận.

Các bước lưu profile/skills/lịch dùng nhiều endpoint, không phải một transaction chung. Nếu một bước thất bại, UI báo rõ có thể đã lưu một phần và không đánh dấu hoàn tất. Chỉ chuyển khỏi onboarding sau GET /Onboarding/status xác nhận. Khi PUT /Profile, frontend gửi kèm các giá trị nghề nghiệp đang có để tránh semantics thay thế của API làm mất dữ liệu Caregiver.

## D. File thay đổi

Đường dẫn tính từ thư mục gốc nêu trên.

| File | Thay đổi |
|---|---|
| Backend/CareNest_API/Controllers/ProfileController.cs | Endpoint completeness có xác thực, lấy profile chủ tài khoản |
| Backend/CareNest_API/DTOs/Profile/ProfileCompletenessDto.cs | DTO tổng hợp và section status mới |
| Backend/CareNest_API/Services/ProfileCompletenessPolicy.cs | Chính sách tính động 30/30/40 và missing fields |
| Backend/CareNest_API/Services/AuthService.cs | Kiểm tra role, email, account status trong khóa transaction |
| Backend/CareNest_API/Repositories/Interfaces/IUserRepository.cs | Contract thao tác chọn role trong khóa tài khoản |
| Backend/CareNest_API/Repositories/UserRepository.cs | Transaction, SQL row lock và profile defaults |
| Backend/CareNest_API/Services/OnboardingService.cs | Đồng bộ điều kiện core setup: phone/DOB/gender, lương, kinh nghiệm, lịch hoạt động |
| Backend/CareNest_API/Services/ProfileService.cs | Kiểm tra tuổi, giới tính, điện thoại và dữ liệu nghề nghiệp khi cập nhật |
| Backend/CareNest_API.Tests/ProfileCompletenessTests.cs | Test điểm, field tùy chọn, tuổi/phone, role, authentication metadata |
| Backend/CareNest_API.Tests/RoleSelectionTests.cs | Test role công khai/nội bộ, chọn lại, account verification, JWT claims |
| Mobile/carenestapp/lib/core/network/api_client.dart | Bearer client, mapping lỗi, refresh đồng thời và logout |
| Mobile/carenestapp/lib/core/network/session_store.dart | Lưu phiên một entry, đọc key cũ, clear session |
| Mobile/carenestapp/lib/features/auth/data/auth_service.dart | Tái sử dụng SessionStore; thao tác OTP không xóa phiên thành công đang có |
| Mobile/carenestapp/lib/features/auth/presentation/role_selection_screen.dart | Màn chọn role mới |
| Mobile/carenestapp/lib/features/auth/presentation/session_gate.dart | Khôi phục phiên và điều hướng dựa trên backend |
| Mobile/carenestapp/lib/features/auth/presentation/login_screen.dart | Đi qua SessionGate sau đăng nhập; sửa dòng đăng ký tràn ngang |
| Mobile/carenestapp/lib/features/auth/presentation/welcome_screen.dart | Điểm vào completeness và logout |
| Mobile/carenestapp/lib/main.dart | Khởi động qua SessionGate |
| Mobile/carenestapp/lib/features/profile/data/profile_service.dart | API profile, completeness, status và cập nhật |
| Mobile/carenestapp/lib/features/profile/models/profile_completeness.dart | Model response có kiểu dữ liệu |
| Mobile/carenestapp/lib/features/profile/presentation/profile_completeness_screen.dart | Progress, summary, sections, refresh, retry và edit navigation |
| Mobile/carenestapp/lib/features/profile/presentation/profile_edit_screen.dart | Đích bổ sung thông tin/onboarding tối thiểu có lưu backend |
| Mobile/carenestapp/test/profile_features_test.dart | Test client/session, role UI/navigation, completeness và refresh sau edit |
| Mobile/carenestapp/test/widget_test.dart | Khởi tạo preferences giả cho test khôi phục phiên |
| docs/Role_Selection_Profile_Completeness_Implementation.md | Báo cáo và hướng dẫn bàn giao |

Không sửa nội dung appsettings.json do người dùng đang thay đổi, không chủ động sửa plugin registrant, không commit/push và không đổi branch.

## E. API sử dụng

| Method và route | Contract | Kết quả thành công |
|---|---|---|
| POST /api/Auth/set-role | SetRoleRequest: role | 200: LoginResponse gồm accessToken, refreshToken, expiresAt, user |
| POST /api/Auth/refresh | RefreshTokenRequest: accessToken, refreshToken | 200: LoginResponse |
| POST /api/Auth/logout | LogoutRequest: refreshToken | 200: thông báo |
| GET /api/Profile | Không body | 200: PersonalProfileDto |
| GET /api/Profile/completeness (mới) | Không body, không nhận user ID | 200: ProfileCompletenessDto |
| PUT /api/Profile | UpdatePersonalInfoRequest | 200: PersonalProfileDto |
| GET /api/Onboarding/status | Không body | 200: OnboardingStatusDto |
| GET /api/Onboarding/skills | Không body | 200: danh sách SkillSelectionDto |
| PUT /api/onboarding/family/profile | UpdateFamilyProfileRequest | 200: thông báo |
| PUT /api/Onboarding/caregiver/profile | UpdateCaregiverProfileRequest | 200: CaregiverProfile |
| PUT /api/Onboarding/caregiver/skills | UpdateCaregiverSkillsRequest | 200: thông báo |
| PUT /api/Onboarding/caregiver/availability | UpdateCaregiverAvailabilityRequest | 200: thông báo |

Profile/onboarding/set-role yêu cầu Bearer token; các endpoint Caregiver có role authorization hiện có. Refresh xác thực bằng cặp token; logout dùng refresh token. Envelope thành công dùng success/data, lỗi nghiệp vụ dùng success/message; client cũng đọc errors từ Data Annotations. API unauthorized 401, forbidden 403, validation 400; client ánh xạ timeout/network/malformed response.

## F. Kiểm thử

- dotnet build API: thành công. Có warning CS0105 đã tồn tại trong CaregiverService.cs, không sửa feature ngoài phạm vi.
- dotnet test: 35/35 test vượt qua, gồm các test cũ và mới. Bộ test API target .NET 9; project API target .NET 8.
- dart format: đã chạy cho file Dart thay đổi.
- flutter analyze: không có issue.
- flutter test: 17/17 test vượt qua, gồm kiểm tra bảo toàn dữ liệu Caregiver khi sửa thông tin cá nhân, điều hướng hai vai trò, khôi phục phiên và refresh sau edit.
- flutter build web --no-pub: đã biên dịch thành công; không cần flutter pub get vì không thêm dependency.
- git diff --check: không có lỗi whitespace.

Test Flutter dùng MockClient và mocked preferences. Test role backend dùng repository proxy, không phải kiểm thử khóa SQL trực tiếp. Thử khởi động riêng API mới tại cổng 5006 bị dừng vì tiến trình kiểm thử không nhận được AzureBlob:ConnectionString. Không thay đổi cấu hình của terminal backend người dùng đang chạy và không tạo tài khoản/dữ liệu thử trên database nhóm.

## G. Giới hạn và việc còn lại

1. Cần chạy kiểm thử end-to-end với cấu hình backend/database của nhóm, bao gồm role submissions đồng thời và không tạo profile trùng, owner isolation ở HTTP layer, và lỗi lưu profile. Unit tests không thay thế các kiểm tra này.
2. SRS ghi mức giá theo giờ 50.000–1.000.000 VNĐ, code hiện tại là 8–50 triệu VNĐ. Giữ quy tắc code hiện có; chưa tự đổi đơn vị hoặc contract của nhóm.
3. Các mục SRS chưa có trong contract onboarding hiện tại như CCCD, ngôn ngữ, working districts và care preferences chưa được thêm. Chứng chỉ/verification và Elder Profile thuộc luồng riêng.
4. WelcomeScreen vẫn là điểm nối hiện có, chưa thay thế bằng trang chủ Family/Caregiver chưa có trên Flutter checkout này.
5. Cột ProfileCompleteness cũ của Caregiver dashboard chưa được đồng bộ với endpoint tính động mới. Không coi giá trị cũ là nguồn sự thật của màn mới.
6. shared_preferences được giữ theo cơ chế hiện có; chưa chuyển sang secure-storage package. Địa chỉ hiện theo validation của API, chưa bổ sung kiểm tra địa giới bằng danh mục riêng.
7. Chưa chạy trên thiết bị Android/iOS thật hoặc so sánh với Figma; không khẳng định đã khớp mockup ngoài repository.

## H. Hướng dẫn kiểm thử local

1. Dừng và chạy lại backend ở terminal đã có AzureBlob và database configuration. Nếu terminal đang ở Backend/CareNest_API: `dotnet run --launch-profile http`. Giữ terminal mở.
2. Ở Mobile/carenestapp: `flutter run -d chrome`. Khi đổi entrypoint/auth flow, dùng hot restart hoặc khởi động lại FE.
3. Đăng nhập tài khoản chưa có role: kiểm tra hai card, bấm tiếp khi chưa chọn, chọn lại card, bấm tiếp nhiều lần. Kiểm tra chỉ có Family/Caregiver và chuyển đúng onboarding.
4. Dùng hai tài khoản riêng cho hai vai trò. Không xóa role hoặc đổi role trực tiếp trên dữ liệu nhóm để thử.
5. Điền thông tin cá nhân, DOB từ 18 tuổi, phone Việt Nam, City/District/Address. Family nhập description và số người 1–20. Có thể bỏ qua việc tạo Elder Profile.
6. Caregiver điền DOB trước khi thêm kinh nghiệm; nhập bio, học vấn, mức lương trong khoảng backend đang dùng, khoảng cách, một skill và ít nhất một ca làm việc.
7. Bấm Lưu và thoát: đăng nhập lại và kiểm tra dữ liệu đã lưu, đúng vai trò, tiếp tục onboarding. Bấm hoàn tất khi còn thiếu dữ liệu phải ở lại màn thiết lập.
8. Khi onboarding đủ, ở WelcomeScreen chọn Độ hoàn thiện hồ sơ. Kiểm tra tên/email/phone, progress, ba section và reminder. Bấm một section, sửa rồi quay lại; phần trăm phải tải lại từ server.
9. Profile đủ phải hiện 100%, không còn cảnh báo thiếu. Hạ dữ liệu một nhóm qua editor để kiểm tra mất đúng trọng số nhóm, không bị ảnh hưởng bởi Elder hoặc verification.
10. Tắt backend: UI báo lỗi/retry, không hiển thị phần trăm mới giả. Chạy lại backend và thử lại.
11. Để kiểm tra role concurrency/authorization, dùng test database biệt lập và HTTP client của nhóm: không token → 401; role Admin/Manager → 400; role đã gán không đổi được; hai request khác role cùng user chỉ một role được lưu, chỉ một active profile phù hợp.

## I. Lưu ý tích hợp nhóm

Onboarding status nay yêu cầu phone, DOB đủ tuổi và gender; tài khoản cũ thiếu các trường này sẽ quay lại core setup. Profile update từ web cũng được áp dụng validation phone/age/rate thống nhất; nhóm web cần bảo đảm form đang gửi giá trị hợp lệ. Contract response cũ không bị bỏ field hoặc đổi route.

Khi đồng đội bổ sung các màn onboarding/edit đầy đủ, thay đích ProfileEditScreen ở SessionGate và ProfileCompletenessScreen để dùng chung, không tạo thêm scoring policy phía client. Thống nhất tiếp phần CCCD/languages/care preferences và đơn vị lương trước khi mở rộng scoring. Không thực hiện migration trong thay đổi này.
