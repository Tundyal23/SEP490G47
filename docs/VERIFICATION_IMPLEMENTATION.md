# Caregiver Verification — Báo cáo triển khai

Ngày kiểm tra: 01/11/2026. Giao diện được cập nhật tiếp theo hai ảnh mẫu người dùng đã cung cấp; giữ bảng màu xanh lá, nền mist và font của CareNest.

## A. Thành phần đã có

- Backend có `CaregiverVerificationController`, `ModeratorVerificationController`, service, repository, DTO và model VerificationRequest/VerificationDocument.
- Luồng có sẵn: tạo bản nháp danh tính/chứng chỉ/giấy khám → tải một file cho từng document type → submit. Có xóa tài liệu bản nháp; không có gửi lại cùng request bị từ chối.
- RequestType: Identity=1, Certificate=2, HealthCertificate=3. DocumentType: IdentityFront=1, IdentityBack=2, SelfieWithIdentity=3, Certificate=4, HealthCertificate=5.
- Status: NotSubmitted=0, Pending=1, Approved=2, Rejected=3. Không có trạng thái “Đang xem xét”.
- Azure lưu private blob reference, cấp SAS đọc ngắn hạn; kiểm tra đuôi file, dung lượng và chữ ký nội dung file.
- Flutter có menu xác minh dẫn tới placeholder; file `verification_requests_screen.dart` trống. Có ApiClient quản lý session/refresh và file_selector/url_launcher để tái sử dụng.
- Đã đọc nội dung Verification/Azure trong `FULL_SYSTEM_AUDIT.md`. Nguyên nhân dependency: controller → service → storage → BlobServiceClient được khởi tạo ngay; thiếu cấu hình khiến GET metadata lỗi.

## B. Chức năng đã tích hợp

- Route `/verifications` khôi phục phiên đăng nhập và chỉ cho Caregiver truy cập. Menu tài khoản hiện tại và menu HomeScreen cũ mở cùng route này.
- Danh sách dữ liệu API thật, mới nhất trước, phân trang server 10 dòng, lọc theo enum thực tế; tổng số theo bộ lọc, trạng thái, phản hồi, người duyệt, ngày duyệt; loading/empty/error/retry.
- Bố cục theo ảnh mẫu: header với nhãn lịch sử, badge tổng số và nút tạo; khối lọc và bảng tách riêng; bảng có badge nhỏ, ngày/giờ, nút xem tròn và thanh phân trang. Bảng cuộn ngang trên màn hình nhỏ.
- Form desktop có thẻ hồ sơ bên trái, các tab và vùng tải tài liệu nét đứt bên phải; mobile xếp dọc. Dùng bảng màu `CareNestColors` xanh lá/mist/cream và typography của dự án, không lấy màu cam từ ảnh. Tab theo thứ tự CCCD, giấy khám, chứng chỉ. Nút gửi hiển thị loại hồ sơ đang chọn.
- Tạo mới hiển thị avatar, tên, email, điện thoại, địa chỉ/khu vực từ tài khoản và `/Profile`; chọn chứng chỉ đã có trong hồ sơ, không nhập ID thủ công.
- CCCD cần ba file riêng: mặt trước, mặt sau, ảnh cùng CCCD. Chứng chỉ và giấy khám mỗi loại nhận một file. File mới thay thế file cùng loại theo backend hiện có.
- Cập nhật 02/11/2026: thêm “Chụp ảnh khuôn mặt (tùy chọn)” dưới phần CCCD theo lựa chọn của người dùng. Cho mở camera, chụp, xem trước, chụp lại, dùng ảnh hoặc bỏ ảnh. Chỉ upload ảnh đã xác nhận khi gửi hồ sơ; không thay thế ba ảnh CCCD bắt buộc.
- Chọn/xóa file trước khi gửi; chặn loại file/dung lượng rỗng hoặc quá giới hạn; ngày cấp giấy khám bắt buộc khi tải giấy mới. Backend tiếp tục kiểm tra ngày trong 12 tháng gần nhất, chữ ký file và quyền sở hữu.
- Disable gửi khi thiếu thông tin hoặc đang gửi. Kiểm tra lại session trước POST. Giữ ID bản nháp khi lỗi một phần để thử lại; bản nháp có thể tiếp tục từ danh sách. Thành công quay lại danh sách và tải lại.
- Chi tiết hiển thị trạng thái, tài liệu, thời hạn giấy tờ, phản hồi, người/ngày duyệt; chỉ bản nháp có form gửi. Không có chức năng tự duyệt hoặc sửa trạng thái.
- Metadata Caregiver không tạo URL tài liệu và không khởi tạo BlobServiceClient. Chỉ yêu cầu mở tài liệu mới xin SAS sau kiểm tra chủ sở hữu; response URL dùng `Cache-Control: no-store`. Blob không xác định/URL công khai cũ không được trả ra như tài liệu riêng tư.

## C. File sửa/tạo trong lần triển khai này

Backend (đường dẫn dưới `Backend/CareNest_API/`):

- `Controllers/CaregiverVerificationController.cs`
- `Enums/VerificationDocumentType.cs`: thêm `FacePortrait = 6`, giữ nguyên các giá trị cũ.
- `DTOs/Verification/VerificationDtos.cs`
- `Repositories/VerificationRepository.cs`
- `Repositories/Interfaces/IVerificationRepository.cs`
- `Services/CaregiverVerificationService.cs`
- `Services/Interfaces/ICaregiverVerificationService.cs`
- `Services/VerificationDocumentStorageService.cs`

Flutter (đường dẫn dưới `Mobile/carenestapp/`):

- `lib/core/network/api_client.dart`: hỗ trợ multipart có file và form fields, dùng chung cơ chế refresh token.
- `lib/main.dart`: route có kiểm tra session/role.
- `lib/features/home/presentation/account_screens.dart`: nối menu và giới hạn Caregiver.
- `lib/features/home/presentation/home_screen.dart`: nối menu cũ và giới hạn Caregiver.
- `lib/features/home/presentation/screen/verification_requests_screen.dart`: giữ export tương thích với các nơi đã import màn hình này.
- Tạo `lib/features/verification/data/verification_service.dart`.
- `lib/features/verification/presentation/verification_requests_page.dart`: giao diện danh sách theo mẫu.
- `lib/features/verification/presentation/verification_editor.dart`: form hai cột và chi tiết; giữ luồng draft/upload/submit đã tích hợp.
- `lib/features/verification/presentation/verification_components.dart`: card hồ sơ, badge, khối form và vùng tải file.
- `lib/features/verification/presentation/verification_formatting.dart`: ngày/giờ, badge trạng thái và app bar theo theme.
- `lib/features/verification/data/face_camera_session.dart`: camera trước nếu có, chụp JPG/PNG tối đa 5 MB, không bật audio.
- `lib/features/verification/presentation/face_capture_dialog.dart`: xem trước, chụp lại, xác nhận; xử lý quyền và vòng đời camera.
- `pubspec.yaml`, `pubspec.lock`: plugin camera chính thức. `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`: khai báo dùng camera.
- Tạo `test/verification_feature_test.dart`.
- Tạo `test/verification_layout_test.dart`: kiểm tra responsive, màu của nút, các tab, cuộn bảng và chọn/xóa file; hỗ trợ xuất ảnh local bằng `--dart-define=CAPTURE_VERIFICATION=true`.

Kiểm thử/tài liệu:

- Tạo `Backend/CareNest_API.Tests/VerificationAuthorizationTests.cs`.
- Tạo `Backend/CareNest_API.Tests/VerificationOwnershipTests.cs`.
- Tạo `Backend/CareNest_API.Tests/VerificationFacePortraitTests.cs`.
- Tạo `Mobile/carenestapp/test/verification_face_capture_test.dart`.
- `UI/CareNest_Web/Views/Moderator/Verification.cshtml`: thêm nhãn “Ảnh khuôn mặt” cho tài liệu loại 6; giữ luồng duyệt hiện có.
- Tạo báo cáo này.

Giữ nguyên các thay đổi local có trước. Không thay đổi migration/database, production config, Subscription/Booking/Payment; không commit/push/deploy.

## D. API sử dụng và kiểm thử

Các path dưới đây tính từ `/api`:

| Method | Endpoint | Mục đích |
|---|---|---|
| GET | `/caregiver-verifications/me/paged?status=...&page=1&pageSize=10` | Thêm mới, phân trang/lọc theo chủ sở hữu |
| GET | `/caregiver-verifications/{requestId}` | Thêm mới, chi tiết theo chủ sở hữu |
| GET | `/caregiver-verifications/{requestId}/documents/{documentId}/read-url` | Thêm mới, xin SAS đọc sau kiểm tra quyền |
| POST | `/caregiver-verifications/identity/draft` | Có sẵn |
| POST | `/caregiver-verifications/certificate/draft` | Có sẵn; caregiverCertificateId của chính người dùng |
| POST | `/caregiver-verifications/health-certificate/draft` | Có sẵn |
| POST | `/caregiver-verifications/{requestId}/documents` | Có sẵn; multipart file, documentType, issueDate khi giấy khám |
| POST | `/caregiver-verifications/{requestId}/submit` | Có sẵn |
| DELETE | `/caregiver-verifications/{requestId}/documents/{documentId}` | Có sẵn; dùng khi bỏ ảnh khuôn mặt đã lưu trong bản nháp |
| GET | `/Profile` | Có sẵn; hồ sơ riêng và danh sách chứng chỉ |

GET `/caregiver-verifications/me` cũ vẫn được giữ; API Moderator không thay đổi quyền/route.

Kết quả:

- `dotnet build Backend/CareNest_API.Tests --no-restore`: thành công, 0 warning/error.
- Bộ lọc chính xác `VerificationAuthorizationTests`, `VerificationOwnershipTests`, `VerificationFacePortraitTests`, `JwtServiceTests`: **102 passed** ở cập nhật 02/11. Kiểm tra middleware authorization thật nhưng không khởi động HTTP listener; test service dùng repository stub, không phải test database/live API. Kiểm tra ảnh khuôn mặt tùy chọn, giới hạn file/định dạng giả, chỉ dùng trong request Identity và không thay thế ảnh cầm CCCD.
- Metadata có tài liệu vẫn đọc được với service provider không đăng ký Azure. Kiểm tra service không đọc storage trước khi kiểm tra owner; filter/page không hợp lệ bị từ chối.
- Bộ lọc rộng chứa từ “Verification” cũng chọn test xác minh email có sẵn: 93 passed, 2 failed ở `AuditAuthenticationRegressionTests.EmailVerificationMustNotReactivateAnAccountDisabledAfterOtpIssue` (status 2/4 trở thành 1). Không sửa module xác thực email trong task này.
- `flutter test --no-pub test/verification_feature_test.dart test/verification_layout_test.dart test/verification_face_capture_test.dart`: **30 passed**. Bao gồm menu Caregiver/Family/Admin/Moderator, anonymous/direct URL, file validation, filter/page, detail, empty/error/retry, form thiếu tài liệu, bố cục desktop/mobile và tương tác file đã chọn. Camera test dùng session giả, kiểm tra chụp lại, xác nhận, bỏ ảnh, từ chối quyền, đóng khi khởi tạo, tắt khi ra nền và chỉ upload khi gửi. Kiểm tra ở các chiều rộng 320, 390, 768, 1280/1320 px.
- Đã xuất và xem ảnh render desktop/mobile để đối chiếu bố cục với hai ảnh mẫu. Ảnh trong `Mobile/carenestapp/build/verification-preview/` dùng dữ liệu fixture chỉ nằm trong test; không phải kết quả gọi API/live upload. Giao diện Production vẫn dùng API thật. Fallback font tiếng Việt trong test ảnh dùng font hệ thống khi có; không thay font ứng dụng.
- Analyze các file sửa/tạo: **No issues found**. Analyze toàn dự án ban đầu có 32 warning/info ngoài module Verification; không sửa các module đó.
- Flutter Web build: thành công, gồm plugin camera. Build giao diện `UI/CareNest_Web` cho kiểm duyệt cũng thành công, 0 warning/error.
- Không chạy POST/upload, tạo bản nháp, submit hoặc duyệt hồ sơ trên dữ liệu thật.

## E. Role và quyền sở hữu

- JWT service hiện có phát `sub` và `ClaimTypes.Role`; controller lấy NameIdentifier/sub từ principal, không nhận UserId từ frontend.
- Backend caregiver controller dùng `SystemRoles.Caregiver`. Middleware trả 401 cho anonymous và 403 cho role không phù hợp. Test matrix chạy trên tất cả action của caregiver/moderator controller.
- Profile được lấy theo user hiện tại; repository detail truy vấn đồng thời requestId + caregiverProfileId + !IsDeleted. API đọc tài liệu cũng đi qua truy vấn này trước khi chạm storage. Request của người khác trả 404 để không tiết lộ tồn tại.
- Moderator vẫn dùng quyền Moderator hiện có. Không cấp quyền Admin mới khi hệ thống chưa có quyền đó trước đây.
- FE chặn cả menu, route và widget; trước submit kiểm tra session còn là cùng user Caregiver. Backend là ranh giới bảo mật thực tế.

## F. Giới hạn chưa kiểm chứng/hoàn thiện

- Đã nhận và đối chiếu hai ảnh `Screenshot 2026-11-01 211422.png` và `Screenshot 2026-11-01 211430.png`. Chỉ tham khảo bố cục; không sử dụng thông tin cá nhân, dữ liệu giấy tờ hay bảng màu trong ảnh.
- Chưa kiểm thử live login/list/detail bằng tài khoản test hay upload/download Azure thật. Các test hiện tại không chứng minh kết nối DB/Azure của máy đang chạy thành công.
- Cần AzureBlob:ConnectionString hợp lệ được cung cấp qua môi trường/user-secrets, cùng quyền trên container private. Không thêm secret hoặc giả lập upload thành công. Thiếu cấu hình: upload/open document báo kho chưa sẵn sàng; metadata Caregiver không còn phụ thuộc Azure.
- Schema không lưu ngày nộp riêng: danh sách dùng ngày tạo request cho hồ sơ đã gửi và ghi “Chưa gửi” cho bản nháp. Cột được ghi “Ngày nộp / tạo”.
- Ngày cấp CCCD/chứng chỉ không có trường lưu; ngày cấp giấy khám dùng để tính ExpiryDate nhưng không được lưu riêng. Cột ngày cấp hiển thị “—” kèm giải thích khi trỏ chuột; không suy đoán từ hạn dùng và không thêm trường nhập không được lưu. Form ngày cấp hiện cho phép nhập với giấy khám sức khỏe. Chưa thay đổi DB theo giới hạn task.
- Khu vực hiển thị ward/district/city từ hồ sơ riêng, không suy đoán một vùng làm việc riêng mà API chưa cung cấp.
- Chứng chỉ phải có sẵn trong hồ sơ để chọn; task này không thêm màn hình quản lý chứng chỉ riêng.
- Không có API gửi lại request bị từ chối; tạo yêu cầu mới theo quy tắc backend hiện có.
- SAS là liên kết đọc có thời hạn theo cấu hình hiện có (mặc định 15 phút), chỉ được cấp sau kiểm tra quyền. Không log token/nội dung tài liệu, không trả connection string hay URL blob công khai.

## G. Chạy và kiểm tra Flutter Web

Từ thư mục gốc workspace, mở terminal thứ nhất:

```powershell
dotnet run --project Backend/CareNest_API --launch-profile http
```

API theo launch profile source hiện tại: `http://localhost:5005`. Dùng DB/test environment đã được cho phép; cấu hình Azure qua secret hoặc biến môi trường nếu cần thử file.

Terminal thứ hai:

```powershell
cd Mobile/carenestapp
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5005/api
```

Đăng nhập tài khoản Caregiver test → menu tài khoản → “Yêu cầu xác minh”, hoặc mở `/#/verifications`. Kiểm tra lọc, phân trang, chi tiết và responsive. Family không thấy menu và bị chặn route; anonymous được đưa về đăng nhập.

Chỉ trên môi trường test được phép: chọn “Yêu cầu mới”, chọn loại hồ sơ, tải đủ file và gửi. Thử lỗi định dạng/dung lượng trước, thử tải lại bản nháp khi lỗi upload, kiểm tra thành công trở về danh sách. Dùng Caregiver B kiểm tra không đọc được request/tài liệu của Caregiver A; dùng Moderator kiểm tra API duyệt hiện có. Không sử dụng tài liệu cá nhân thật để kiểm thử.

## H. Chụp ảnh khuôn mặt tùy chọn — 02/11/2026

- Vào tab CCCD → “Chụp ảnh khuôn mặt (tùy chọn)” → “Mở camera”. Camera chỉ khởi tạo sau thao tác này. Nếu có camera trước thì ưu tiên camera trước; nếu không thì dùng camera đầu tiên sẵn có.
- Chọn “Chụp ảnh” để xem trước; camera dừng trong lúc xem ảnh. “Chụp lại” mở camera lại, “Dùng ảnh này” đính kèm ảnh vào form. Có thể “Bỏ ảnh” trước khi gửi; với ảnh đã upload trong bản nháp, nút này dùng API xóa hiện có.
- Chỉ khi bấm “Gửi yêu cầu” thì ảnh mới được tải cùng hồ sơ qua API upload riêng tư. Không cần chụp khuôn mặt để gửi nếu đã đủ ba ảnh CCCD. Đây là ảnh bổ sung để Moderator xem xét, chưa triển khai đối chiếu khuôn mặt tự động hoặc liveness.
- Backend nhận `DocumentType = 6` trên request Identity của chính người gửi. Dùng bảng/cột int tài liệu hiện có; không sửa schema, migration, dữ liệu hoặc production config. JPG/JPEG/PNG tối đa 5 MB; PDF và file không khớp chữ ký bị từ chối.
- Web cần cho phép camera và chạy bằng HTTPS hoặc localhost theo [tài liệu camera_web chính thức](https://pub.dev/packages/camera_web). Plugin [camera của Flutter](https://pub.dev/packages/camera) hỗ trợ camera Web/Android/iOS; phiên bản dùng trong lần này là 0.12.2. Controller dùng `enableAudio: false`.
- Chưa thử chụp qua webcam/điện thoại thật, chưa build/chạy trên thiết bị Android/iOS thật, chưa upload/download Azure thật. Test camera hiện dùng session giả; build Web chứng minh mã biên dịch, không chứng minh driver/quyền camera và cấu hình Azure của thiết bị cụ thể.
- Ảnh form mới trong `Mobile/carenestapp/build/verification-preview/create-1320.png` và `create-390.png` đã được render bằng fixture test; không truy cập webcam hoặc dùng ảnh khuôn mặt người dùng trong lúc kiểm thử.
