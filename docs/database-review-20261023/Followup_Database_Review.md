# Kiểm tra database thật và kế hoạch tích hợp — vòng 2

## Kết luận dựa trên kiểm tra thực tế

Đã truy cập **`Duxgn\SQLEXPRESS / CareNestDB`**, đúng database được người dùng xác nhận trong phiên này. Đã chạy truy vấn catalog và SELECT tổng hợp; không chạy migration, không đổi cấu trúc/dữ liệu, không backup/restore, không khởi động/dừng dịch vụ và không sửa source backend.

Metadata thu lúc **19:36 ngày 23/10/2026**, đếm dữ liệu lúc **19:39**, giờ Việt Nam:

| Nội dung đã kiểm tra thực tế | Kết quả |
|---|---|
| Trạng thái database | ONLINE, truy cập bằng tài khoản Windows hiện có |
| SQL Server | 16.0.1000.6, Developer Edition; instance mang tên SQLEXPRESS |
| Cấu trúc | 50 bảng, 644 cột; 50 PK + 2 unique constraint; 81 FK; 114 index khai báo riêng; 18 CHECK; 115 default |
| Dữ liệu | `COUNT_BIG(*)` trên từng bảng: cả 50 bảng đều 0 dòng, tổng 0 dòng tại thời điểm đọc |
| 11 bảng bổ sung | Cả 11 đã tồn tại; không có bảng thiếu |
| Sai khác với file đính kèm | Thiếu 2 cột thanh toán, 3 index, 1 default; giữ thêm index thanh toán cũ |
| 16 sai khác với EF | Đều được xác nhận trên database thật; ngoài ra EF còn yêu cầu 2 cột thanh toán đang thiếu |
| PK/UQ/FK/CHECK so với file đính kèm | Định nghĩa logic khớp; không phát hiện FK/CHECK disabled hoặc untrusted |
| Mã gateway/payment liên kết bị trùng đang hiệu lực | 0 nhóm, trong bối cảnh bảng hiện trống |
| Subscription hiệu lực trỏ payment không tồn tại | 0; bảng hiện trống |
| Procedure/view/function/trigger nghiệp vụ trong inventory | Không tìm thấy |
| Lịch sử backup trong `msdb` cho tên database này | Không tìm thấy bản ghi qua truy vấn hiện tại; không chứng minh bên ngoài không có file backup |

Số dòng là kết quả tại thời điểm từng SELECT, không phải cam kết dữ liệu sẽ vẫn trống khi triển khai. Chưa dừng writer và chưa áp đặt transaction snapshot lên toàn bộ khảo sát. Cần đọc lại ngay trước triển khai.

Bằng chứng lưu trong [live-schema.json](live-schema.json), [live-data-profile.json](live-data-profile.json), [live-comparison.json](live-comparison.json), [live-verification.txt](live-verification.txt). Chỉ xuất metadata và số liệu tổng hợp; không xuất nội dung hợp đồng, thông tin cá nhân hoặc mã giao dịch từng dòng.

## Nguyên nhân kết nối và cách xử lý

Đã thử lại bằng **cùng tên cấu hình `DUXGN\SQLEXPRESS` và Windows authentication**, kết nối thành công khi chạy công cụ ngoài giới hạn sandbox. Shared Memory `lpc:.\SQLEXPRESS` cũng thành công. Trong sandbox, Service Control Manager bị từ chối truy cập; kết nối Shared Memory trả mã 5 và timeout. Đây là bằng chứng giới hạn môi trường thực thi ảnh hưởng lần kiểm tra trước, không phải bằng chứng database bị mất hoặc mật khẩu sai.

Kiểm tra thực tế khác:

- Hostname local là Duxgn; tên DUXGN phân giải được về địa chỉ local.
- `SQL Server (SQLEXPRESS)` và instance mặc định `SQL Server (MSSQLSERVER)` đều Running. Database CareNestDB xuất hiện trên SQLEXPRESS; truy vấn instance mặc định không thấy CareNestDB trong danh sách trả về. Không chuyển nhầm backend sang instance mặc định.
- `SQL Server Browser` đang Stopped. Registry cho cả hai instance có TCP `Enabled=0`, Shared Memory `Enabled=1`. Đây là cấu hình lưu trên máy; không phải phép thử kết nối từ máy khác.
- Kết nối đúng tên instance vẫn hoạt động cục bộ ngoài sandbox. Vì vậy **không cần đổi connection string, mật khẩu, authentication mode, bật TCP hay khởi động Browser chỉ để xử lý lỗi của phiên kiểm tra này**.

Hướng xử lý khi cần kết nối ở môi trường khác:

1. Thử SSMS/công cụ SQL bằng tài khoản Windows được cấp quyền, với `DUXGN\SQLEXPRESS`, database CareNestDB; kiểm tra `SERVERPROPERTY('ServerName')` và `DB_NAME()` bằng SELECT.
2. Nếu ứng dụng local vẫn lỗi, lấy lỗi từ đúng tiến trình API và xác minh identity chạy ứng dụng, environment/override cấu hình. Kết nối thành công bằng tài khoản hiện tại không chứng minh identity của IIS/service khác cũng có quyền.
3. Nếu API chạy từ container hoặc máy khác, Shared Memory không áp dụng. Khi đó DBA mới lập thay đổi mạng có phê duyệt: TCP cho đúng instance, port xác định và firewall giới hạn nguồn. Không tự bật cổng, không tắt mã hóa/kiểm tra chứng chỉ và không dùng quyền sysadmin để chữa tạm.

Không có bằng chứng cần reset password. Không thực hiện bất kỳ thay đổi dịch vụ hoặc bảo mật nào trong vòng kiểm tra này.

## Đánh giá từng sai khác — đủ 16 mục

Giới hạn `nvarchar(n)` dưới đây tính theo đơn vị UTF-16, không bảo đảm bằng số ký tự hiển thị của mọi chuỗi Unicode. SQL thật đang khớp file đính kèm ở cả 16 mục. Tất cả bảng liên quan đang trống; không có dữ liệu dài cần chuyển đổi tại thời điểm khảo sát, nhưng điều này không thay thế kiểm tra lại trước migration.

| # | Bảng.cột | SQL thật → EF | Đề xuất cụ thể | Tác động/rủi ro và mức cần thiết |
|---:|---|---|---|---|
| 1 | `CareTaskEvidences.FileName` | nvarchar(255) → nvarchar(510), NOT NULL | **Nới SQL lên 510**, giữ NOT NULL | Upload lấy `Path.GetFileName` và không có giới hạn độ dài tương ứng trước lưu. Không cắt giá trị cũ; cần thử tên file Unicode dài. Ưu tiên sửa để tránh request upload hợp lệ thất bại khi ghi DB. |
| 2 | `CareTaskEvidences.MimeType` | nvarchar(100) → nvarchar(200), NOT NULL | **Sửa mapping backend về 100** | Service chỉ sinh `image/jpeg`, `image/png`, `image/webp`, `video/mp4`, đều dưới 100. Không cần nới DB; sửa đồng nhất hợp đồng metadata, không thay dữ liệu. Mức thấp. |
| 3 | `CareTaskEvidences.StorageKey` | nvarchar(500) → nvarchar(1000), NOT NULL | **Giữ SQL 500, sửa mapping backend về 500** | Có unique nonclustered index theo StorageKey. Dạng key hiện tại dài tối đa 144 đơn vị cho `.webp`, không cần 1000. Nới lên 1000 cho phép 2000 byte vượt giới hạn khóa nonclustered 1700 byte với giá trị đủ dài; không chọn cách nới máy móc. Không sửa nội dung key hoặc đường dẫn Blob. |
| 4 | `CareTaskEvidences.StorageProvider` | nvarchar(50) → nvarchar(100), NOT NULL | **Sửa mapping backend về 50** | Service đang gán hằng `AzureBlob`, dài 9. Không cần nới SQL; default hiện tại được giữ. Nếu thêm provider mới sau này phải xét giới hạn riêng. |
| 5 | `CareTaskOccurrences.CompletionNote` | nvarchar(1000) → nvarchar(2000), NULL | **Nới SQL lên 2000**, giữ NULL | DTO cho phép 2000 và service ghi trực tiếp; request 1001–2000 hiện có thể bị DB từ chối. Nới cùng mục 7 để cả occurrence và history lưu được. Không cắt dữ liệu cũ. Ưu tiên cao. |
| 6 | `CareTaskStatusHistories.ActionType` | nvarchar(50) → nvarchar(100), NOT NULL | **Sửa mapping backend về 50** | Luồng đã đọc sinh `Created`, `Completed`, `Missed`, `Overdue`; không nhận tên action tùy ý từ client ở luồng này. Chưa có nhu cầu 100. Không đổi tên action đã lưu. |
| 7 | `CareTaskStatusHistories.Note` | nvarchar(1000) → nvarchar(2000), NULL | **Nới SQL lên 2000**, giữ NULL | Service chép CompletionNote vào lịch sử. Chỉ nới mục 5 vẫn có thể làm toàn bộ SaveChanges thất bại do Note còn ngắn. Không cắt dữ liệu. Ưu tiên cao. |
| 8 | `CareTaskTemplates.Description` | nvarchar(1000) → nvarchar(2000), NULL | **Nới SQL lên 2000**, giữ NULL | DTO Create/Update cho 2000; Normalize chỉ trim, không giới hạn 1000. Không cắt dữ liệu; tránh lỗi tạo/cập nhật công việc. |
| 9 | `CareTaskTemplates.ScheduledEndTime` | time(0) → time mặc định scale 7, NULL | **Đề xuất SQL `time(7) NULL`** | API dùng TimeOnly và kiểm tra start < end, chưa cấm phần lẻ giây. Occurrence UTC được tính trước khi lưu template; làm tròn time(0) có thể khiến giờ template và occurrence khác nhau. Nâng scale giữ giá trị giây cũ; không lấy lại được phần lẻ đã mất. Xét CHECK phụ thuộc và thử nghiệm trước. |
| 10 | `CareTaskTemplates.ScheduledStartTime` | time(0) → time mặc định scale 7, NOT NULL | **Đề xuất SQL `time(7) NOT NULL`** | Xử lý cùng mục 9. Không đổi timezone hoặc chuyển UTC ở hai cột này. Tăng độ chính xác có thể tăng dung lượng/khóa khi ALTER; không hứa là thao tác tức thì. Nếu nghiệp vụ chỉ cho phút/giây, phương án khác phải sửa cả validation và mapping backend, không chỉ sửa mapping để che làm tròn. |
| 11 | `CareTaskTemplates.TimeZoneId` | nvarchar(100) → nvarchar(200), NOT NULL | **Sửa mapping backend về 100**, giữ SQL/default | DTO đã giới hạn 100, service dùng `TimeZoneInfo.FindSystemTimeZoneById`, default `SE Asia Standard Time`. Kiểm tra ID chuẩn sau resolve không vượt giới hạn; không viết lại timezone dữ liệu cũ. Không có nhu cầu nới chỉ để khớp model. |
| 12 | `CareTaskTemplates.Title` | nvarchar(200) → nvarchar(400), NOT NULL | **Nới SQL lên 400**, giữ NOT NULL | DTO Create/Update cho 400. Request 201–400 có thể qua validation nhưng DB từ chối. Nới không cắt dữ liệu. |
| 13 | `Contracts.ContractContent` | nvarchar(max) → nvarchar(4000), NOT NULL | **Giữ nguyên hiện tại; không thu hẹp SQL** | `BookingService.RenderContractContent` chủ động từ chối nội dung sau render >4000. SQL rộng hơn không gây lỗi cắt dữ liệu trên đường ghi đang xét; EF có thể đọc chuỗi dài. Đây là khác biệt có thể chấp nhận có chủ đích. Không cần sửa để tích hợp thanh toán. Nếu muốn model phản ánh max, chỉ thay mapping sau phê duyệt và vẫn giữ validation 4000 theo nghiệp vụ. |
| 14 | `CustomerSupportRequests.Category` | nvarchar(50) → nvarchar(100), NOT NULL | **Nới SQL lên 100**, giữ NOT NULL | DTO cho 100. Hiện có thể từ chối request hợp lệ ở DB. Không cắt dữ liệu. |
| 15 | `CustomerSupportRequests.RelatedEntityType` | nvarchar(50) → nvarchar(100), NULL | **Nới SQL lên 100**, giữ NULL | DTO cho 100; sửa SQL giữ hợp đồng API hiện có. Không thay ID hoặc quan hệ của ticket. |
| 16 | `CustomerSupportRequests.Subject` | nvarchar(200) → nvarchar(400), NOT NULL | **Nới SQL lên 400**, giữ NOT NULL | DTO cho 400. Nới tránh lỗi ghi ticket, không cắt dữ liệu. |

Phương án ưu tiên: **10 cột sửa ở SQL, 5 mapping sửa ở backend, 1 khác biệt giữ có chủ đích**. Đây là đề xuất để phê duyệt, chưa áp dụng. Nới 8 cột chuỗi và 2 cột time giữ nguyên nullability. Không có đề xuất thu hẹp cột database, cắt chuỗi, backfill nghiệp vụ hoặc sửa đường dẫn Blob.

Điểm cần chú ý khi triển khai:

- `HasMaxLength` là metadata mapping, không tự thay thế kiểm tra đầu vào. Với 5 mapping nội bộ, kiểm tra generator/ID chuẩn và bổ sung kiểm tra biên phù hợp trong phạm vi được duyệt; không nói rằng chỉ đổi mapping sẽ chặn mọi chuỗi vượt giới hạn ở runtime.
- Không dùng dump 22/10 làm chuẩn tuyệt đối cho các giới hạn ngắn hơn DTO/API. Một phần thay đổi cần thiết chính là sửa sự lệch đã tồn tại trước đó.
- Theo Microsoft, khóa nonclustered bị giới hạn 1700 byte; `nvarchar(1000)` không có nghĩa mọi giá trị 1000 đơn vị sẽ ghi được vào index này. [Giới hạn SQL Server](https://learn.microsoft.com/sql/sql-server/maximum-capacity-specifications-for-sql-server).
- Nới một số cột chuỗi nằm trong index được SQL Server hỗ trợ nhưng vẫn phải xét constraint, statistics và dependency thực tế; không tự bỏ index/constraint để ép ALTER chạy. [ALTER TABLE](https://learn.microsoft.com/en-us/sql/t-sql/statements/alter-table-transact-sql?view=sql-server-ver17).

## 11 bảng bổ sung: kết quả trên database thật

| Bảng | Tồn tại | Số dòng chính xác lúc kiểm tra | Hành động đề xuất |
|---|---|---:|---|
| CareTaskTemplates | Có | 0 | Không tạo lại; xét 5 cột trong bảng 16 mục |
| CareTaskOccurrences | Có | 0 | Không tạo lại; xét CompletionNote |
| CareTaskEvidences | Có | 0 | Không tạo lại; xét FileName và mapping nội bộ |
| CareTaskStatusHistories | Có | 0 | Không tạo lại; xét Note và ActionType |
| ContractScheduleSlots | Có | 0 | Giữ nguyên |
| CustomerSupportRequests | Có | 0 | Không tạo lại; nới 3 cột đã nêu sau duyệt |
| CustomerSupportRequestNotes | Có | 0 | Giữ nguyên |
| Permissions | Có | 0 | Không seed tự động |
| RolePermissions | Có | 0 | Không tự gán quyền |
| UserAccountStatusHistories | Có | 0 | Giữ nguyên; không tự tạo lịch sử |
| RoleConsolidationUserRoleBackup | Có | 0 | Không chạy lại migration hợp nhất quyền |

Danh sách 11 bảng trước đây được tính so với baseline cũ 39 bảng. **Không phải 11 bảng đang thiếu trên database này.**

## Rà soát script Database_Migration_Safe.sql

Đã đọc lại script, đối chiếu DDL động và kiểm tra cú pháp/tĩnh. **Không có DROP, TRUNCATE, DELETE, UPDATE, INSERT dữ liệu nghiệp vụ, đổi tên bảng/cột, ALTER COLUMN, ALTER DATABASE hoặc lệnh khôi phục đè database.** INSERT duy nhất là vào table variable để so metadata. Script không nhập seed, gán role, thu hồi token hoặc sửa mã gateway.

Các tác động nếu được duyệt và bật gate:

| Thao tác | Bảo toàn dữ liệu / giới hạn |
|---|---|
| Thêm PaymentProvider int NOT NULL default 0 nếu thiếu | Nếu bảng có dòng, sẽ khởi tạo giá trị 0 cho dòng cũ: đây là tác động dữ liệu cần chấp thuận riêng, không gọi là hoàn toàn không ghi dữ liệu. Gate riêng đang là 0; bảng hiện trống nhưng phải đọc lại lúc triển khai. |
| Thêm RowVersion rowversion NOT NULL | SQL tạo token kỹ thuật cho dòng cũ nếu có. Không sửa Amount/Status nhưng thay đổi cấu trúc/metadata dòng, có thể phát sinh khóa/log. |
| Thêm default nếu chưa có | Không ghi đè default khác; dừng nếu default hiện có không phù hợp. |
| Tạo 3 index nếu chưa có | Không sửa/xóa dòng trùng; dừng nếu có duplicate. Unique index sẽ thay đổi việc chấp nhận ghi trùng trong tương lai. |
| Giữ index payment không unique cũ | Không bỏ index hoặc làm mất đường truy vấn cũ; chấp nhận chi phí duy trì index dư cho đến khi đánh giá riêng. |

Các gate thực thi/phê duyệt vẫn giữ giá trị chặn mặc định; server dự kiến vẫn chưa điền. Transaction + TRY/CATCH + `XACT_ABORT` phục vụ rollback khi lỗi, có timeout khóa và khóa ghi hai bảng tài chính khi kiểm tra/tạo index. Kiểm tra tên, định nghĩa và trạng thái index giúp tránh ghi đè cấu trúc khác. Baseline 644 cột hiện khớp database thật.

**Giới hạn cần giữ rõ:** chưa thực thi migration kể cả trên bản sao, chưa chứng minh rollback/idempotency runtime. Khóa phối hợp migration không thay thế dừng tất cả writer. Cần đánh giá tài nguyên trước khi chạy. Sau khi đã nới các cột thuộc nhóm 16 sai khác, baseline kiểm tra chính xác trong script thanh toán cũ có thể dừng vì schema khác: do đó thử/chạy delta thanh toán trước, chạy lần hai để kiểm tra idempotency, rồi mới migration tương thích; hoặc chuẩn bị bản script thống nhất sau phê duyệt. Không vô hiệu hóa baseline để ép chạy.

Đã sửa **file kiểm chứng**, không sửa backend: bổ sung SET options phiên cần cho XML metadata, gồm `QUOTED_IDENTIFIER ON`. Lần chạy kiểm chứng đầu gặp lỗi SELECT do thiếu option; chạy lại toàn bộ đã thành công. SET options này chỉ áp dụng connection kiểm tra, không đổi cấu hình lưu của database. Không chạy `Database_Migration_Safe.sql` để thử gate trên database thật.

## Đối chiếu thanh toán với backend

| Thành phần | Thực tế DB | Yêu cầu source và kết luận |
|---|---|---|
| Transactions.PaymentProvider | Thiếu | Model có int/default 0; tạo phiên PayOS gán 1, callback Casso gán 2; FinanceReport group/filter theo cột này. Cần thêm để model khớp DB. |
| Transactions.RowVersion | Thiếu | Model `.IsRowVersion()`, service bắt `DbUpdateConcurrencyException`; thiếu token làm thao tác EF với Transaction có nguy cơ lỗi SQL. Cần thêm, không thay bằng cột binary thường. |
| UX_Transactions_PaymentGatewayTransactionId | Thiếu | Cần unique WHERE gateway ID không NULL và IsDeleted=0. Khóa ứng dụng và generator không thay thế ràng buộc toàn DB. |
| UX_UserSubscriptions_PaymentTransactionId | Thiếu | Cần unique WHERE payment ID không NULL và IsDeleted=0 để một payment không kích hoạt nhiều subscription chưa xóa mềm. Không dùng Status để thay filter đang có trong model. |
| IX_Transactions_FinanceReport | Thiếu | Index `(PaymentProvider,Status,CompletedAt)` filtered theo IsDeleted. Phù hợp model/script tài chính; cần kiểm chứng execution plan vì repository còn lọc CreatedAt và Type, không hứa tăng tốc mọi báo cáo. |
| Các cột còn lại của Transactions | 13 cột hiện có khớp file | Amount decimal(18,2), ID/user/gateway/status/type/ngày/audit được giữ nguyên. Không quy đổi tiền hay viết lại mã gateway. |
| UserSubscriptions và SubscriptionPlans | Bảng/cột có sẵn; không thấy khác schema với file đính kèm ở hai bảng này | Giữ FK tới Users/Transactions/SubscriptionPlans; không sửa giá, ngày hiệu lực, Features hoặc trạng thái gói. |
| Gói dịch vụ / role / người dùng | Tất cả hiện chưa có dữ liệu | Schema đúng vẫn chưa làm hệ thống bán gói/đăng nhập được. Cần dữ liệu nghiệp vụ được phê duyệt riêng, không dùng seed tài khoản thử để giải quyết. |

Đã rà luồng khóa per-user bằng `sp_getapplock`, cấp mã order, callback lặp, kiểm tra số tiền, gán provider và activation liên kết PaymentTransactionId. Các GET đọc lịch sử/trạng thái trong service có thể kèm expire/cập nhật dữ liệu, nên **không gọi API thật để kiểm tra chỉ đọc**; chỉ dùng SQL SELECT và test giả lập.

**31 test đạt, 0 lỗi**, gồm 3 test mapping idempotency/concurrency và 28 trường hợp feature subscription, cổng thanh toán/repository giả lập. Chứng từ: [payment-model-and-feature-review.trx](test-results/payment-model-and-feature-review.trx). Chạy trong sandbox ban đầu bị lỗi testhost IPC, không tạo kết quả test đạt; lần chạy ngoài giới hạn đó đạt đầy đủ. Không mở connection DB trong các test được chọn và không gọi PayOS/Casso thật. Các test này không chứng minh race condition ở SQL Server, rollback hoặc callback đồng thời trên DB thật; phần đó thuộc rehearsal sau duyệt.

## Kế hoạch tích hợp và khôi phục cụ thể

| Giai đoạn | Công việc, điều kiện hoàn thành | Phê duyệt trước khi làm |
|---|---|---|
| 1. Chốt phạm vi | Xác nhận target đã nhận; chọn 10 thay đổi SQL, 5 mapping backend và giữ ContractContent như đề xuất. Tách dữ liệu nghiệp vụ/role khỏi DDL. Chốt thời gian dừng ghi và tiêu chí dừng triển khai. | Người dùng duyệt phạm vi SQL và source riêng; chưa có trong phiên này |
| 2. Chuẩn bị bản triển khai | Tạo migration tương thích có điều kiện cho 10 cột, giữ nguyên nullability; đánh giá dependency của 2 cột time và kiểm tra index. Chuẩn bị patch 5 mapping để review; chưa đưa vào backend đang chạy. Không tự cập nhật snapshot/seed cũ hàng loạt. | Duyệt tạo patch source nếu muốn thực hiện bước này |
| 3. Sao lưu | DBA chọn đường dẫn mới có timestamp, không ghi đè file; full COPY_ONLY có CHECKSUM. Đọc trạng thái recovery/log chain hiện tại; FULL recovery không tự chứng minh có log backup hợp lệ. Giữ source revision, cấu hình và bản schema trước thay đổi. Backup không bao gồm file Azure Blob: giữ nguyên storage và đánh giá chính sách backup riêng. | Duyệt thao tác backup, nơi lưu và quyền truy cập backup; chưa thực hiện |
| 4. Thử khôi phục | VERIFYONLY/CHECKSUM, rồi restore thật thành database tên mới, tách biệt bản gốc, không WITH REPLACE. Chạy kiểm tra toàn vẹn trên bản sao và xác minh số dòng/schema/constraint. Không chỉ tin VERIFYONLY là đủ. | Duyệt tạo database thử và tài nguyên; chưa thực hiện |
| 5. Rehearsal | Trên bản sao: chạy payment migration, chạy lại xác nhận không tạo trùng; thử trường hợp duplicate/tên index xung đột để đảm bảo dừng; áp dụng migration 10 cột và patch backend đã duyệt. Dùng dữ liệu kiểm thử tổng hợp chỉ trong bản sao, tách khỏi dữ liệu thật. | Duyệt migration/ghi test trên bản sao |
| 6. Kiểm thử | 8 cột chuỗi kiểm tra old limit, old+1, new limit, new+1; test Unicode và NULL/NOT NULL. Hai cột time kiểm tra phần lẻ, start/end sát nhau, serialize/reload, occurrence UTC. StorageKey kiểm tra định dạng thực <=500, uniqueness, duplicate, soft-delete. Contract >4000 phải bị từ chối có kiểm soát theo luồng hiện tại. | Chỉ chạy trong môi trường thử đã duyệt |
| 7. Kiểm thử thanh toán | Hai connection/API worker cùng callback; callback lặp, sai số tiền/currency, khác user, đơn bị hủy/hoàn, gateway timeout, gói inactive và Casso/PayOS. Mỗi payment chỉ kích hoạt một gói; kiểm tra provider, số tiền, rowversion và báo cáo. Dùng mock/sandbox provider, không thanh toán thật. | Duyệt môi trường thử; không dùng credential/callback thật |
| 8. Triển khai đích | Dừng writer gồm API/worker/callback; giữ khả năng tiếp nhận hoặc phát lại callback có kiểm soát. Đọc lại schema/số dòng/duplicate, lấy backup phù hợp tại cutover. Chạy payment delta trước các thay đổi cột; deployment source theo cùng phạm vi đã kiểm thử. Chỉ bật gate bằng đúng fingerprint server/database. | **Phê duyệt cuối cùng riêng trước migration thật** |
| 9. Xác nhận và mở ghi | Kiểm tra lại dữ liệu đếm/tổng, metadata, FK/CHECK trusted, query/model tương thích, index và smoke test đã cho phép. Vì schema đã nới khác dump, phân loại các cảnh báo so dump là thay đổi mong đợi; 15 sai khác đã xử lý phải khớp target mới, ContractContent là ngoại lệ ghi nhận. Ghi baseline mới cho lần sau. | Chấp nhận kết quả trước mở lại writer |

Phương án phục hồi không xóa dữ liệu:

- Nếu lỗi trước COMMIT, rollback transaction theo script; giữ writer dừng và xác minh lại schema/dữ liệu. Lỗi kết nối khi COMMIT có thể làm trạng thái không rõ: reconnect và kiểm tra metadata trước khi quyết định chạy lại, không mặc định đã rollback.
- Nếu lỗi ứng dụng sau COMMIT nhưng chưa mở ghi, ưu tiên sửa tiến với thay đổi chỉ bổ sung hoặc rollback phiên bản source theo ma trận tương thích đã thử. Không tự bỏ RowVersion/index/cột hoặc thu hẹp chuỗi để quay về.
- Khi cần restore, khôi phục backup thành **database tên mới**, xác minh dữ liệu rồi mới đề nghị chuyển connection ở bước riêng. Không ghi đè CareNestDB gốc. Trước khi chuyển phải giữ nguyên cả database lỗi để đối chiếu/thu hồi.
- Nếu đã có ghi mới, không chuyển thẳng về backup cũ: phải giữ các ghi phát sinh, xử lý log/tail-log khi đủ điều kiện và đối soát mã payment/callback. Không chấp nhận rollback bằng cách bỏ các giao dịch mới. Chốt RPO/RTO sau rehearsal; chưa có căn cứ cam kết số phút cụ thể.

## Những gì cần phê duyệt và những gì chưa thực hiện

1. **SQL thanh toán:** thêm 2 cột, 1 default và 3 index; giữ index cũ. Nếu lúc triển khai đã có giao dịch, duyệt riêng khởi tạo PaymentProvider=0 và giá trị RowVersion kỹ thuật. Không tự phân loại PayOS/Casso lịch sử.
2. **SQL tương thích:** 8 lần nới chuỗi + 2 lần nâng time scale, sau khi kiểm tra dependency trên bản sao; không thu hẹp ContractContent hoặc StorageKey.
3. **Backend:** 5 mapping MimeType=100, StorageKey=500, StorageProvider=50, ActionType=50, TimeZoneId=100; validation liên quan nếu cần phải xuất thành patch cụ thể để review. Chưa sửa source.
4. **Backup/rehearsal:** đường dẫn backup mới, tên database thử, dung lượng, dữ liệu test và cửa sổ triển khai. Chưa backup/restore hoặc tạo database thử.
5. **Dữ liệu nghiệp vụ:** danh sách role, quyền, gói, giá và cấu hình cần có cho database đang trống. Không nhập toàn bộ seed dev, không tạo tài khoản/mật khẩu mẫu. Đây là hạng mục riêng khỏi tích hợp cấu trúc.
6. **Phê duyệt thực thi cuối:** chỉ sau khi xem patch, script target mới, kết quả rehearsal và phương án phục hồi. Việc xác nhận đúng database trong phiên này **không phải phê duyệt migration**.

Kết quả hiện tại: đã xác minh database thật và xây dựng phương án; chỉ file báo cáo/công cụ kiểm tra và SET options trong script verify được cập nhật. Database, dịch vụ, mật khẩu, bảo mật, connection string và source nghiệp vụ chưa bị thay đổi.
