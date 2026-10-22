# CareNest — Subscription cho Gia đình và Người chăm sóc

Ngày hoàn thiện: 22/10/2026. Workspace: `D:\New folder (2)\SEP490G`.

## 1. Kết quả triển khai

Đã triển khai một module Flutter dùng chung cho hai vai trò, gồm tổng quan gói, quyền lợi mặc định/gói đang sử dụng, so sánh gói động từ API, tạo phiên thanh toán PayOS, kết quả thanh toán, lịch sử giao dịch có phân trang và hủy gói có xác nhận. Bố cục theo hai ảnh tham chiếu, dùng lại màu xanh/cream, font Lato và thương hiệu CareNest; không sao chép menu/chức năng chưa có từ NannyMatch.

Máy chủ quyết định vai trò, giá, thời hạn và khả năng mua. Không cố định số gói, giá mẫu, thời hạn 30 ngày, hay tự tạo bản ghi Free. Gói mặc định được phân biệt với gói người dùng đã đăng ký. Lỗi API không được coi như đã xác nhận Free. Có trạng thái tải, lỗi/thử lại, không có gói, không có giao dịch, đang thanh toán và gói đã hủy/hết hạn.

Phần lưu trữ/hạn mức dùng nghiệp vụ hiện có. Không sửa schema, chạy migration, thêm/sửa danh mục gói, thực hiện thanh toán thật, commit hoặc push.

## 2. Tệp tạo mới

Các đường dẫn dưới đây tính từ workspace trên:

- `Mobile/carenestapp/lib/features/subscription/models/subscription_models.dart`: model và formatter quyền lợi, tiền VNĐ, ngày, trạng thái.
- `Mobile/carenestapp/lib/features/subscription/data/subscription_service.dart`: gọi API bằng ApiClient/JWT hiện có.
- `Mobile/carenestapp/lib/features/subscription/widgets/subscription_components.dart`: panel, badge, danh sách quyền lợi và trạng thái thanh toán dùng chung.
- `Mobile/carenestapp/lib/features/subscription/presentation/subscription_screen.dart`: màn hình ba phần, mua/hủy và phân trang.
- `Mobile/carenestapp/lib/features/subscription/presentation/payment_result_screen.dart`: checkout, QR, link PayOS, xác nhận đã chuyển khoản và theo dõi kết quả.
- `Backend/CareNest_API/DTOs/Subcription/SubscriptionContextResponse.cs`: context người dùng và trang giao dịch.
- `Mobile/carenestapp/test/subscription_feature_test.dart`: 25 kiểm thử riêng cho module; bổ sung kiểm thử 404 nghiệp vụ trong `test/api_missing_endpoint_test.dart`.
- `Mobile/carenestapp/test/goldens/subscription_family.png` và `subscription_caregiver.png`: ảnh đối chiếu giao diện, dùng dữ liệu kiểm thử, không phải danh mục thật.
- `Backend/CareNest_API.Tests/SubscriptionFeatureTests.cs` và `PayOsSignatureTests.cs`: nghiệp vụ, quyền, callback và chữ ký.
- Tệp báo cáo này.

## 3. Tệp sửa và lý do

- `Controllers/SubscriptionController.cs`: thống nhất `/api/subscriptions`, bảo vệ các thao tác riêng tư bằng vai trò Family/Caregiver, thêm context và trang giao dịch; webhook vẫn kiểm tra chữ ký/token riêng.
- `Services/SubscriptionService.cs`: context, phân vai trò, quyền lợi mặc định, kiểm tra mua gói, chặn đường kích hoạt trả phí chưa xác minh, dùng lại phiên chờ, giữ phiên khi lỗi mạng, bổ sung thông tin kết quả và bảo vệ trạng thái.
- `Services/Interfaces/ISubscriptionService.cs`: thêm hai hợp đồng context/trang giao dịch.
- `Repositories/SubscriptionRepository.cs` và interface tương ứng: phân trang theo chủ sở hữu, tải thông tin đăng ký liên quan và khóa giao dịch SQL Server.
- `DTOs/Subcription/SubscriptionPlanResponse.cs`: cờ cấu hình chưa ánh xạ.
- `DTOs/Subcription/SubscriptionPaymentStatusResponse.cs`: số tiền, ngày tạo/hoàn tất, đăng ký liên quan và checkout URL đã lưu.
- `DTOs/Subcription/SubscriptionTransactionResponse.cs`: tên gói và thời hạn liên quan.
- `Services/CaregiverService.cs`: quyền lợi hồ sơ lấy từ metadata, thay việc cố định quyền lợi theo tên Pro/Plus.
- `Helpers/SubscriptionPlanMetadataHelper.cs` và `Repositories/CaregiverProfileRepository.cs`: đồng bộ ưu tiên/huy hiệu trong tìm kiếm Caregiver theo metadata đúng vai trò; giữ fallback sắp xếp cũ chỉ cho gói legacy chưa có metadata có cấu trúc.
- `Mobile/carenestapp/lib/main.dart`: route `/subscriptions` và `/payment-result?transactionId=...`.
- `features/auth/presentation/session_gate.dart`: cho phép đích đến sau xác thực, vẫn giữ kiểm tra role/onboarding trước khi mở trang riêng tư.
- `features/auth/presentation/welcome_screen.dart`: thêm nút “Gói dịch vụ và thanh toán”.
- `core/network/api_client.dart`: giữ thông báo 404 nghiệp vụ từ backend (ví dụ giao dịch không tồn tại), chỉ báo thiếu endpoint khi phản hồi 404 không phải JSON; không thay luồng JWT/refresh.
- `core/network/api_config.dart` và `Backend/CareNest_API/Properties/launchSettings.json`: chuyển cổng phát triển mặc định sang 5006 để tách CareNest khỏi NannyMatch.
- `pubspec.yaml`, `pubspec.lock`, các generated plugin registrant/CMake cho desktop: thêm `url_launcher` 6.3.3 để mở checkout; giữ package/plugin đã có.

Không chỉnh nội dung FamilyProfileForm, CaregiverProfileForm hoặc RoleSelectionScreen trong đợt Subscription. Không thay cấu hình kết nối cơ sở dữ liệu do người dùng đang chỉnh trong appsettings.json.

## 4. Phân vai trò và quyền lợi

| Dữ liệu backend | Gia đình | Người chăm sóc |
| --- | --- | --- |
| MonthlyCareRequestLimit | Số yêu cầu chăm sóc/tháng | Không gán quyền đăng yêu cầu |
| ListingDurationDays | Thời gian hiển thị yêu cầu | Không gán thành thời hạn hồ sơ |
| MonthlyApplicationLimit | Không hiển thị quyền ứng tuyển | Lượt ứng tuyển/tháng; 0 là không giới hạn theo CareApplicationService hiện tại |
| FeaturedBadge | Không tự gán huy hiệu hồ sơ Family | Huy hiệu hồ sơ theo cấu hình |
| SearchPriority | Không tự gán quyền của Caregiver | Quyền ưu tiên tìm kiếm theo cấu hình, đồng bộ sắp xếp Caregiver |
| CanUseRecommendation | Gợi ý người chăm sóc | Gợi ý công việc theo cấu hình |

Hạn mức mặc định lấy từ SubscriptionBenefitResponse phía backend: Family 1 yêu cầu/tháng và hiển thị 7 ngày; Caregiver 2 lượt ứng tuyển/tháng. Đây là hạn mức, không phải số lượt còn lại. Chưa có hợp đồng số dư quota đã dùng/còn lại nên UI không tự bịa số dư.

Quyền lợi hiển thị qua BenefitDisplay, không stringify map/JSON. Chuỗi JSON hoặc khóa chưa ánh xạ được thay bằng thông báo thông tin quyền lợi chưa đầy đủ; cờ này được giữ để không âm thầm bỏ dữ liệu cấu hình. Những cờ hồ sơ Caregiver xuất hiện trong gói Family cũng không được diễn giải thành quyền hồ sơ Family. Không diễn giải contactLimit thành số lượt liên hệ/tháng khi backend chưa có quy tắc đó.

Không có gói nào tự vượt qua xác minh danh tính/chứng chỉ Caregiver.

## 5. API sử dụng

Tiền tố: `/api/subscriptions`.

| Method / đường dẫn | Sử dụng |
| --- | --- |
| GET /context | Vai trò thật, gói hiện tại, quyền lợi mặc định, gói đúng vai trò, điều kiện mua, khả năng PayOS |
| GET /transaction-page?page=1&pageSize=10 | Trang giao dịch của người đăng nhập, HasMore, không lộ metadata chuyển khoản nội bộ |
| GET /history | Lịch sử đăng ký, gồm hủy/hết hạn |
| GET /plans và /plans/{code} | Danh mục công khai hiện có, tiếp tục được giữ |
| GET /me | Hợp đồng gói hiện tại hiện có, tiếp tục được giữ |
| GET /transactions | Hợp đồng lịch sử cũ vẫn được giữ; UI mới dùng bản phân trang |
| POST /create-payment | Chỉ gửi subscriptionPlanId, máy chủ tính tiền/thời hạn |
| GET /payment-status/{id} | Đối soát, trạng thái và thời hạn đã xác nhận; lọc theo chủ sở hữu |
| POST /mark-transferred/{id} | Chỉ ghi nhận chờ đối soát, không kích hoạt gói |
| POST /cancel-current | Hủy gói của chính người dùng |
| POST /subscribe | Chỉ chấp nhận gói có giá thực sự bằng 0; gói trả phí bị từ chối |
| POST /payos/webhook | Kiểm tra HMAC trước khi xử lý |
| POST /casso/webhook | Kiểm tra secure-token trước khi xử lý |

Context và transaction-page là phần bổ sung trực tiếp cho service/repository cũ, không tạo hệ thanh toán thứ hai. URL hiện có được duy trì dưới tiền tố thống nhất với SRS và frontend.

## 6. Luồng thanh toán và tính toàn vẹn

1. Đọc context và chỉ hiển thị gói đúng vai trò.
2. Người dùng xác nhận gói; Flutter gửi ID, không gửi giá/thời hạn/user ID.
3. Backend kiểm tra vai trò trong dữ liệu người dùng, hồ sơ, gói active, gói đang hoạt động và giao dịch đang chờ.
4. Nếu còn gói active, không cho mua gói khác; chưa có nâng cấp giữa kỳ/tính tiền chênh lệch.
5. Cùng một gói đang chờ được dùng lại. Giao dịch đang chờ của gói khác sẽ chặn tạo đơn phải trả tiền thứ hai.
6. Tạo PayOS order bằng giá máy chủ. Hiển thị QR/checkout/thông tin chuyển khoản đúng phản hồi API.
7. “Tôi đã chuyển khoản” chỉ ghi trạng thái chờ xử lý. Mở checkout hoặc query thành công/cancelled trên URL không được coi là bằng chứng thanh toán.
8. Webhook có chữ ký hợp lệ hoặc truy vấn PayOS phía backend mới có thể xác nhận thanh toán. Kiểm tra số tiền, đơn vị tiền khi có, giao dịch đã xử lý/thất bại/hoàn tiền; callback lặp không tạo thêm đăng ký.
9. Nếu gateway bị lỗi mạng/timeout sau khi có thể đã nhận đơn, giữ ID giao dịch chờ để đối soát/dùng lại thay vì tạo đơn mới ngay.
10. FE kiểm tra trạng thái mỗi 5 giây, tối đa 60 lượt; dừng khi đã có kết quả hoặc khi trang đóng/ứng dụng tạm dừng. Có kiểm tra lại thủ công và kiểm tra khi ứng dụng trở lại.
11. Thành công chỉ khi transactionStatus=2 và backend xác nhận đã ghi nhận đăng ký. Trở về màn hình gói sẽ tải lại context và lịch sử.

Repo dùng transaction và sp_getapplock theo người dùng để bảo vệ mua/hủy/đối soát; khóa cấp order code dùng chung tránh trùng mã giữa các người dùng. Khóa dùng cơ chế SQL Server, không thay schema. Quyền lợi ưu tiên/huy hiệu theo metadata không tự làm thay đổi trạng thái xác minh.

## 7. Hủy, hết hạn và trạng thái

Theo chính sách đã được người dùng xác nhận: hủy có hiệu lực ngay, EndDate kết thúc tại thời điểm hủy, không tự hoàn tiền. UI giải thích trước khi gọi API và chỉ cập nhật sau khi máy chủ trả kết quả. Backend hiện không có tự gia hạn hoặc tính tiền chênh lệch.

Trạng thái giao dịch hiện có: 1 chờ thanh toán; 5 chờ xử lý/đối soát; 2 thành công; 3 thất bại hoặc bị hủy/hết hạn; 4 đã hoàn tiền. Backend đang gộp nhiều nguyên nhân vào 3, nên UI dùng nhãn trung thực “Thất bại / đã hủy”, không lấy cancelled=true trên URL để tự quyết định kết quả. Muốn tách chính xác từng nguyên nhân cần bổ sung hợp đồng trạng thái trước.

## 8. Bản chạy local và phát hiện sai backend

Đã xác minh bằng tiến trình Windows: cổng 5005 thuộc `D:\do_an\New folder\Backend\Backend\Nanny_BackEnd\...\Nanny_BackEnd.exe`, không phải CareNest. Danh sách Basic/Premium có role Nanny từ cổng đó không được sử dụng như danh mục CareNest. Không dừng hoặc sửa dịch vụ đó.

CareNest được chạy riêng:

- API: `http://localhost:5006`; Swagger: `http://localhost:5006/swagger`.
- FE: `http://localhost:5201`; vào `http://localhost:5201/#/subscriptions`, hoặc đăng nhập rồi chọn “Gói dịch vụ và thanh toán”.
- Android emulator mặc định dùng `http://10.0.2.2:5006/api`.
- API_BASE_URL vẫn có thể ghi đè; nếu phiên chạy cũ có dart-define trỏ 5005 thì phải đổi sang 5006 và khởi động lại FE.
- Cần đăng nhập bằng tài khoản của CareNest; session/tài khoản NannyMatch không được dùng thay thế.

API CareNest thật hiện trả **0 gói active**. UI sẽ hiện quyền lợi mặc định và thông báo chưa có gói phù hợp, không tự thêm giá từ ảnh mẫu.

## 9. Cấu hình còn cần để thanh toán thật

1. Người có quyền Manager cấu hình gói qua API hiện có `/api/manager/subscription-plans` (hoặc cổng Finance tương ứng): tên, TargetRole Family/Caregiver, Price, DurationDays, Features, Benefits, CanUseRecommendation và IsActive. Không tự chuyển Nanny thành Caregiver hoặc chép dữ liệu từ dự án khác.
2. Cấu hình bí mật backend qua user-secrets/biến môi trường: PayOs:ClientId, PayOs:ApiKey, PayOs:ChecksumKey; không đặt trong Flutter hoặc commit vào repo.
3. Cấu hình PayOs:SuccessUrl và CancelUrl trỏ về route payment-result của FE. Ví dụ local `http://localhost:5201/#/payment-result`; production dùng origin HTTPS của nhóm. Backend tự bổ sung transactionId; hỗ trợ placeholder `{transactionId}` nếu cấu hình sẵn.
4. PayOS cần webhook public HTTPS trỏ về backend CareNest `/api/subscriptions/payos/webhook`. localhost riêng trên máy không thể tự nhận webhook từ gateway; cần môi trường/tunnel do nhóm cấu hình. Casso tương tự với secure token và cấu hình tài khoản nếu sử dụng.
5. Restart backend sau khi bổ sung biến môi trường/secrets. Kiểm tra paymentAvailable của context trước khi thử thanh toán.

Chưa thực hiện thanh toán/chuyển khoản thật vì chưa có gói active và chưa xác nhận cấu hình merchant đầy đủ. Không triển khai gateway giả để thay thế.

## 10. Kiểm chứng đã chạy

- Toàn bộ Flutter: **73 kiểm thử đạt**. Bộ riêng Subscription có 25 kiểm thử; đã chạy lại sau điều chỉnh bố cục và dựng ảnh đối chiếu.
- Toàn bộ .NET: **73 kiểm thử đạt**, không có kiểm thử bỏ qua.
- Flutter analyze: không còn vấn đề.
- Flutter web build: thành công.
- SQL Server thật: kiểm chứng sp_getapplock trong transaction và rollback, không ghi dữ liệu nghiệp vụ.
- Backend thật ở cổng 5006: Swagger có context/transaction-page, danh mục gói trả 0; context không có JWT trả 401.
- Đã xem ảnh tham chiếu hai vai trò, kiểm thử layout 390 px và desktop; giữ nguyên các kiểm thử onboarding/Role Selection đang hoạt động.

Phạm vi kiểm thử thanh toán là unit/HTTP giả lập theo hợp đồng thật, gồm: giá từ server, role sai, gói inactive, xung đột active/pending, API subscribe trả phí bị chặn, tái sử dụng giao dịch, lỗi gateway/mạng, callback lặp/sai tiền/sai currency, giao dịch đã hoàn tiền, chữ ký HMAC bị thay đổi, hủy ngay, phân quyền chủ sở hữu, phân trang, dữ liệu JSON chưa ánh xạ, auth gate và quay về từ checkout. Không thay API production bằng mock.

Chưa chạy kiểm thử tải nhiều instance, thanh toán merchant thật hoặc kiểm tra trên thiết bị Android/iOS vật lý. URL launcher được tích hợp theo package chính thức; ảnh QR dùng URL do backend trả về, theo cơ chế gateway hiện có.

## 11. Thao tác kiểm tra thủ công

1. Mở FE local, đăng nhập tài khoản CareNest Family rồi vào Gói dịch vụ và thanh toán; làm tương tự với Caregiver.
2. Khi chưa có gói active, xác nhận trạng thái mặc định đúng vai trò, có thông báo chưa có gói, không hiện giá mẫu hoặc NannyMatch.
3. Sau khi người quản lý cấu hình gói thật, kiểm tra giá, thời hạn và quyền lợi theo dữ liệu đã duyệt; xác nhận không thấy gói của vai trò kia.
4. Với merchant đã cấu hình, chọn gói, xác nhận và mở checkout/QR. Trước khi có xác nhận backend, gói vẫn chưa active.
5. Thử quay về/cancel trên PayOS: trang phải kiểm tra lại backend, không tự hiện thành công từ URL.
6. Thanh toán theo môi trường kiểm thử được nhóm cho phép; đối chiếu webhook, transaction status, ngày hiệu lực và context khi quay về.
7. Mở lịch sử, đổi trang, kiểm tra mã/số tiền/trạng thái đúng người dùng; thử link giao dịch của tài khoản khác phải bị từ chối.
8. Với gói còn hiệu lực, nút gói hiện tại bị khóa và gói khác bị chặn theo chính sách. Hủy qua xác nhận phải kết thúc gói ngay và không tự đánh dấu hoàn tiền.
9. Kiểm tra điện thoại: tổng quan và thẻ gói xếp dọc; mã giao dịch, nút và nội dung không tràn ngang.

Khi cần khởi động lại (dừng phiên local cũ trước nếu đang chiếm cổng):

```powershell
Set-Location 'D:\New folder (2)\SEP490G'
dotnet run --project Backend/CareNest_API --launch-profile http
```

```powershell
Set-Location 'D:\New folder (2)\SEP490G\Mobile\carenestapp'
flutter run -d chrome --web-port 5201 --dart-define=API_BASE_URL=http://localhost:5006/api
```

## 12. Điểm khác SRS và công việc tiếp theo

- SRS có chỗ nhắc VNPay; code đang có PayOS/Casso. UI chỉ quảng bá PayOS khi backend xác nhận cấu hình đầy đủ.
- SRS mô tả dừng gia hạn; code chưa có tự gia hạn. Đã giữ chính sách hủy ngay theo xác nhận của người dùng.
- Chưa có số dư quota/endpoint refund hoặc nâng cấp giữa kỳ; UI không tạo các quyền hay nút giả cho chúng.
- Vai trò `Nanny` quan sát được thuộc backend dự án khác ở cổng 5005. CareNest thật đang chưa có gói active; cần cấu hình qua quản trị trước khi mua thật.
- Gói legacy chưa có metadata có cấu trúc vẫn cần quản trị rà soát/chuẩn hóa; module không tự cập nhật master data. Gói metadata rõ vai trò mới là nguồn cấu hình cho các quyền ưu tiên mới.
- Cần hoàn tất cấu hình merchant, webhook public và chạy kịch bản merchant thật trước khi nghiệm thu thanh toán thực tế.


### Cập nhật ngày 2026-10-22: lỗi tải gói do thiếu cột

- Đã xác minh CareNestDB thiếu Transactions.PaymentProvider, trong khi entity Transaction và truy vấn tải gói đang sử dụng cột này.
- Sau khi người dùng phê duyệt, đã thực thi docs/sql/20261022_add_transaction_payment_provider.sql: thêm int NOT NULL DEFAULT 0 (legacy/unknown). Không sửa số tiền, trạng thái thanh toán hoặc quyền lợi gói.
- Xác minh cột tồn tại, default 0, không có giá trị null; truy vấn liên kết UserSubscriptions/Transactions đọc cột mới thành công.
- Hiện có 0 gói active. Không thêm dữ liệu gói mẫu.
- Tải lại trình duyệt hiện chuyển về màn hình đăng nhập; chưa xác minh lại trang riêng tư bằng phiên người dùng sau cập nhật.
