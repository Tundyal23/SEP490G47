# Báo cáo đối chiếu database CareNest — 23/10/2026

> **Lượt phê duyệt CHECK:** rehearsal đã nhận CHECK 1/2/3; Once/Daily/Weekly và các test cũ đạt. Hai test overflow mới đỏ do assertion dự kiến 8115 nhưng SQL trả 220; đã dừng, chưa tích hợp migration chính thức. Xem [báo cáo lượt chạy](rehearsal/repeatpattern-approved/RepeatPattern_Approved_Run_Report.md).

> **Điều tra RepeatPattern:** web và backend dùng 1/2/3, SQL dùng quy ước 0/1/2 mâu thuẫn từ cùng commit ban đầu. Đã chuẩn bị CHECK 1/2/3 nhưng **chưa áp dụng, đang chờ duyệt rehearsal**. Xem [nguyên nhân gốc và script đề xuất](rehearsal/RepeatPattern_RootCause_Proposal.md).

> **Cập nhật rehearsal:** đã backup/restore và chạy thay đổi trên bản thử, bản gốc giữ nguyên. 390 unit + 16 integration/boundary test đạt, nhưng test lịch Weekly thất bại do enum/CHECK lệch; **chặn triển khai thật**. Xem [kết quả rehearsal](rehearsal/Rehearsal_Report.md).

> **Cập nhật vòng 2:** đã kết nối được đúng `Duxgn\SQLEXPRESS / CareNestDB` bằng truy vấn đọc; cả 11 bảng đã có, 50 bảng hiện có tổng 0 dòng. Kết luận truy cập thất bại bên dưới thuộc vòng kiểm tra ban đầu trong sandbox. Xem [báo cáo mới, 16 quyết định sửa và kế hoạch tích hợp](Followup_Database_Review.md) để dùng kết quả mới nhất. Chưa chạy migration.

## Kết luận và giới hạn xác minh

**Có thể đề xuất tích hợp phần bổ sung thanh toán theo điều kiện, nhưng chưa thể xác nhận an toàn cho database thật.** Kết nối chỉ đọc tới `DUXGN\SQLEXPRESS / CareNestDB` thất bại: không tìm thấy server/instance, login timeout. Không lấy được schema, dữ liệu, lịch sử migration hay thông tin trùng lặp trên database đang chạy. Không coi các file trong repository là bằng chứng migration đã được áp dụng.

Chưa thực thi file đính kèm, migration, script verify hoặc bất kỳ DDL/DML nào trên SQL Server. Không thay đổi source nghiệp vụ, cấu hình hoặc dữ liệu người dùng. `Backend/CareNest_API/appsettings.json` đã có thay đổi từ trước phiên kiểm tra và được giữ nguyên.

File đính kèm rất gần snapshot `Database/CareNest_Update_13102026.sql`, cộng phần tài chính ngày 14/10 và chống thanh toán trùng ngày 20/10. Tuy nhiên, **schema của cả hai snapshot vẫn lệch model backend ở một số cột**. Tích hợp thành công phần thanh toán không có nghĩa toàn bộ backend đã tương thích hoàn toàn.

## Tài liệu và cách đọc

- [Schema_Comparison_Detail.md](Schema_Comparison_Detail.md): danh sách đầy đủ bảng/cột, key, FK, index, CHECK, default giống, thêm, thiếu hoặc khác so với ba baseline; có định nghĩa hai phía.
- [EF_Model_Comparison.md](EF_Model_Comparison.md): đối chiếu 46 bảng được EF map, khác biệt kiểu/độ dài, default, index, quan hệ.
- [Database_Migration_Safe.sql](Database_Migration_Safe.sql): **bản đề xuất**, mặc định trả về `PROPOSAL_ONLY_NO_CHANGES`; phạm vi chỉ là delta thanh toán, không nâng cấp toàn bộ baseline 39 bảng.
- [Database_Verify.sql](Database_Verify.sql): kiểm tra chỉ đọc trước/sau tích hợp, gồm toàn bộ schema đính kèm và yêu cầu cột của backend.
- `schema-inventory.json`, `ef-model.json`, `repository-sql-inventory.json`, `syntax-validation.json`: bằng chứng và dữ liệu đối chiếu có thể kiểm tra lại.
- `EF_Expected_Schema.reference.sql`: schema EF sinh ra **chỉ để tham khảo**, không phải migration, không chạy lên database hiện tại.

Các đường dẫn trong tài liệu tương đối với thư mục báo cáo để thuận tiện lưu cùng repository.

## Nguồn xác định database gốc

| Nguồn | Kết quả kiểm tra |
|---|---|
| `Backend/CareNest_API/appsettings.json` và `appsettings.Development.json` | `DefaultConnection` cùng trỏ `DUXGN\SQLEXPRESS`, `CareNestDB`, Windows authentication |
| `Backend/CareNest_API/Program.cs:118–130` | Lấy `DefaultConnection` qua configuration, đăng ký `UseSqlServer`; không thấy gọi tự động `Migrate`/`EnsureCreated` trong source backend |
| User Secrets theo `UserSecretsId` trong `.csproj` | Có file secrets nhưng không có override `DefaultConnection`; không xuất nội dung bí mật |
| Biến môi trường của tiến trình kiểm tra | Không có ba biến `ASPNETCORE_ENVIRONMENT`, `DOTNET_ENVIRONMENT`, `ConnectionStrings__DefaultConnection`; không chứng minh cấu hình của một deployment khác |
| `Data/CareNestDbContext.cs` + toàn bộ `Models/*.cs` | Biên dịch bộ kiểm tra metadata độc lập, dựng model bằng EF Core SQL Server 8.0.23; không khởi chạy API, không mở kết nối DB |
| EF migrations | Không tìm thấy migration C#, `ModelSnapshot` hoặc `HasData` trong source; không truy vấn được `__EFMigrationsHistory` trên DB thật |
| SQL quản lý thay đổi | 7 migration trong `Database/Migrations` và script payment trong `Backend/DatabaseScripts`; không mặc định chúng đã chạy |
| Các snapshot | `CareNestDB.sql` và Azure schema: 39 bảng; snapshot 13/10: 50 bảng; không thể chọn một file rồi gọi đó là trạng thái thật |

Connection string thực tế lúc deployment còn có thể bị override bởi host, môi trường hoặc tham số khởi chạy. Báo cáo chỉ xác minh được cấu hình local nói trên và lần thử kết nối thất bại.

## Phân tích toàn bộ file đính kèm

Đã đọc toàn bộ 284.450 byte và phân tích cú pháp 638 batch bằng Microsoft ScriptDom cho SQL Server 2022. File là bản xuất schema đầy đủ, có `CREATE DATABASE`, đường dẫn MDF/LDF đặc thù `C:\SQL\MSSQL16.MSSQLSERVER\...`, `ALTER DATABASE`, full-text setup và cấu hình isolation/recovery. Không dùng nguyên bản làm incremental migration.

| Thành phần | File đính kèm | Snapshot 13/10 | Baseline local/Azure |
|---|---:|---:|---:|
| Bảng | 50 | 50 | 39 |
| Cột | 646 | 644 | 501 |
| Primary key | 50 | 50 | 39 |
| Unique constraint riêng | 2 | 2 | 0 |
| Foreign key | 81 | 81 | 55 |
| Index khai báo riêng, ngoài index phục vụ key | 116 | 114 | 93 |
| Check constraint | 18 | 18 | 0 |
| Default theo cột | 116 | 115 | 91 |
| Stored procedure / view / function / trigger | 0 | 0 | 0 |
| Lệnh INSERT chứa seed trong snapshot | 0 | 0 | 0 |

Hai unique constraint riêng nằm ở `Permissions.Code` và `(RolePermissions.RoleId, PermissionId)`. Đây là ràng buộc toàn bảng, khác các unique filtered index theo `IsDeleted`. Có FK `ON DELETE CASCADE`; không thay đổi hoặc tái tạo chúng trong script đề xuất. Tất cả 50 PK, 2 UQ, 81 FK, 18 CHECK hiện diện và cùng định nghĩa logic giữa snapshot 13/10 và file đính kèm. 113 index có chung tên/định nghĩa logic; 115 default chung giống nhau.

Các tùy chọn vật lý như `PAD_INDEX`, row/page locks, filegroup, đường dẫn lưu file không được coi là tính năng nghiệp vụ cần sao chép. Phụ lục chuẩn hóa khoảng trắng, tên default tự sinh và loại trừ tùy chọn build/storage index khi so sánh logic; nó không phải bộ chứng minh mọi biểu thức SQL tương đương ngữ nghĩa.

## Khác biệt với snapshot 13/10: delta thực sự

| Thành phần | Snapshot 13/10 → file đính kèm | Đối chiếu backend/repository | Phân loại |
|---|---|---|---|
| `Transactions.PaymentProvider` | Thêm `int NOT NULL`, default `0` | Đã có trong model và migration 14/10; baseline local/Azure cũng đã có cột này | Bổ sung nếu thiếu; cần xét dữ liệu cũ |
| `Transactions.RowVersion` | Thêm `timestamp NOT NULL` | Model dùng `.IsRowVersion()`, script 20/10 đã đề xuất thêm | Cần cho concurrency thanh toán nếu DB còn thiếu |
| `IX_Transactions_FinanceReport` | Thêm `(PaymentProvider, Status, CompletedAt)` WHERE `IsDeleted=0` | Đã có trong model và migration 14/10 | Thêm nếu thiếu; chi phí build/ghi index |
| `UX_Transactions_PaymentGatewayTransactionId` | Thêm unique, chỉ mã khác NULL và chưa xóa mềm | Đã có trong model và script 20/10 | Cần kiểm tra trùng trước khi tạo |
| `UX_UserSubscriptions_PaymentTransactionId` | Thêm unique, chỉ payment khác NULL và chưa xóa mềm | Đã có trong model và script 20/10 | Cần kiểm tra trùng trước khi tạo |
| `IX_UserSubscriptions_PaymentTransactionId` | Index không unique của snapshot cũ không còn trong file mới | Script 20/10 có thao tác bỏ index cũ | Script an toàn giữ lại; xem xét hiệu năng sau |
| Bảng / cột khác | Không có bảng mới, không mất bảng/cột; 644 cột chung giữ kiểu/nullability | Không cần nhập lại toàn bộ snapshot | Đã tồn tại và giống giữa hai file |

`timestamp` ở đây là tên kiểu SQL Server dùng cho rowversion, **không phải ngày giờ**. Không cần đổi tên kiểu chỉ để giống C#.

## Khác biệt với baseline 39 bảng

11 bảng chỉ có ở file đính kèm so với `Database/CareNestDB.sql` và Azure schema:

| Nhóm | Bảng | Căn cứ trong repository / tác động |
|---|---|---|
| Theo dõi chăm sóc | `CareTaskTemplates`, `CareTaskOccurrences`, `CareTaskEvidences`, `CareTaskStatusHistories` | Migration 01/10; lịch công việc, hoàn thành, bằng chứng, lịch sử |
| Lịch hợp đồng | `ContractScheduleSlots` | Migration 13/10; khung chăm sóc theo hợp đồng |
| Hỗ trợ khách hàng | `CustomerSupportRequests`, `CustomerSupportRequestNotes` | Migration 26/09; ticket và ghi chú |
| Phân quyền | `Permissions`, `RolePermissions` | Migration 26/09; unique constraint, FK và seed quyền |
| Lịch sử tài khoản | `UserAccountStatusHistories` | Migration 26/09; không map vào model EF hiện tại |
| Sao lưu chuyển đổi quyền | `RoleConsolidationUserRoleBackup` | Migration hợp nhất quyền 13/10; không phải bảng nghiệp vụ cần nhập dữ liệu từ dump |

Không có bảng baseline bị mất. File đính kèm giữ nguyên kiểu/nullability của 501 cột baseline và thêm 145 cột, trong đó 20 cột nằm trên các bảng có sẵn, 125 cột thuộc 11 bảng bổ sung. `PaymentProvider` đã tồn tại ở hai baseline 39 bảng, khác snapshot 13/10.

20 cột bổ sung trên bảng cũ:

| Bảng | Cột |
|---|---|
| `BookingRecords` | `AgreedRate decimal(18,2) NULL`, `CaregiverDeclinedAt datetime2(7) NULL`, `CaregiverDeclineReason nvarchar(500) NULL` |
| `Contracts` | `FamilySignedAt`, `CaregiverSignedAt`: `datetime2(7) NULL` |
| `Messages` | `RelatedEntityId uniqueidentifier NULL`, `RelatedEntityType nvarchar(50) NULL` |
| `Reports` | `Severity int NOT NULL` default 0; `EscalatedAt`, `ManagerDecidedAt` datetime2(7) NULL; `EscalatedBy`, `ManagerDecidedBy` uniqueidentifier NULL; `EscalationReason`, `ModeratorRecommendation`, `ManagerDecisionNote` nvarchar(1000) NULL; `ManagerDecision nvarchar(50) NULL` |
| `Transactions` | `RowVersion timestamp NOT NULL` |
| `Users` | `FailedLoginCount int NOT NULL` default 0, `LockedUntilUtc datetime2(7) NULL` |
| `VerificationRequests` | `CaregiverCertificateId uniqueidentifier NULL` và FK tới chứng chỉ |

39 PK và 55 FK baseline có cùng định nghĩa logic; có thêm 11 PK, 2 UQ và 26 FK. 93 index baseline giữ nguyên định nghĩa logic, trừ một index cũ không còn trong file đính kèm: 92 chung, 24 index chỉ ở file mới, 1 chỉ ở baseline. Không thấy thay đổi default của 91 cột chung. Chi tiết mọi đối tượng bổ sung ở phụ lục schema.

**Script đề xuất không tự tạo 11 bảng và toàn bộ nhóm thay đổi trên.** Chưa biết database thật đang ở baseline nào; chạy chuỗi migration cũ nguyên trạng còn có thể thay đổi tài khoản/quyền. Nếu database thật chỉ có 39 bảng, script sẽ dừng. Cần chụp schema thật rồi lập riêng kế hoạch nâng cấp 39 → 50 bảng, tách DDL khỏi dữ liệu phân quyền và xử lý dependency/FK/check theo dữ liệu thật.

## Khác biệt với backend: nguy cơ cần xử lý riêng

Không thấy thiếu cột mà EF hiện tại cần trong file đính kèm, nhưng có **16 sai khác khai báo kiểu/độ dài**: 13 cột chuỗi ngắn hơn model, 2 cột thời gian khác scale, 1 cột hợp đồng rộng hơn model.

| Bảng / cột | SQL đính kèm | EF hiện tại | Rủi ro |
|---|---|---|---|
| `CareTaskEvidences.FileName` | nvarchar(255) | nvarchar(510) | Tên file dài có thể không lưu được |
| `.MimeType`, `.StorageKey`, `.StorageProvider` | 100 / 500 / 50 | 200 / 1000 / 100 | Có thể lỗi ghi nếu vượt chiều dài SQL |
| `CareTaskOccurrences.CompletionNote` | nvarchar(1000) | nvarchar(2000) | Ghi chú hoàn thành dài bị từ chối |
| `CareTaskStatusHistories.ActionType`, `.Note` | 50 / 1000 | 100 / 2000 | Lịch sử có thể không ghi được |
| `CareTaskTemplates.Title`, `.Description`, `.TimeZoneId` | 200 / 1000 / 100 | 400 / 2000 / 200 | Lỗi tạo/cập nhật công việc nếu vượt giới hạn |
| `.ScheduledStartTime`, `.ScheduledEndTime` | time(0) | time, mặc định scale 7 | Phần lẻ giây có thể bị làm tròn khi lưu |
| `CustomerSupportRequests.Category`, `.Subject`, `.RelatedEntityType` | 50 / 200 / 50 | 100 / 400 / 100 | DTO hỗ trợ cũng chấp nhận tối đa 100/400/100, nên có trường hợp request hợp lệ nhưng DB từ chối |
| `Contracts.ContractContent` | nvarchar(max) | nvarchar(4000) | SQL rộng hơn; không tự thu hẹp vì có thể đã có hợp đồng dài |

Những sai khác này đã có trong snapshot 13/10; không phải tất cả phát sinh do file ngày 22/10. Chưa sửa model hoặc tự nới/thu hẹp cột. Nới `StorageKey` cũng phải xét index unique theo khóa này trước khi chọn phương án.

Hai cột `Messages.RelatedEntity*` không được map trong entity Message hiện tại; thêm chúng không tự kích hoạt tính năng liên kết tin nhắn. Bốn bảng `Permissions`, `RolePermissions`, `UserAccountStatusHistories`, `RoleConsolidationUserRoleBackup` không thuộc relational model EF đã dựng; sự hiện diện của chúng không chứng minh code đang đọc hoặc thực thi tất cả quyền đó.

Model có 11 index theo convention/tên không thấy trong dump. Có 4 index cùng tên nhưng khác thành phần/chiều sắp xếp/filter, tại CareTask và CustomerSupport; phụ lục EF ghi đầy đủ. Không tự tạo tất cả index EF vì một số đã được index ghép trong dump bao phủ. FK của các bảng EF map không ghi nhận sai khác cột đích hoặc delete action trong phép đối chiếu metadata. Default cũng có độ lệch: ví dụ EF mong `newid()` và `getutcdate()` ở một số bảng CareTask nhưng dump không khai báo. EF có thể cấp giá trị ở client hoặc service; cần xét luồng insert trước khi coi đó là lỗi. Các cách viết bit `True`, `1`, `CONVERT(bit,1)` và literal chuỗi chỉ được liệt kê để kiểm tra, không mặc định là khác ngữ nghĩa.

## Seed data, modules và các thao tác nguy cơ cao

File đính kèm không có seed INSERT, module hay trigger. Không thể suy ra DB xuất ra không có dữ liệu, cũng không thể khẳng định seed giống database thật. Default constraint không phải seed data.

`Database/CareNest_SeedData.sql` và Azure seed là dữ liệu phát triển, gồm role, quyền, người dùng mẫu, hồ sơ, yêu cầu chăm sóc, hợp đồng, giao dịch và các dữ liệu khác theo từng script. Không đưa tài khoản mẫu hay hash mật khẩu mẫu vào database thật. Chưa xác minh sự hiện diện/giá trị seed thật.

Các migration cần đặc biệt tách khỏi việc tích hợp schema:

- `20260926_AddStaffRolesPermissionsAndSupport.sql`: ngoài DDL còn thêm/kích hoạt role, permission và dữ liệu liên quan.
- `20261011_AddSystemConfigurationAndLoginProtection.sql`: ngoài cột/index đăng nhập còn seed cấu hình JWT, OTP, password policy, lockout, email. Các giá trị ảnh hưởng hành vi hệ thống.
- `20261013_ConsolidateAdminAndCustomerSupportRoles.sql`: chuyển role, có thể đổi trạng thái tài khoản, xóa mềm gán quyền, thu hồi refresh token. Có thay đổi nghiệp vụ thực chất; không chạy nguyên bản theo báo cáo này.
- `20261014_AddAdminFinanceStaffAndFinanceReporting.sql`: ngoài cột/index còn thêm/kích hoạt Admin, FinanceStaff và quyền; cần quyết định quyền riêng.
- `20261020_payment_idempotency.sql`: có bỏ index thanh toán cũ; bản đề xuất giữ index đó, chỉ thêm phần thiếu và dừng khi tên/định nghĩa xung đột.
- Tạo CHECK/FK trên bảng đã có dữ liệu có thể thất bại nếu trạng thái hoặc quan hệ cũ không hợp lệ. Không vô hiệu hóa constraint để ép chạy.

Không có căn cứ để xóa procedure/view/function/trigger thật nếu chúng tồn tại nhưng không có trong dump. Script verify liệt kê chúng và định nghĩa khi tài khoản được phép xem; module mã hóa cần đánh giá riêng.

## Phạm vi tích hợp an toàn có điều kiện

| Đề xuất | Điều kiện cần |
|---|---|
| Giữ nguyên các thành phần đã tương thích | Không tạo lại bảng/key/FK/constraint hiện có |
| Thêm `PaymentProvider` nếu thiếu và default 0 nếu thiếu | Kiểu phải phù hợp; nếu Transactions có dữ liệu, cần chấp thuận riêng việc khởi tạo 0 = legacy/unknown; không suy diễn PayOS/Casso từ lịch sử |
| Thêm `RowVersion` nếu thiếu | Không có một cột rowversion khác trong bảng; chấp nhận việc SQL tạo giá trị concurrency cho dòng hiện có và chi phí khóa/tài nguyên |
| Thêm index tài chính nếu thiếu | Kiểm tra định nghĩa, đủ dung lượng và maintenance window |
| Thêm 2 unique filtered index nếu thiếu | Không có trùng dữ liệu đang hiệu lực; định nghĩa/filter/column order đúng, index không disabled và `IGNORE_DUP_KEY=OFF` |
| Giữ index cũ và các cột/bảng ngoài dump | Chỉ xem xét tối ưu riêng khi có execution plan/workload thật |

Script dùng transaction, `XACT_ABORT`, TRY/CATCH, rollback khi lỗi, khóa phối hợp migration, khóa ghi hai bảng tài chính trong lúc kiểm tra/tạo index, và DDL động để tránh lỗi biên dịch khi vừa thêm cột vừa tạo index. Nó kiểm tra 644 cột của snapshot 50 bảng trước khi thay đổi, đối chiếu index theo định nghĩa chứ không chỉ tên, tái sử dụng index tương đương và dừng khi tên xung đột. Có gate server/database và xác nhận baseline/backup. Các gate là chốt bảo vệ trong bản đề xuất, không thay thế phê duyệt của người dùng.

Ngay cả thay đổi chỉ bổ sung cũng không thể gọi là không có tác động: thêm cột/index có thể khóa bảng, dùng transaction log và gây chậm API. Unique index làm các thao tác ghi trùng trước đây từng được chấp nhận chuyển thành lỗi ràng buộc. Script không tự sửa/xóa dữ liệu trùng. Khi đã commit, không tự thực hiện một migration đảo ngược phá cấu trúc; kế hoạch phục hồi phải dựa trên backup đã thử khôi phục và quy trình giữ các ghi mới.

## Ảnh hưởng backend và kiểm chứng sau này

`SubscriptionService` đã gán `PaymentProvider`, xử lý `DbUpdateConcurrencyException` và lỗi constraint khi callback tranh chấp. `CareNestDbContext` đã map hai unique index và RowVersion. Nếu DB thật thiếu hai cột, query/update giao dịch có thể lỗi; nếu thiếu unique index, thiếu lớp chặn trùng ở DB. Bổ sung đúng delta thanh toán phù hợp code hiện tại và không đòi sửa backend chỉ để nhận hai cột đó. Phân loại giao dịch lịch sử mặc định 0 sẽ ảnh hưởng phân nhóm báo cáo tài chính; không thể tự gán lại nhà cung cấp khi thiếu bằng chứng.

Sau khi có schema thật và được phê duyệt, quy trình đề xuất:

1. Xác nhận đúng deployment/server/database, quyền metadata; chạy verify chỉ đọc và lưu output. Kiểm tra đầy đủ bảng/cột/constraints cùng số liệu trùng, seed và các khác biệt EF; không lấy tên DB hoặc số lượng bảng làm bằng chứng đủ.
2. Backup và thử khôi phục vào môi trường thử nghiệm. Chọn baseline thật; nếu đang ở 39 bảng thì cần kế hoạch khác. Không chạy lại seed hoặc migration phân quyền tự động.
3. Thử migration trong bản sao, chạy lần hai để kiểm tra idempotency; xác minh lỗi duplicate/tên xung đột dừng và rollback. Chốt dung lượng log, thời gian khóa và cửa sổ bảo trì dựa trên số lượng dòng thực tế.
4. Khi được người dùng phê duyệt phạm vi cụ thể, dừng writer/API callback phù hợp, xác nhận các gate rồi mới thực thi ở môi trường đích.
5. Chạy verify lại. Các result set `COLUMN/KEY/FK/INDEX/CHECK/DEFAULT_REVIEW` cần xét hết; `EXTRA_*` không phải lệnh xóa. Nếu migration tái sử dụng index tương đương khác tên, verify có thể vẫn báo thiếu tên mong đợi: so định nghĩa trong inventory. Phần `EF_COLUMN_REVIEW` có thể vẫn báo các sai khác đã nêu vì script thanh toán không sửa chúng.
6. Smoke test tạo giao dịch/đọc lịch sử; callback hợp lệ, callback lặp và hai callback đồng thời; một giao dịch chỉ kích hoạt gói một lần; đối chiếu số tiền/báo cáo. Kiểm tra đăng nhập, role, tạo booking/ký hợp đồng, lịch công việc, ghi chú/ảnh bằng chứng và ticket hỗ trợ, gồm chuỗi dài sát giới hạn. Không gọi cổng thanh toán thật để kiểm thử khi chưa được phép.

Verify chỉ đọc catalog và các truy vấn SELECT có điều kiện; không sửa dữ liệu hoặc chạy migration. Quyền `VIEW DEFINITION` và SELECT tương ứng cần có; thiếu quyền có thể làm kết quả không đầy đủ. Việc chuẩn hóa biểu thức trong verify là kiểm tra kỹ thuật, cần DBA xem định nghĩa gốc khi có cảnh báo; không thay thế kiểm thử ứng dụng.

## Kiểm tra đã thực hiện

- Dựng thành công EF relational model từ source hiện tại, không kết nối database. Quá trình restore có cảnh báo NU1900 do không truy cập được dịch vụ tra cứu vulnerability của NuGet; metadata export vẫn thành công.
- Microsoft ScriptDom phân tích toàn bộ file đính kèm và hai script giao: **0 lỗi cú pháp**; số lượng đối tượng dump được đếm độc lập từ AST để đối chiếu inventory.
- Kiểm tra tĩnh script đề xuất: không có DROP, TRUNCATE, DELETE, UPDATE, seed người dùng hay lệnh thay cấu hình database; chỉ INSERT vào table variable phục vụ kiểm tra metadata. Script verify không có DDL/DML ghi database.
- Chưa biên dịch/thực thi hai script trên SQL Server, chưa chứng minh runtime, rollback, idempotency hoặc hiệu năng trên bản sao dữ liệu. Chưa chạy kiểm thử backend kết nối DB. Kiểm tra cú pháp không chứng minh an toàn dữ liệu.

**Trạng thái cuối: đã phân tích và chuẩn bị đề xuất; chờ truy cập được metadata thật và người dùng xác nhận trước bất kỳ thay đổi database nào.**
