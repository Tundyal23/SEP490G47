# Thiết kế lại form hồ sơ Gia đình

Ngày 21/10/2026. Thay đổi tiếp nối Role Selection và Completeness Profile đang có trong working tree; không commit/push hoặc chạy migration.

## Giao diện và phạm vi

Đã xem hai ảnh tham chiếu do người dùng gửi. Theo điều chỉnh mới nhất, chỉ áp dụng bố cục form, không lấy bảng màu cam từ ảnh. Giữ CareNestColors, font Lato, nền mist, màu xanh forest, nền cream của khu vực ảnh và các input theo theme hiện tại.

Form Gia đình có hai bước:

1. Thông tin cơ bản: họ và tên, điện thoại, ngày sinh DD/MM/YYYY, giới tính, ảnh đại diện, địa chỉ chi tiết và danh sách tỉnh/quận/phường phụ thuộc nhau.
2. Thông tin gia đình và người cao tuổi: mô tả gia đình, số người dự kiến cần chăm sóc, lựa chọn thêm hồ sơ sau và các thẻ người cao tuổi được hiển thị theo số lượng.

Các thẻ bo tròn, viền mảnh, tiêu đề rõ, khoảng cách theo ảnh mẫu. Desktop dùng hai cột ở những nhóm phù hợp; màn hình hẹp dùng một cột, tiêu đề/nút tự xuống hàng khi thiếu chỗ. Không dùng ảnh chụp làm nền giao diện.

ProfileEditScreen tiếp tục là điểm vào cũ; chỉ chuyển nhánh Family sang FamilyProfileForm. Không sửa RoleSelectionScreen, Login/Register, SessionGate hoặc UI Caregiver trong đợt này. Caregiver tiếp tục dùng state/form cũ.

## Dữ liệu và validation

- Prefill dữ liệu từ GET /api/Profile. Khi họ tên không đổi, giữ nguyên FirstName/LastName cũ. Khi thay đổi, tách từ cuối vào LastName và phần trước vào FirstName, theo cách ghép tên hiện có của ứng dụng; kiểm tra giới hạn từng phần 100 ký tự.
- Ngày sinh tài khoản bắt buộc, đủ 18 tuổi. Giới tính giữ các giá trị 0/1/2 hiện có và điều kiện core setup đang có.
- Điện thoại Family tùy chọn; khi nhập phải là số Việt Nam hợp lệ. Địa chỉ chi tiết Family tùy chọn. City và District bắt buộc, Ward tùy chọn và vẫn là trường riêng.
- Chỉnh chính sách completeness/onboarding chỉ cho Family để không coi điện thoại/địa chỉ chi tiết bỏ trống là thiếu thông tin bắt buộc. Caregiver giữ các điều kiện cũ. Trọng số 30/30/40 không thay đổi.
- City/District/Ward lấy từ GET /api/address/location-tree. Đổi tỉnh xóa quận/phường; đổi quận xóa phường. Không có dữ liệu địa chỉ giả trong production.
- Mô tả gia đình tối đa 1000 ký tự. API hiện yêu cầu NumberOfElders từ 1 đến 20; số này là số người cần chăm sóc, không ép phải tạo cùng số lượng Elder Profile ngay khi chọn thêm sau.
- Khi nhập chi tiết người cao tuổi, giữ structured ElderCareLevel 0/1/2/3; Characteristic, SpecialNeeds và Notes tối đa 1000 ký tự.
- Dữ liệu trong controller được giữ khi chuyển bước hoặc giảm rồi tăng số lượng. Nếu hoàn thành trong khi có mục đang ẩn/bỏ qua chứa dữ liệu, form hỏi xác nhận. Không xóa hồ sơ đã lưu; không cho giảm số lượng dưới số hồ sơ đã tải.
- Quay lại từ bước 2 về bước 1 không mất dữ liệu. Rời form khi có thay đổi chưa lưu phải xác nhận. Trong onboarding, quay lại từ bước 1 kết thúc phiên đăng nhập, không cho đổi role đã gán.

Các quy tắc Family tùy chọn ở trên thay thế mô tả cũ tương ứng trong Role_Selection_Profile_Completeness_Implementation.md.

## API và lưu dữ liệu

| API hiện có | Cách dùng |
|---|---|
| GET /api/Profile | Prefill và đối chiếu hồ sơ đã lưu |
| GET /api/address/location-tree | Danh sách địa chỉ phân cấp |
| PUT /api/Profile | Lưu thông tin cá nhân và địa chỉ |
| POST /api/Profile/upload-avatar | Upload multipart có field file |
| PUT /api/onboarding/family/profile | Lưu mô tả và số người cần chăm sóc |
| POST /api/Profile/elderly | Tạo hồ sơ người cao tuổi được chọn nhập |
| PUT /api/Profile/elderly/{id} | Cập nhật hồ sơ đã có/đã xác nhận lưu |
| GET /api/Onboarding/status | Chỉ xác nhận hoàn tất sau khi đã lưu thành công |

Tiếp tục ở bước 1 chỉ validate và chuyển bước; không ghi API sớm hoặc đánh dấu hoàn tất. Hoàn thành thực hiện lần lượt cập nhật cá nhân, ảnh (nếu chọn), hồ sơ Family, hồ sơ người cao tuổi và kiểm tra trạng thái.

API hiện chia các bước lưu thành nhiều request, không có transaction chung. Khi lỗi, UI báo đã lưu một phần nếu có thao tác thành công, giữ các field để người dùng sửa. ID hồ sơ đã nhận được giữ lại để retry bằng PUT, tránh tạo lại hồ sơ đã xác nhận.

Nếu POST tạo người cao tuổi không trả được kết quả, form khóa việc gửi lại mù và có nút kiểm tra trạng thái. Form đọc lại profile của chính tài khoản, tìm bản ghi chưa được gán và có dữ liệu khớp duy nhất. Nếu chưa xác định được hoặc có nhiều bản ghi khớp, vẫn giữ trạng thái chờ; không tự tạo thêm. Đây là biện pháp bảo vệ frontend, không phải idempotency key phía server; chưa kiểm thử cạnh tranh giữa nhiều thiết bị/database thực.

ApiClient chỉ được mở rộng để tạo lại MultipartRequest từ bytes khi cần refresh token/retry; không thay đổi logic JSON/Bearer cũ. Không log token hoặc dữ liệu định danh.

## Ảnh đại diện

Dùng [file_selector của Flutter](https://pub.dev/packages/file_selector), vì checkout chưa có bộ chọn ảnh/file. Khai báo http_parser trực tiếp để gửi MIME hợp lệ, không cập nhật các dependency cũ ngoài phần cần thiết cho file_selector.

Chấp nhận JPG/JPEG/PNG/WebP, tối đa 5 MiB theo giới hạn backend. Có filename, preview, kiểm tra extension/size/magic bytes trước khi gửi; backend vẫn xác thực ảnh. AzureBlobStorageService được mở rộng cho WebP bằng kiểm tra RIFF/WEBP/VP8 và lưu đúng MIME image/webp. JPG/PNG cũ vẫn được kiểm thử.

Plugin registrant/CMake được Flutter cập nhật để đăng ký file_selector bên cạnh plugin sẵn có. macOS bổ sung quyền đọc file do người dùng chọn và network client trong hai entitlements để chọn/upload được trong sandbox. Không cấp quyền đọc toàn bộ ổ đĩa.

## Khoảng trống backend được giữ rõ ràng

ElderProfile entity và Create/Update DTO hiện không có FullName, DateOfBirth, Gender hoặc age group. Vì vậy không tạo các ô nhập rồi làm mất dữ liệu khi gửi, không nhét tên/ngày sinh vào Notes, không tự thêm field giả trong JSON.

Form hiện dùng các trường được backend hỗ trợ. Nếu nhóm cần bổ sung tên/ngày sinh/giới tính như SRS, thay đổi nhỏ tiếp theo là thêm các thuộc tính tương ứng vào entity/DTO/mapping, cập nhật database bằng migration được phê duyệt và derive nhóm tuổi từ DOB. Đợt UI này không thực hiện migration hoặc đổi schema.

## File thay đổi trong đợt này

Các đường dẫn tính từ D:\New folder (2)\SEP490G.

| File | Mục đích |
|---|---|
| Mobile/carenestapp/lib/features/profile/presentation/family_profile_form.dart | Form Family hai bước, UI, validation và giữ tiến độ trong phiên |
| Mobile/carenestapp/lib/features/profile/models/avatar_selection.dart | Kiểm tra định dạng/size/signature ảnh và dữ liệu upload |
| Mobile/carenestapp/lib/features/profile/presentation/profile_edit_screen.dart | Rẽ riêng nhánh Family, giữ nhánh Caregiver |
| Mobile/carenestapp/lib/features/profile/data/profile_service.dart | Các lời gọi API địa chỉ, ảnh, Family và Elder |
| Mobile/carenestapp/lib/core/network/api_client.dart | Multipart upload có thể dựng lại sau refresh |
| Mobile/carenestapp/pubspec.yaml và pubspec.lock | Dependency bộ chọn file và MIME parser |
| Mobile/carenestapp/linux/flutter/generated_plugin_registrant.cc và generated_plugins.cmake | Đăng ký file_selector_linux tự động |
| Mobile/carenestapp/windows/flutter/generated_plugin_registrant.cc và generated_plugins.cmake | Đăng ký file_selector_windows tự động |
| Mobile/carenestapp/macos/Flutter/GeneratedPluginRegistrant.swift | Đăng ký file_selector_macos tự động |
| Mobile/carenestapp/macos/Runner/DebugProfile.entitlements và Release.entitlements | Quyền file được chọn/network client |
| Backend/CareNest_API/Services/AzureBlobStorageService.cs | Hỗ trợ upload WebP qua endpoint cũ |
| Backend/CareNest_API/Services/OnboardingService.cs | Điều kiện tùy chọn riêng Family |
| Backend/CareNest_API/Services/ProfileCompletenessPolicy.cs | Đồng bộ điểm Family với field tùy chọn |
| Backend/CareNest_API.Tests/AvatarValidationTests.cs | Test magic bytes/MIME/size và tương thích ảnh cũ |
| Backend/CareNest_API.Tests/ProfileCompletenessTests.cs | Test các field tùy chọn Family, giữ quy tắc Caregiver |
| Mobile/carenestapp/test/family_profile_form_test.dart | Test Family, upload, địa chỉ, lỗi lưu, responsive và ảnh giao diện |
| Mobile/carenestapp/test/profile_features_test.dart | Cập nhật test điều hướng/chỉnh sửa Family theo form hai bước |
| Mobile/carenestapp/test/goldens/family_step_one.png và family_step_two.png | Ảnh kiểm tra bố cục, dùng dữ liệu fixture |
| docs/Family_Profile_Redesign_Report.md | Báo cáo thay đổi |

appsettings.json và các thay đổi từ công việc trước không bị ghi đè. Không sửa theme dùng chung hoặc form Caregiver.

## Kiểm thử và hướng dẫn chạy

- flutter analyze: không có issue.
- flutter test: 35/35 đạt, gồm test cũ và mới; đã so sánh ảnh golden sau khi tạo, không chỉ sinh ảnh.
- flutter build web --no-pub: thành công.
- dotnet test: 40/40 đạt; API cũng được build trong quá trình chạy test. Warning CS0105 cũ trong CaregiverService vẫn tồn tại.
- Ảnh hai bước đã được mở để kiểm tra; tests có viewport 390 và 1000 pixel. Golden references được dựng trên Windows với Lato của dự án và Arial fallback cho ký tự tiếng Việt, có thể cần baseline riêng nếu CI dùng font/OS khác.
- Upload thật tới Azure và chạy trên thiết bị Android/iOS/macOS chưa được thực hiện; tests dùng MockClient/bộ chọn file giả lập. Không tạo dữ liệu thử trên database nhóm.

Để chạy: khởi động lại backend bằng dotnet run --launch-profile http ở Backend/CareNest_API, trong terminal đã có cấu hình Azure/database. Tại Mobile/carenestapp chạy flutter pub get rồi flutter run -d chrome hoặc thiết bị đang dùng; cần khởi động lại ứng dụng sau khi thêm plugin.

Đăng nhập Family chưa hoàn tất → bước 1. Kiểm tra chọn ngày, ảnh và tỉnh/quận/phường; chuyển bước, quay lại để kiểm tra dữ liệu. Ở bước 2 có thể chọn thêm hồ sơ sau hoặc nhập các thẻ với mức chăm sóc bắt buộc. Bấm Hoàn thành, kiểm tra lỗi API và trạng thái backend; sau đó vào Độ hoàn thiện hồ sơ để xem dữ liệu được tải lại. Tài khoản Caregiver vẫn mở form cũ.
