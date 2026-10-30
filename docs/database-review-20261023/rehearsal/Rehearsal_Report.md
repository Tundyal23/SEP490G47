# Kết quả chuẩn bị và kiểm thử đồng bộ CareNest

## Trạng thái: chưa được triển khai thật

**Đã dừng triển khai tiếp theo vì 1 kiểm thử nghiệp vụ quan trọng thất bại.** Backend dùng `CareTaskRepeatPattern.Weekly = 3`, còn CHECK `CK_CareTaskTemplates_RepeatPattern` của database chỉ chấp nhận `0, 1, 2`. Kiểm thử thực tế ghi lịch Weekly qua EF bị SQL Server từ chối. Không tự sửa enum/CHECK để biến test thành đạt; cần duyệt phương án xử lý và chạy lại trước khi đề xuất triển khai thật.

Những phần đã đạt: full backup và hai lần restore độc lập; migration thanh toán và 10 cột tương thích trên bản thử; 5 mapping backend; toàn bộ 390 unit test; 6 kiểm thử thanh toán/SQL; 10 kiểm thử biên chuỗi, time và hợp đồng; chạy lại migration không tạo trùng hoặc đổi số dòng.

**CareNestDB gốc không nhận bất kỳ migration hoặc DML nghiệp vụ nào.** Đối chiếu trước/sau cùng 50 bảng, 644 cột và số dòng chính xác bằng 0. Backup tạo bản ghi lịch sử trong msdb; không thay đổi cấu trúc/dữ liệu ứng dụng của CareNestDB. Không sửa connection string, mật khẩu, quyền, dịch vụ hoặc cấu hình bảo mật. `appsettings.json` có thay đổi của người dùng từ trước, được giữ nguyên.

## Backup và các database riêng

| Hạng mục | Kết quả |
|---|---|
| Database gốc | `Duxgn\SQLEXPRESS / CareNestDB` |
| Bản thử đã migration | `CareNestDB_Rehearsal_20261023_202657` |
| Bản chứng minh phục hồi nguyên trạng | `CareNestDB_RestoreProof_20261023_202657` |
| Backup | `C:\Program Files\Microsoft SQL Server\MSSQL16.SQLEXPRESS\MSSQL\Backup\CareNestDB_COPYONLY_20261023_202657.bak` |
| Loại backup | Full COPY_ONLY, CHECKSUM, COMPRESSION; file mới, không INIT/FORMAT/ghi đè |
| Thời gian server ghi nhận | 23/10/2026 20:27:20 |
| Backup size / compressed size trong msdb | 5.193.728 / 657.379 byte |
| Xác minh | VERIFYONLY + CHECKSUM đạt; `has_backup_checksums=1`, `is_copy_only=1`, `is_damaged=0` |
| Khôi phục | Hai database tên/file MDF/LDF mới, không WITH REPLACE; CHECKDB trên cả hai không báo lỗi |
| Đối chiếu bản restore thứ hai | Toàn bộ định nghĩa 50 bảng và số dòng bằng bản gốc trước backup |

Chỉ SQL Server service được dùng để đọc/ghi file backup trong thư mục mặc định. Tài khoản công cụ không có quyền đọc trực tiếp file đó để tính SHA-256; không thay ACL để vượt quyền. Khả năng dùng backup đã được xác minh qua SQL Server và hai lần restore thật. Các file bằng chứng trong workspace có hash riêng tại `evidence-hashes.json`.

Lần chuẩn bị restore đầu gặp lỗi batch do tham chiếu tên database trước khi nó được tạo; script bị lỗi biên dịch trước khi RESTORE chạy. Đã tách batch đúng và restore thành công. Đây là lỗi chuẩn bị công cụ đã xử lý, không phải lỗi dữ liệu/backup. Không restore đè bất kỳ database hiện hữu nào.

## Xác nhận baseline và dependency

Trước migration, bản sao khớp nguyên trạng với database gốc: 50 bảng, 644 cột, 50 PK, 2 UQ, 81 FK, 114 index khai báo riêng, 18 CHECK và 115 default. Cả 11 bảng từng được gọi là bổ sung đã có, không tạo lại.

Dependency thanh toán được kiểm tra qua catalog và source:

- `Transactions.UserId` → `Users.Id`.
- `UserSubscriptions.PaymentTransactionId` → `Transactions.Id`.
- `UserSubscriptions.SubscriptionPlanId` → `SubscriptionPlans.Id`.
- `UserSubscriptions.UserId` → `Users.Id`.
- Các filter index theo `IsDeleted` được giữ. Không thấy procedure/view/function/trigger nghiệp vụ cần thay đổi trong baseline này.
- `CK_CareTaskTemplates_TimeRange` phụ thuộc cả ScheduledStartTime và ScheduledEndTime. Script tương thích lưu/kiểm tra đúng định nghĩa, tái tạo CHECK trong cùng transaction khi nâng scale, dùng WITH CHECK, không để constraint disabled/untrusted. Không bỏ FK hoặc index thanh toán cũ.

Kết quả preservation được kiểm tra bằng so sánh metadata và COUNT_BIG trên từng bảng, không chỉ dựa vào số lượng bảng. Bản gốc đang trống nên không thể dùng số liệu này để hứa hiệu năng/khóa trên database có nhiều dữ liệu.

## Những thay đổi đã thực hiện trên bản thử

### Thanh toán

- Thêm `Transactions.PaymentProvider int NOT NULL`, default 0; không suy diễn lại provider lịch sử.
- Thêm `Transactions.RowVersion rowversion NOT NULL`.
- Thêm `IX_Transactions_FinanceReport` theo `(PaymentProvider, Status, CompletedAt)`, filtered `IsDeleted=0`.
- Thêm unique filtered index `UX_Transactions_PaymentGatewayTransactionId` và `UX_UserSubscriptions_PaymentTransactionId`, đúng filter khác NULL và `IsDeleted=0`.
- Giữ `IX_UserSubscriptions_PaymentTransactionId` cũ. Bản thử có 117 index khai báo riêng: 114 cũ + 3 mới; dump chỉ có 116 vì không giữ index cũ này.

### Cột tương thích

| Bảng.cột | Đích đã áp dụng |
|---|---|
| CareTaskEvidences.FileName | nvarchar(510) NOT NULL |
| CareTaskOccurrences.CompletionNote | nvarchar(2000) NULL |
| CareTaskStatusHistories.Note | nvarchar(2000) NULL |
| CareTaskTemplates.Description | nvarchar(2000) NULL |
| CareTaskTemplates.Title | nvarchar(400) NOT NULL |
| CustomerSupportRequests.Category | nvarchar(100) NOT NULL |
| CustomerSupportRequests.RelatedEntityType | nvarchar(100) NULL |
| CustomerSupportRequests.Subject | nvarchar(400) NOT NULL |
| CareTaskTemplates.ScheduledStartTime | time(7) NOT NULL |
| CareTaskTemplates.ScheduledEndTime | time(7) NULL |

Không đổi nullability, không cắt dữ liệu và không đổi timezone. ContractContent vẫn `nvarchar(max)`; backend giữ mapping/giới hạn nghiệp vụ 4000 ký tự như đã duyệt.

### Backend trong workspace kiểm thử

Chỉ sửa source nghiệp vụ tại `Backend/CareNest_API/Data/CareNestDbContext.cs`:

| Mapping | Cũ → mới |
|---|---|
| CareTaskTemplate.TimeZoneId | 200 → 100 |
| CareTaskEvidence.MimeType | 200 → 100 |
| CareTaskEvidence.StorageKey | 1000 → 500 |
| CareTaskEvidence.StorageProvider | 100 → 50 |
| CareTaskStatusHistory.ActionType | 100 → 50 |

Chưa deploy/restart API. Không sửa enum RepeatPattern, quy trình thanh toán, validator hợp đồng, appsettings hoặc secrets. Các test SQL dùng connection riêng qua biến môi trường của tiến trình test và chốt cứng tên bản thử + extended property nhận diện; không đọc connection string của ứng dụng.

## Kết quả test

| Bộ kiểm thử | Tổng | Đạt | Lỗi |
|---|---:|---:|---:|
| Toàn bộ unit test backend hiện có | 390 | 390 | 0 |
| Integration SQL thanh toán | 6 | 6 | 0 |
| Biên chuỗi, time, hợp đồng | 10 | 10 | 0 |
| Điều kiện triển khai: Weekly phải lưu được | 1 | 0 | **1** |
| Tổng | **407** | **406** | **1** |

Bằng chứng là bốn file `.trx` trong [test-results](test-results). Tổng hợp máy đọc được: [results-summary.json](results-summary.json).

6 integration test thanh toán dùng SQL Server thật, context/connection riêng:

1. Hai writer đọc cùng transaction; writer thứ nhất đổi RowVersion, writer thứ hai dùng token cũ nhận `DbUpdateConcurrencyException`, không đè dữ liệu thắng.
2. Hai callback PayOS khởi chạy đồng thời qua SubscriptionService + SubscriptionRepository thật; chỉ một subscription liên kết payment. Callback lặp tiếp tục trả trạng thái đã xử lý, không kích hoạt thêm.
3. Casso callback lặp kích hoạt một lần và giữ PaymentProvider=2.
4. Callback sai số tiền không kích hoạt subscription, transaction chuyển thất bại theo code hiện tại.
5. Hai unique index từ chối gateway ID và PaymentTransactionId trùng với lỗi 2601/2627 như mong đợi.
6. Transaction có thao tác insert rồi nhận lỗi giả định: rollback không để dòng insert dở tồn tại, dòng fixture trước đó vẫn còn.

Không gọi HTTP tới PayOS/Casso hoặc Azure Blob. Gateway và notification được mock; logic callback/repository/SQL là thật. Xác thực chữ ký/gateway HTTP nằm trong bộ unit test hiện có, không có thanh toán tiền thật.

10 test tương thích gồm:

- 8 cột: Unicode tại old limit, old limit+1, new limit đều đọc lại chính xác; new limit+1 bị SQL từ chối; NULL/NOT NULL giữ đúng.
- Hai cột time round-trip giữ tới 100 ns, kể cả end chỉ lớn hơn start 1 tick; CHECK thời gian vẫn chặn end=start.
- SQL giữ nguyên nội dung hợp đồng dài 5000 đơn vị; luồng render backend chấp nhận 4000 và từ chối 4001 như mong đợi. Không thu hẹp cột để làm mất hợp đồng dài.

Các lỗi SQL dùng để kiểm tra overflow/duplicate/rollback là tình huống test mong đợi và test đạt. Chỉ test Weekly là lỗi không mong đợi làm chặn triển khai.

Các test biên và test Weekly dùng transaction rollback. Sáu test thanh toán có **27 dòng fixture tổng hợp** được giữ trong bản rehearsal để đối chiếu: 6 User, 6 FamilyProfile, 6 SubscriptionPlan, 6 Transaction, 3 UserSubscription. Không cấp password, không gán role, email dùng miền `.invalid`; không nhập seed dev hoặc tạo tài khoản đăng nhập mẫu. Không DELETE/TRUNCATE fixture để dọn. Bản RestoreProof và database gốc vẫn không có dòng nghiệp vụ nào.

## Verify và chạy lại migration

Đã chạy `Database_Verify.sql` ban đầu trên bản thử: nó báo đúng 10 thay đổi đã được duyệt so với dump. Phần EF trong bản kiểm chứng cũ còn dựa trên snapshot model trước sửa nên có 5 cảnh báo mapping cũ; không coi đây là lỗi migration.

Đã dựng lại EF metadata từ source sau sửa và tạo [Database_Verify.sql](Database_Verify.sql) cho target được duyệt. Lần kiểm tra cuối:

- Không có sai khác cột SQL so với target, thiếu key/FK/index/CHECK/default hoặc constraint disabled/untrusted.
- Chỉ còn `Contracts.ContractContent`: SQL max so với EF 4000, ngoại lệ có chủ đích đã kiểm tra riêng.
- Việc constraint tồn tại/đúng dump **không chứng minh ngữ nghĩa phù hợp backend**. Chính test Weekly đã bắt sự lệch này, dù CHECK vẫn enabled/trusted và khớp snapshot.

Đã chạy lại toàn bộ gói migration sau các test thanh toán. Schema của toàn bộ bảng/cột/key/index/constraint và số dòng từng bảng không thay đổi giữa hai lần. Không tạo đối tượng trùng. Bản combined chỉ nới ngoại lệ baseline cho 10 cột đích đã duyệt; các cột baseline khác vẫn được kiểm tra. Không chạy lại bản payment-only cũ sau nâng cột vì baseline cũ kiểm tra kích thước chính xác.

## Lỗi chặn và phương án cần duyệt

Nguồn backend `Backend/CareNest_API/Enums/CareTaskRepeatPattern.cs`:

```text
Once = 1
Daily = 2
Weekly = 3
```

CHECK thực tế và dump:

```sql
CHECK (RepeatPattern IN (0, 1, 2))
```

Test `BackendWeeklyRepeatPatternMustBeAcceptedBySqlConstraint` dùng đúng enum backend, SaveChanges nhận lỗi SQL 547/DbUpdateException với tên `CK_CareTaskTemplates_RepeatPattern`. Transaction test đã rollback; không sửa CHECK hoặc enum sau lỗi. Không tiếp tục migration/kiểm thử ghi sau test thất bại, chỉ đọc bằng chứng và lập báo cáo.

Đây là sai khác **ngữ nghĩa enum/CHECK**, nằm ngoài 16 sai khác kiểu/độ dài đã xử lý, và tồn tại cả trên schema gốc. Không phải do việc nâng time hoặc nới chuỗi tạo ra. Unit test không dùng SQL thật đã không bắt được lỗi này.

Đề xuất để xét duyệt riêng: lấy enum backend 1/2/3 làm chuẩn, kiểm tra các giá trị thực tế và mọi client rồi sửa CHECK cho phù hợp trên bản thử. Database gốc hiện trống, nhưng phải kiểm tra lại lúc triển khai. Nếu xuất hiện dữ liệu legacy 0/1/2, **không tự remap** vì ý nghĩa Once/Daily/Weekly có thể bị đổi. Cần test cả ba pattern qua service và SQL, chạy lại tất cả bộ quan trọng, rồi mới xét triển khai. Không có script sửa CHECK này được thực thi trong phiên.

## Danh sách file và hiện vật

| File | Vai trò |
|---|---|
| `Backend/CareNest_API/Data/CareNestDbContext.cs` | 5 mapping đã sửa, chưa deploy |
| `01_Backup_Verify.sql` | Full backup mới và kiểm tra backup |
| `02_Restore_Rehearsal.sql` | Restore bản thử mới, CHECKDB, marker |
| `03_Payment_Migration_Rehearsal.sql` | Delta thanh toán, khóa đúng bản thử |
| `04_Compatibility_Migration_Rehearsal.sql` | 8 chuỗi + 2 time; giữ CHECK thời gian |
| `05_Combined_Migration_Rehearsal.sql` | Gói đã chạy hai lần, hỗ trợ baseline trước/sau nâng cột |
| `07_Restore_Proof.sql` | Restore độc lập lần hai, không đè database có sẵn |
| `Database_Verify.sql` | Kiểm chứng theo target đã duyệt và model sau sửa |
| `Inspect_*.sql`, `Profile_*.sql`, `guard.sql` | Đọc metadata/count và bảo vệ target |
| `integration-tests/*.cs`, `CareNest.Rehearsal.Tests.csproj` | Test SQL/payment/biên/Weekly, chặn database gốc |
| `prepare.py`, `build_compatibility.py`, `summarize_results.py` | Chuẩn bị hiện vật và tổng hợp bằng chứng |
| `../generate_scripts.py` | Bổ sung chế độ tạo verify trong thư mục target, không ghi đè script migration cũ |

Thư mục bằng chứng có schema/profile trước-sau, backup metadata, log hai lần migration, hai lần restore và test results. Gói chạy thử chốt cứng tên database thử, **không phải gói phát hành production**. Không thay tên database để ép chạy lên bản gốc.

Build backend/integration thành công. Trình phân tích EF phát cảnh báo EF1002 ở test biên vì tên bảng/cột được ghép từ các InlineData cố định của test; dữ liệu được truyền bằng SqlParameter, không nhận identifier từ người dùng. Không thay cấu hình bảo mật để tắt cảnh báo. Metadata inspector có cảnh báo NuGet vulnerability-feed không truy cập được ở môi trường này, nhưng dựng model thành công.

## Hướng dẫn triển khai thật — hiện bị khóa

**Không triển khai gói hiện tại lên CareNestDB.** Chỉ xem xét sau khi lỗi Weekly được xử lý theo phê duyệt và toàn bộ kiểm thử quan trọng đạt:

1. Chốt enum/CHECK và xác minh tương thích các client; chạy lại rehearsal đủ 3 pattern, 390 unit test, payment concurrency, boundary, verify và idempotency.
2. Chuẩn bị gói production riêng, mặc định không thực thi; khóa đúng server/database/schema, bao gồm fix được duyệt. Người dùng review script/patch và kết quả test trước phê duyệt cuối.
3. Chốt maintenance window; dừng writer/API worker/callback theo quy trình có thể phát lại callback. Không coi app lock migration là thay thế dừng writer.
4. Đọc lại baseline/dữ liệu; lấy backup mới có CHECKSUM và restore thử. Không dùng việc database trống hôm nay để bỏ kiểm tra dữ liệu lúc cutover.
5. Chỉ khi được phê duyệt, thực thi gói trên đúng target; không seed, không tự khởi tạo role/gói/tài khoản từ dữ liệu thử. Kiểm chứng trước khi mở writer.
6. Nếu lỗi trước COMMIT: rollback, kiểm tra trạng thái thật. Nếu lỗi sau COMMIT: giữ writer dừng; ưu tiên sửa tiến hoặc rollback source đã chứng minh tương thích. Khi cần phục hồi, restore thành database mới, xác minh và xin duyệt chuyển connection; không WITH REPLACE lên CareNestDB. Không quay về backup cũ bỏ các giao dịch phát sinh sau backup.

Rủi ro còn lại: lỗi Weekly chưa sửa; dữ liệu gốc trống nên chưa đo được thời gian khóa/log trên tải thật; gateway/network end-to-end chỉ mock; role/gói/cấu hình nghiệp vụ chưa có và không được tự seed; nguồn backup còn trên cùng máy nên cần chính sách lưu giữ/backup ngoài máy riêng. Không cam kết RPO/RTO khi chưa có diễn tập tải/khôi phục theo mục tiêu vận hành.

**Việc cần người dùng quyết định tiếp theo:** duyệt phương án sửa CHECK/enum cho lịch chăm sóc và chạy lại trên bản thử. Không phải phê duyệt migration CareNestDB gốc.
