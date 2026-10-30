# CareNest — báo cáo rà soát và kế hoạch trước khi sửa

Ngày: 26/10/2026 (Asia/Saigon). Phạm vi: giai đoạn 1–3 theo yêu cầu. **Chưa sửa source code, chưa chạy SQL/migration, chưa commit/push/deploy.**

## 1. Kết luận và phạm vi bằng chứng

Dự án biên dịch được ở Backend/Web và các test hiện có đạt, nhưng chưa đủ bằng chứng để gọi toàn hệ thống ổn định. Những điểm cần ưu tiên là vòng đời phiên đăng nhập, tính nguyên tử khi refresh/tạo booking, phụ thuộc Blob trong chế độ development và sự lệch giữa SQL với model/DTO.

Đã kiểm kê cấu trúc toàn repository, dependency, entry point, controller/route, cấu hình, SQL/migration và test; đọc sâu các luồng auth, onboarding/profile, subscription/payment, booking/agreement, care task, communication/report và tích hợp Web/Mobile. Đây là rà soát theo rủi ro, không phải khẳng định mọi dòng trong mọi module đã được chứng minh đúng. Chưa chạy end-to-end với database/storage/payment/email thật; chưa kiểm thử bằng thiết bị Android/iOS.

Phân loại bằng chứng:

- **Đã xác nhận từ mã/cấu hình:** đường thực thi hoặc bất nhất thể hiện trực tiếp trong source. Không đồng nghĩa đã tái hiện bằng database thật.
- **Đã kiểm chứng bằng lệnh:** kết quả build/test/analyzer của phiên này.
- **Cần kiểm chứng:** phụ thuộc dữ liệu, môi trường triển khai hoặc hành vi đồng thời thực tế.

Thay đổi đã có trước phiên rà soát: `Backend/CareNest_API/Data/CareNestDbContext.cs`, `Backend/CareNest_API/appsettings.json`, thư mục untracked `docs/database-review-20261023/`. Không sửa/hoàn tác các thay đổi đó. Năm sửa mapping đang có sẵn không được tính là công việc sửa của phiên này.

## 2. Kiến trúc, công nghệ và luồng dữ liệu

| Thành phần | Công nghệ/tổ chức | Vai trò |
|---|---|---|
| Backend | ASP.NET Core Web API net8.0; Controllers → Services → Repositories → EF Core DbContext → SQL Server | Xác thực, phân quyền, nghiệp vụ, lưu dữ liệu |
| Web | ASP.NET Core MVC net9.0; Razor Views, Bootstrap/jQuery, JavaScript địa chỉ/bản đồ | Controller Web gọi API qua typed HttpClient; session giữ bộ token phía server |
| Mobile | Flutter/Dart; `features/auth`, `features/profile`, `features/subscription`; `ApiClient`, `SessionStore`, StatefulWidget/FutureBuilder | JSON/multipart API; refresh khi 401; onboarding và thanh toán |
| Database | SQL Server; baseline SQL, dump cập nhật, script Azure SQL, migration SQL thủ công | Quan hệ, PK/FK, unique/filtered index, CHECK/default |
| Test | xUnit + Microsoft.NET.Test.Sdk; Flutter unit/widget/golden tests | Chủ yếu kiểm tra với stub/mock; có test authorization middleware và metadata EF |
| CI | GitHub Actions | Restore/build/test Backend, restore/build Web; chưa có Flutter job |

Backend dùng EF Core/SQL Server 8.0.23, JwtBearer 8.0.23, BCrypt.Net-Next 4.0.3, Azure.Storage.Blobs 12.30.0, Google.Apis.Auth 1.73.0, MailKit 4.16.0, QuestPDF 2024.7.3, ClosedXML 0.105.0, Swashbuckle 6.6.2. Web không có PackageReference ngoài shared framework. Test target net9.0 dù API target net8.0; môi trường/CI phải đáp ứng cả hai. Mobile khai báo Dart ^3.13.3; SDK kiểm tra được là 3.13.5; thư viện chính: http, shared_preferences, file_selector, http_parser, url_launcher.

Luồng chính:

1. Web đăng nhập → API `/api/auth/login` → BCrypt/kiểm tra trạng thái → JWT và refresh token → Web session. Các trang tiếp theo gửi Bearer qua `FamilyApiService`/`CareNestApiClient`.
2. Mobile đăng nhập/onboarding → lưu session → gọi API → 401 thì xoay token và thử lại. `SessionGate` điều hướng theo role và độ hoàn thiện hồ sơ.
3. Family tạo hồ sơ/người cao tuổi/yêu cầu → xét điều kiện gói → moderation → Caregiver tìm và ứng tuyển → Family duyệt → booking/agreement → Caregiver phản hồi → care tasks/evidence/review.
4. Subscription: giá lấy phía server → lưu transaction → tạo lệnh PayOS → callback được kiểm chữ ký/đối soát → kích hoạt subscription. Casso có secure-token riêng. Model có RowVersion và unique index để bảo vệ payment.
5. Chat: REST và SignalR `/hubs/chat`; kiểm tra participant; lưu message SQL; broadcast cho nhóm conversation. Notification được lưu SQL, các hosted service xử lý OTP/subscription/task định kỳ.
6. Avatar development có local fallback; giấy tờ xác minh, minh chứng task và report dùng Azure Blob riêng. Tài liệu nhạy cảm có private container/SAS theo mã đã đọc.
7. Tìm địa chỉ/toạ độ dùng Nominatim; recommendation có embedding qua Azure OpenAI.

Không có bằng chứng cần thay kiến trúc tổng thể. Các đề xuất dưới đây giữ nguyên phân lớp và API công khai, trừ trường hợp cần quyết định riêng được nêu rõ.

## 3. Module và mức hoàn thiện

| Nhóm | Hiện trạng quan sát |
|---|---|
| Auth/role/profile | Có đăng ký, OTP, email/password/Google login, refresh/logout, chọn role, onboarding, avatar |
| Family/Caregiver | Hồ sơ, người cao tuổi, kỹ năng/lịch rảnh, chứng chỉ/xác minh, tìm kiếm/favorite/recommendation |
| Nghiệp vụ chăm sóc | Yêu cầu/moderation, ứng tuyển/liên hệ, booking, agreement/PDF, task/evidence, review |
| Liên lạc/nội dung | Chat, notification, report/moderation, blog/category, FAQ |
| Nội bộ | Controller cho Manager/Admin alias, Moderator, FinanceStaff; quản lý account/master data/plans/announcement/audit/report |
| Mobile | Đã có auth, profile, subscription; chưa có UI nghiệp vụ tìm kiếm, ứng tuyển, booking, care task/chat/review tương đương Web |
| Cấu hình động/hỗ trợ | Có service/interface/repository cho nhiều chức năng chưa được nối controller/DI trong entry point hiện tại; chưa coi là tính năng sử dụng được |

`welcome_screen.dart` còn tự mô tả là màn hình nối tạm. README nói Mobile “to be developed” đã lỗi thời. `AdminSystemConfigurationService.UpdateAsync` lưu DB rồi gọi `configurationProvider.Set`, nhưng provider hiện ném NotSupportedException và không tải SystemSettings. Service này chưa được đăng ký/expose nên đây là **phần chưa tích hợp**, không kết luận có endpoint đang hoạt động bị lỗi 500. Cần quyết định dùng cấu hình deployment hay cấu hình động trước khi nối lại.

## 4. Kết quả kiểm tra thực tế

| Kiểm tra | Kết quả | Giới hạn |
|---|---|---|
| Restore Backend và Web | Thành công | Dùng dependency/cache hiện có; không phải kiểm toán CVE |
| Backend Release build `dotnet build ... -m:1` | **Thành công, 0 warning, 0 error**; API và test assembly biên dịch được | Không khởi động API thật |
| Backend test Release, chạy lại với quyền tiến trình phù hợp | **390 passed, 0 failed, 0 skipped** | Có một test rỗng; không có SQL integration test chứng minh các race dưới đây |
| Web Release build | **Thành công, 0 warning, 0 error** | Chưa có browser E2E/form/role walkthrough |
| Flutter analyze `--no-pub` | **No issues found, exit 0** | Phân tích tĩnh, không chứng minh tích hợp hệ thống |
| Flutter test `--no-pub` | **74 passed, exit 0** | Mock/widget/golden; không thay thế test thiết bị thật |
| Flutter Web release build `--no-pub` | **Thành công, exit 0**, tạo `build/web`; Wasm dry run thành công | Chưa build/test Wasm riêng; không xác nhận Android/iOS release |
| Database thật, Azure Blob, SMTP, Google, PayOS/Casso thật | **Chưa chạy trong phiên này** | Không khởi động API vì hosted service có thể ghi/xóa dữ liệu |

Các lần test .NET ban đầu trong giới hạn môi trường dừng vì testhost/datacollector không kết nối sau 90 giây; chạy lại với quyền phù hợp đã đạt 390 test. Flutter ban đầu không ghi được cache/telemetry SDK; lần chạy thành công được dùng làm kết quả cuối. Đây là hạn chế môi trường, không gán thành lỗi source.

Những phần có bằng chứng tích cực: compilation; test về role/onboarding/profile, avatar validation/development storage, payment signature/idempotency logic, subscription ownership và authorization matrix; test Flutter form/state/retry/subscription. Không suy rộng các kết quả này thành toàn bộ chức năng đã được xác minh end-to-end.

## 5. Lỗi và thiếu sót đã xác nhận từ mã

Không có lỗi **Critical** nào được chứng minh trong phiên này. Các mức High bên dưới là ưu tiên sửa; các kịch bản race vẫn cần test đồng thời trên SQL cô lập để tái hiện thực tế.

### F01 — High: development thiếu Blob làm hỏng cả thao tác không upload

- Vị trí: `Backend/CareNest_API/Program.cs:28–34,210–214`; constructor `Services/VerificationDocumentStorageService.cs`, `CareTaskEvidenceStorageService.cs`, `ReportMediaStorageService.cs`; `CareTaskService.cs:21`, `CaregiverVerificationService.cs:25`, `ReportService.cs:26`.
- Nguyên nhân: chỉ avatar có fallback. Factory singleton BlobServiceClient ném khi connection string rỗng; các storage service khác yêu cầu Blob client ngay trong constructor. Controller/service phải resolve storage trước cả các thao tác đọc/tạo draft/report text không cần Blob. Hosted task service cũng resolve CareTaskService và ghi log lỗi lặp.
- Điều kiện/tác động: Development không cấu hình AzureBlob — một trường hợp entry point chủ động cho phép — gặp lỗi kích hoạt dependency, thay vì chỉ báo thiếu cấu hình khi upload.
- Khắc phục: trì hoãn truy cập Blob đến thao tác thật sự cần storage; cho phép đọc dữ liệu không cần resolve Blob và trả lỗi dịch vụ có cấu trúc cho thao tác bắt buộc storage. Giữ fail-fast production và private/SAS hiện có; không tạo local store cho giấy tờ nhạy cảm một cách tự động.
- Kiểm tra cần bổ sung: resolve/gọi các luồng không upload với Blob rỗng trong Development; upload phải thất bại rõ ràng; production vẫn từ chối cấu hình thiếu. Rủi ro sửa: trung bình, do thay thời điểm kích hoạt dependency.

### F02 — High: đổi/reset mật khẩu không thu hồi phiên cũ

- Vị trí: `Backend/CareNest_API/Services/AuthService.cs:212–213,247–257,437–442`; đối chiếu `Program.cs:292–306`.
- Nguyên nhân: `UpdatePasswordAsync` chỉ đổi hash và SaveChanges. Không revoke refresh token; middleware vẫn chấp nhận session nếu token record còn hiệu lực.
- Tác động: người giữ access/refresh token cũ vẫn tiếp tục truy cập hoặc gia hạn sau reset mật khẩu. Cơ chế revoke đã tồn tại ở logout/đổi role nhưng chưa áp dụng ở đây.
- Khắc phục: cập nhật hash và thu hồi các phiên trong một đơn vị lưu nguyên tử. Đề xuất yêu cầu đăng nhập lại sau đổi/reset; Web/Mobile cần xử lý trạng thái này rõ ràng.
- Kiểm tra: token trước reset không refresh được; access cũ bị middleware từ chối; mật khẩu mới đăng nhập được; rollback nếu lưu thất bại. Rủi ro: trung bình, thay đổi trải nghiệm phiên hiện tại, cần bạn xác nhận chính sách giữ hay kết thúc phiên khi đổi mật khẩu.

### F03 — High: refresh token có thể được dùng đồng thời nhiều lần

- Vị trí: `Backend/CareNest_API/Services/AuthService.cs:151–184,373–394`; `Repositories/RefreshTokenRepository.cs:16–18`; mapping `Data/CareNestDbContext.cs:852–869`.
- Nguyên nhân: đọc IsUsed → kiểm tra → đặt true → tạo token mới; không có khóa/conditional update/concurrency token bảo vệ việc tiêu thụ token. Hai DbContext có thể cùng đọc false trước khi một bên commit.
- Tác động: một refresh token sinh ra nhiều cặp token hợp lệ. Web còn có khả năng refresh song song giữa nhiều request/tab (`AuthSessionService.cs:26–43`).
- Khắc phục: tiêu thụ token nguyên tử và tạo phiên thay thế cùng transaction, ưu tiên khóa hàng/conditional update trên schema hiện có. Web gom refresh theo session và đọc lại credential mới trước khi gọi lại; khóa trong một tiến trình không đủ nếu có nhiều instance.
- Kiểm tra: hai yêu cầu refresh đồng thời chỉ một lần tiêu thụ thành công; thất bại không để token mồ côi; tương thích logout/role change; Web không xóa session mới vì phản hồi cũ. Rủi ro: trung bình, cần SQL integration test cô lập.

### F04 — High: check tạo booking chưa bảo vệ trước yêu cầu đồng thời

- Vị trí: `Backend/CareNest_API/Services/BookingService.cs:35–90`; `Repositories/BookingRepository.cs:25–29,185–188`; `Data/CareNestDbContext.cs:182–216`.
- Nguyên nhân: `HasActiveBookingForCareRequestAsync` và insert không nằm trong vùng khóa/transaction bảo vệ cả điều kiện. Index CareApplicationId chỉ là index thường; không ngăn hai booking cho cùng care request, kể cả qua hai application khác nhau.
- Tác động: hai request có thể cùng qua kiểm tra và tạo booking/agreement trái điều kiện nghiệp vụ đang được service áp dụng.
- Khắc phục: serialize theo CareRequest trước khi đọc điều kiện và ghi booking, ví dụ khóa hàng cha trong transaction. Không đề xuất chỉ thêm unique CareApplicationId vì không chặn hai application khác nhau của một request. Giữ API/schema hiện tại nếu có thể.
- Kiểm tra: double submit và hai application chung request → chỉ một booking hiệu lực; rollback không để agreement mồ côi. Rủi ro: trung bình; cần kiểm tra deadlock và mọi đường ghi booking đang được expose.

### F05 — High: script database không đồng nhất model/API hiện tại

- Vị trí: `Backend/CareNest_API/DTOs/CareTask/CareTaskDtos.cs`; `Data/CareNestDbContext.cs:255–261,290,317,340,1023–1024`; `Database/Migrations/20261001_AddCareTaskTracking.sql:26–27,91,173`; `Database/CareNest_Update_13102026.sql:437,460,478–479,1158`; `Backend/DatabaseScripts/20261020_payment_idempotency.sql:33–65`.
- Xác nhận từ file: DTO/model cho Title 400, Description 2000, CompletionNote/history Note 2000; SQL task tạo các cột tương ứng 200/1000/1000/1000. Service ghi các giá trị đã trim, không có giới hạn thấp hơn. Bản dump cập nhật còn thiếu PaymentProvider và RowVersion mà Transaction model dùng. Script payment nằm riêng ngoài Database/Migrations và không bổ sung PaymentProvider.
- Tác động nếu DB được tạo từ các script cũ/chưa áp đủ: input qua validation bị SQL từ chối; truy vấn Transaction có thể lỗi invalid column; thiếu unique index làm giảm bảo vệ payment. Đây là **lệch file đã xác nhận**, chưa xác nhận DB đang chạy hiện nay có các lỗi đó.
- Khắc phục: chốt baseline và thứ tự migration chính thức; đối chiếu catalog DB development/test được xác nhận; lập migration riêng có preflight/backup/rollback. Đề xuất giữ API hiện có và nới những cột thật sự cần sau duyệt tác động. Không cắt chuỗi, thu hẹp dữ liệu, áp dụng script cũ máy móc hoặc chạy production.
- Kiểm tra: dựng DB cô lập từ quy trình tài liệu; test biên 200/201/400 và 1000/1001/2000; payment có RowVersion/unique index/FK đúng; kiểm tra duplicate trước thêm index. Rủi ro: cao hơn các sửa source, cần phê duyệt database riêng.

### F06 — Medium: mật khẩu mới không hợp lệ làm mất OTP reset hợp lệ

- Vị trí: `Backend/CareNest_API/Services/AuthService.cs:247–257`; `Services/OtpService.cs:40–61`; `DTOs/Auth/PasswordRequests.cs:29–43`.
- Nguyên nhân: ValidateAsync đánh dấu OTP used và SaveChanges trước khi PasswordValidator kiểm tra đủ chính sách. DTO chỉ chặn độ dài tối thiểu, nên chuỗi 8 chữ thường vẫn vào service và tiêu thụ OTP rồi mới bị từ chối.
- Tác động: người dùng sửa mật khẩu cho đúng vẫn phải xin OTP mới; lỗi lưu mật khẩu cũng có thể làm mất OTP.
- Khắc phục: kiểm tra mật khẩu trước khi tiêu thụ OTP; tiêu thụ OTP và ghi mật khẩu/thu hồi phiên trong cùng transaction, với bảo vệ dùng một lần.
- Kiểm tra: mật khẩu sai chính sách không tiêu thụ OTP; hợp lệ chỉ dùng một lần; rollback lỗi DB. Rủi ro: thấp đến trung bình; liên quan F02/F03.

### F07 — Medium: Web xóa phiên khi refresh gặp lỗi kết nối tạm thời

- Vị trí: `UI/CareNest_Web/Services/AuthSessionService.cs:34–43`; `Services/CareNestApiClient.cs` các catch HttpRequestException/TaskCanceledException trong SendAsync.
- Nguyên nhân: mọi `!Success` hoặc thiếu Data đều Clear, kể cả mất mạng, timeout, HTTP 500/503. Client hiện không gán HTTP 503/504 nhất quán cho transport failure.
- Tác động: người dùng bị đăng xuất và mất credential còn hiệu lực khi backend chập chờn; khó phân biệt cần đăng nhập lại với cần thử lại.
- Khắc phục: phân biệt xác thực bị từ chối với lỗi tạm thời; chỉ clear khi có bằng chứng session vô hiệu; giữ credential nhưng không coi request thất bại là đã được xác thực thành công.
- Kiểm tra: 401 kết thúc phiên; timeout/503 cho retry; phục hồi sau lỗi; kết hợp test refresh song song F03. Rủi ro: thấp đến trung bình.

### F08 — Medium: SignalR MarkRead chỉ phát sự kiện, không lưu trạng thái đọc

- Vị trí: `Backend/CareNest_API/Hubs/ChatHub.cs:99–106`; so sánh `Services/CommunicationService.cs` MarkConversationReadAsync và `Repositories/CommunicationRepository.cs:76–99`.
- Nguyên nhân: hub kiểm tra participant rồi phát MessageRead; không cập nhật ReadAt, không kiểm chứng messageId thuộc conversation. REST mark-read có cập nhật SQL.
- Tác động: client chỉ gọi hub sẽ thấy read receipt nhưng tải lại/unread count vẫn chưa đọc; có thể phát sự kiện cho messageId không thuộc conversation.
- Khắc phục: thống nhất đường lưu trạng thái; xác minh message và membership trước khi broadcast. Cần giữ nguyên ý nghĩa đọc một message hay cả conversation, tránh đánh dấu quá rộng khi tái sử dụng service.
- Kiểm tra: reload/unread count đồng nhất; message thuộc conversation khác bị từ chối; gọi lặp không sinh tác dụng phụ. Rủi ro: trung bình do phải xác nhận ngữ nghĩa receipt với client.

### F09 — Medium: không có giới hạn gửi lại OTP ở tầng ứng dụng

- Vị trí: `Backend/CareNest_API/Controllers/AuthController.cs:22,33,99,117`; `Services/OtpService.cs:19–36`; `Program.cs:58–87`.
- Nguyên nhân: rate limiter chỉ định nghĩa/gắn cho gửi message. GenerateAsync vô hiệu mã trước và tạo mã mới mỗi lần; không có resend cooldown/quota. Giới hạn số lần đoán OTP và lockout mật khẩu đã có nhưng không giới hạn số email sinh ra.
- Tác động: gọi resend/forgot/register-pending nhiều lần làm spam email, tốn quota và vô hiệu mã người dùng đang nhập. Không kết luận deployment chắc chắn không có gateway/WAF hạn chế ở ngoài repo.
- Khắc phục: cooldown/quota theo tài khoản/email và nguồn request, không làm lộ thêm trạng thái tài khoản; cân nhắc nhiều instance. Ngưỡng cụ thể cần thống nhất, không tự thay nghiệp vụ.
- Kiểm tra: quá ngưỡng trả 429 và không sinh/vô hiệu thêm mã, người dùng khác không bị chặn chéo, cooldown hoạt động. Rủi ro: trung bình vì tác động UX và cần chọn ngưỡng.

## 6. Nghi ngờ/rủi ro chưa đủ bằng chứng hoặc không phải lỗi đang expose

| Mục | Mức đề xuất | Bằng chứng và việc cần làm |
|---|---|---|
| DB thật còn thiếu cột/index hoặc dữ liệu mồ côi/trùng | High nếu xác nhận | Có báo cáo cũ 23/10 trong docs nhưng không dùng làm trạng thái DB hiện tại; cần catalog/SELECT read-only trên DB development/test đúng đích |
| Booking update/accept và task complete/auto-overdue tranh chấp | High nếu tái hiện | Nhiều đường đọc-modify-save; cần test interleaving và định nghĩa transition trước khi sửa |
| OTP validate/generate đồng thời vượt attempts hoặc dùng hai lần | High nếu tái hiện | Entity OTP không có concurrency guard; cần SQL concurrency test, bao gồm failed attempts và reset |
| Notification lỗi sau khi nghiệp vụ đã commit | Medium | Booking/CareRequest save trước notification; cần fault injection để xác nhận client nhận lỗi dù dữ liệu đã lưu; đề xuất chọn chính sách retry/idempotency trước, không thêm outbox/dependency ngay |
| Google login phát token cho account banned/inactive | Medium | ProcessGoogleLoginAsync thiếu kiểm tra status; JWT middleware chặn account không active, vì vậy chưa chứng minh bypass API. Cần test để tránh trả login success giả và revoke phiên không cần thiết |
| Session JSON mobile hỏng | Low/Medium | SessionStore.read jsonDecode không bắt lỗi; SessionGate đọc trước try, nhưng FutureBuilder có màn hình lỗi/đăng nhập lại nên không kết luận khóa vĩnh viễn ứng dụng |
| Token mobile trong shared_preferences và HTTP development mặc định | Medium, phụ thuộc bản phát hành | Source lưu access/refresh token không có lớp secure store; Android main manifest cho cleartext, API_BASE_URL mặc định HTTP local. Chưa kiểm tra cấu hình release thực tế hoặc thiết bị; lập chính sách release/secure storage riêng trước khi thêm dependency |
| Cấu hình động chưa đồng bộ với SystemSettings DB | Medium, chưa tích hợp | Provider chỉ đọc IConfiguration; Set ném; service ghi DB rồi Set nhưng chưa có controller/DI. Không nối lại trước khi chọn nguồn cấu hình chuẩn |
| Vulnerability dependency/secret trong lịch sử Git | Chưa kết luận | Chưa thực hiện CVE audit online/historical secret scan. Không thấy đủ bằng chứng để tuyên bố toàn repo sạch secret. Chỉ kiểm tra key cấu hình và ẩn giá trị nhạy cảm; development settings bị ignore |
| Dead/duplicate code | Low | Có `UnitTest1.Test1` rỗng; sample weather endpoint; service/interface chưa được nối. Không xóa chỉ dựa vào tên hoặc số tham chiếu, cần xác nhận roadmap/API client ngoài repo |

## 7. Database: điều đã biết và giới hạn

- PK/FK/index/default/check được khai báo trong SQL và mapping; payment model có RowVersion/unique index. Chưa kiểm chứng constraint đang enabled/trusted, dữ liệu không trùng/mồ côi hoặc query plan trên DB hiện tại.
- Repository đang có nhiều nguồn SQL khác tuổi: baseline, Azure, dump cập nhật, migration nghiệp vụ và payment script nằm ở Backend. Không có quy trình baseline-to-current duy nhất được test trong CI.
- Báo cáo cũ `docs/database-review-20261023/` có inventory và đề xuất migration, nhưng là tài liệu có sẵn, có phần chưa commit và trạng thái ngày khác. Không chạy bất kỳ script nào trong thư mục đó và không coi phát biểu “database trống” ngày 23/10 là đúng ngày 26/10.
- Các khác biệt độ dài contract SQL nvarchar(max) so với model 4000 không tự động là lỗi truncation: BookingService có kiểm tra nội dung render. Không thu hẹp cột cho khớp model.
- Các index trùng mục đích hoặc convention index chưa phải bằng chứng chậm; không thêm/xóa index trước khi có truy vấn và dữ liệu đại diện.
- Không mở API thật để smoke test vì hosted services bao gồm OTP cleanup và cập nhật task, có thể gây ghi dữ liệu ngoài ý muốn. Không gọi /health/db vào môi trường chưa xác nhận.

## 8. Kế hoạch sửa sau khi phê duyệt

| Thứ tự | Phạm vi nhỏ | Cách kiểm chứng | Rủi ro/điều kiện |
|---|---|---|---|
| 1 | F02 + F06: password/OTP/session; thống nhất logout sau đổi/reset | Regression tests và transaction/rollback trên DB test | Trung bình; xác nhận chính sách phiên |
| 2 | F03 + F07: refresh nguyên tử; Web xử lý lỗi tạm thời và refresh song song | Hai request đồng thời, rotation/logout và timeout/503/401 | Trung bình; khóa phải đúng khi nhiều tiến trình |
| 3 | F01: dependency storage development | DI smoke tests cho read/draft/text và upload với cấu hình thiếu | Trung bình; không đổi bảo mật storage production |
| 4 | F04: serialize tạo booking theo request | Test hai application/double submit trên SQL cô lập | Trung bình; không đổi API/schema nếu chưa cần |
| 5 | F08 + F09: persistence read receipt và hạn chế OTP | Test membership/message ownership/unread và quota/cooldown | Trung bình; cần thống nhất ngữ nghĩa và ngưỡng |
| 6 | F05: chốt quy trình DB, preflight và migration draft | Dựng DB disposable, so model/SQL, test biên, payment concurrency | Phê duyệt database riêng; không chạy production |
| 7 | CI/tài liệu/test thiếu | Thêm Flutter analyze/test, giữ toàn bộ test hiện có, cập nhật README | Thấp; không thêm dependency nếu không cần |

Sau mỗi nhóm: chạy test liên quan; sau toàn bộ: Backend/Web Release build, full backend tests, Flutter analyze/test và build phù hợp. Không vô hiệu test để đạt. Kiểm tra lại diff, API contract và schema; báo file đổi, lỗi sửa/chưa sửa/chưa xác minh. Không tự commit/push/deploy.

Các việc cần xác nhận khi duyệt: phạm vi nhóm được sửa; chính sách giữ/kết thúc phiên khi đổi mật khẩu; DB development/test cô lập được phép dùng cho kiểm thử SQL. Với database, trước mắt chỉ đề xuất tạo migration để review; mọi áp dụng thật phải có quyết định riêng và kiểm tra đích.

## 9. Thay đổi của phiên này

Chỉ thêm báo cáo này; build/test tạo output/cache cục bộ được ignore. Không chỉnh source/config/SQL nghiệp vụ. Các thay đổi cũ trong working tree được giữ nguyên.
