# RepeatPattern — nguyên nhân gốc và phương án chờ phê duyệt

## Kết luận

**Weekly = 3 là hợp lệ theo hợp đồng web/API/backend hiện tại.** Không phải lỗi ép enum sang byte hoặc lệch mapping EF. Cần đồng bộ CHECK SQL sang **`RepeatPattern IN (1,2,3)`**, giữ backend/frontend hiện tại. Không chỉ thêm 3 rồi giữ 0, vì ứng dụng hiện tại không định nghĩa và không chấp nhận RepeatPattern=0.

Đây là đề xuất đã có căn cứ source và kiểm tra chỉ đọc. **Chưa áp dụng thay đổi lên rehearsal hoặc database gốc; chưa chạy lại test ghi.** Việc tích hợp bản sửa vào migration/verify chính thức chỉ thực hiện sau khi được duyệt thử và mọi kiểm thử quan trọng đạt.

## Ý nghĩa chính xác của từng giá trị

| Giá trị | Web/API/backend hiện tại | Tài liệu trong migration SQL cũ | Đánh giá |
|---:|---|---|---|
| 0 | Không có enum tương ứng; service từ chối bằng Enum.IsDefined | Once — một lần | Giá trị legacy theo SQL; không phải kiểu lịch hợp lệ của API hiện tại |
| 1 | Once — một lần; StartDate phải bằng EndDate | Daily — hằng ngày | Cùng số nhưng khác nghĩa giữa hai quy ước |
| 2 | Daily — hằng ngày; tạo occurrence cho mỗi ngày trong khoảng | Weekly — hằng tuần | Cùng số nhưng khác nghĩa giữa hai quy ước |
| 3 | Weekly — hằng tuần; chọn ngày qua DaysOfWeekMask | Không được CHECK cho phép | Đây là lỗi gây thất bại khi lưu lịch tuần |

Vì 1 và 2 cũng trùng số nhưng khác ý nghĩa, không thể kết luận mọi bản ghi 1/2 cũ đã tương thích chỉ vì vẫn nằm trong tập số mới. Không được tự cộng 1 hoặc cập nhật lại dữ liệu lịch đã lưu.

## Bằng chứng theo từng lớp

| Lớp / file | Kết quả |
|---|---|
| `Backend/CareNest_API/Enums/CareTaskRepeatPattern.cs:3` | Định nghĩa enum nghiệp vụ duy nhất tìm thấy: Once=1, Daily=2, Weekly=3 |
| `DTOs/CareTask/CareTaskDtos.cs:13,27,82` | Create/Update/Response đều dùng cùng enum; không có enum thay thế |
| `Models/CareTaskTemplate.cs:10` | Entity lưu byte; byte biểu diễn được cả 0–3, không tự cộng/trừ hoặc dịch giá trị |
| `Data/CareNestDbContext.cs:246` | Không có HasConversion hoặc property mapping biến đổi RepeatPattern; không có CHECK enum được khai báo trong model để tự đồng bộ SQL |
| `Services/CareTaskService.cs:65,108` | Create/Update ép nguyên giá trị request sang byte; không offset |
| `Services/CareTaskService.cs:365–384` | Enum.IsDefined loại 0/4; Once phải một ngày, Weekly cần chọn ngày; mask chỉ giữ với Weekly |
| `Services/CareTaskService.cs:417–421` | Tạo occurrence theo đúng Once=1, Daily=2, Weekly=3; với giá trị không định nghĩa thì không tạo occurrence |
| `Services/CareTaskService.cs:469` | Response ép ngược byte sang cùng enum; không chuyển legacy 0/1/2 |
| `Repositories/CareTaskRepository.cs` | Dùng EF lưu/đọc entity nguyên trạng; không chuyển đổi RepeatPattern trong truy vấn |
| `Controllers/CareTaskController.cs:37,50` | POST/PUT `api/care-tasks/templates` nhận DTO có enum; dùng cùng service. GET template trả cùng contract. Không có controller version chuyển đổi giá trị |
| `Program.cs:23` | AddControllers mặc định; không tìm thấy JsonStringEnumConverter để thay đổi contract enum số trong cấu hình đã xét |
| `UI/CareNest_Web/Views/CareTasks/Create.cshtml:4` | Select hiển thị `1=Một lần`, `2=Hằng ngày`, `3=Hằng tuần` |
| `UI/CareNest_Web/Models/CareTaskModels.cs:51` | Form mặc định RepeatPattern=1 |
| `UI/CareNest_Web/Controllers/CareTasksController.cs:57–72` | Chỉ cho 1–3; riêng 3 yêu cầu weekday 0–6 rồi ghép bitmask; gửi nguyên số sang POST API, không đổi mapping |
| Mobile source trong repository | Không tìm thấy RepeatPattern hoặc luồng `api/care-tasks` trong `Mobile/carenestapp/lib`. WeeklyAvailability thuộc lịch rảnh của caregiver, không phải enum lịch nhiệm vụ này. Không suy ra hành vi của app/client bên ngoài repository |

Các API danh sách occurrence, hoàn thành công việc, evidence và nhắc lịch dùng occurrence đã tạo; chúng không cung cấp một bộ mã RepeatPattern khác. Không gọi API thật trong vòng phân tích này vì một số luồng ứng dụng có tác động ghi.

## SQL, seed, tài liệu và lịch sử Git

- `Database/Migrations/20261001_AddCareTaskTracking.sql:9` ghi rõ `0=Once, 1=Daily, 2=Weekly`; CHECK tại dòng 48–49 dùng 0/1/2.
- `Database/CareNest_Update_13102026.sql` và file đính kèm `DBSQL22102026.sql:3011` đều mang CHECK 0/1/2. Không có script đồng bộ sang 1/2/3 trong các nguồn đã kiểm tra.
- `Database/CareNest_SeedData.sql:411` có mẫu nhiệm vụ nhiều ngày với RepeatPattern=2 và DaysOfWeekMask=NULL. Cách dùng này phù hợp Daily=2 của backend hiện tại; nó không phù hợp nghĩa Weekly=2 trong comment SQL cũ. Đây là bằng chứng phụ về sự không đồng nhất trong các hiện vật; không chạy seed để kiểm tra và không dùng seed làm căn cứ duy nhất chọn contract.
- Tài liệu frontend có phân hệ CareTask, nhưng không tìm thấy tài liệu nghiệp vụ độc lập quy định mã số enum khác ngoài các nguồn trên. Không trình bày comment SQL hoặc báo cáo phân tích trước như bằng chứng phê duyệt nghiệp vụ từ người dùng.
- Lịch sử Git local cho thấy cả file enum backend 1/2/3 và migration SQL 0/1/2 đều được thêm trong commit **`9d77eab` ngày 13/10/2026**. Enum không có lần đổi sau đó trong lịch sử tìm được. Web form hiện tại được đưa vào từ commit `a194d7b` ngày 17/10/2026 và tiếp tục dùng 1/2/3.

**Nguyên nhân gốc có thể chứng minh:** hai quy ước mã hóa khác nhau đã cùng tồn tại ngay từ commit lưu hai file, không có lớp chuyển đổi hoặc migration đưa chúng về cùng một hợp đồng. SQL giữ CHECK/comment 0-based, còn các lớp ứng dụng chạy theo enum 1-based. Không đủ bằng chứng để quy kết một tác giả hoặc suy ra ý định thiết kế trước lịch sử Git hiện có.

Đổi backend về 0/1/2 bây giờ sẽ làm số web gửi lên mang nghĩa khác, phá contract API/response và cần sửa đồng thời frontend, DTO, logic tạo lịch cùng đánh giá dữ liệu. Không có bằng chứng cho thấy đó là phương án đúng hơn việc đồng bộ SQL theo contract ứng dụng đang thống nhất.

## Kiểm tra database thực tế trong vòng này — chỉ SELECT

Đã đọc lại cả `CareNestDB` và `CareNestDB_Rehearsal_20261023_202657`:

| Kiểm tra | Gốc | Rehearsal |
|---|---:|---:|
| CareTaskTemplates có bao nhiêu dòng, kể cả xóa mềm | 0 | 0 |
| RepeatPattern=0 | 0 | 0 |
| Giá trị ngoài 1/2/3 | 0 | 0 |
| Weekly thiếu days mask | 0 | 0 |
| CHECK hiện tại | 0/1/2 | 0/1/2 |
| CHECK enabled/trusted | Có | Có |

Bằng chứng mới: [repeatpattern-original-readonly.txt](repeatpattern-original-readonly.txt), [repeatpattern-rehearsal-readonly.txt](repeatpattern-rehearsal-readonly.txt). Đây là trạng thái tại thời điểm SELECT; phải kiểm tra lại khi áp dụng. Chưa sửa/xóa bản ghi nào. Các fixture thanh toán của vòng trước không phải template và không bị tác động.

## Script sửa đã chuẩn bị, chưa thực thi

[08_RepeatPattern_Fix_PROPOSED.sql](08_RepeatPattern_Fix_PROPOSED.sql) chỉ thay CHECK của bản rehearsal sau khi được duyệt:

1. Chặn mọi database ngoài tên rehearsal chính xác, chặn CareNestDB gốc, kiểm tra server và marker run-id.
2. Gate `@UserApprovedRehearsalFix=0` mặc định trả về không thay đổi; chưa bật gate.
3. Kiểm tra cột tinyint NOT NULL, CHECK đúng tên/định nghĩa đã xét, enabled/trusted; không ghi đè một cấu trúc lạ.
4. Dùng transaction, XACT_ABORT, TRY/CATCH/rollback, app lock và TABLOCKX/HOLDLOCK trên bảng template để bảo vệ khoảng kiểm tra–đổi CHECK.
5. Nếu CHECK cũ còn 0/1/2 mà đã có bất kỳ template nào, kể cả xóa mềm, script dừng để đánh giá nghĩa dữ liệu; không chỉ xét có dòng 0 hay không.
6. Khi bảng rỗng, thay đúng CHECK đó bằng `CHECK (RepeatPattern IN (1,2,3))` với WITH CHECK. Không DROP TABLE/DATABASE, không DELETE/TRUNCATE/UPDATE/seed, không thay mã lịch.
7. Nếu đã ở đúng CHECK mới, enabled/trusted và dữ liệu hợp lệ, chạy lại sẽ bỏ qua thay đổi. Đây mới là thiết kế idempotency; **chưa chứng minh runtime ở vòng này** vì chưa được duyệt áp dụng.

Hai script mới đã qua Microsoft ScriptDom: 0 lỗi cú pháp. Không chạy script sửa kể cả ở chế độ gate đóng trên database để tránh nhầm đó là phê duyệt. CHECK 1/2/3 cũng chưa được tích hợp vào migration/verify chính thức khi test chưa đạt; các bằng chứng thất bại cũ được giữ nguyên.

## Kế hoạch kiểm thử sau khi được duyệt rehearsal

| Nhóm | Kiểm chứng bắt buộc |
|---|---|
| Once=1 | POST qua controller/service/repository thật trên bản thử, một ngày tạo đúng một occurrence; khác StartDate/EndDate phải bị từ chối |
| Daily=2 | Khoảng nhiều ngày tạo đúng số ngày trong tương lai, đúng giờ UTC; đọc lại template/response vẫn là 2, không bị hiểu thành Weekly |
| Weekly=3 | Chọn các weekday xác định, kiểm tra đúng ngày/số occurrence, timezone và đọc lại 3; test Weekly thất bại trước phải chuyển thành đạt |
| Update | Đổi kiểu lịch qua PUT; xác nhận số occurrence tương lai phù hợp và không ảnh hưởng việc đã hoàn thành theo logic hiện tại |
| Không hợp lệ | API từ chối 0, 4, 255; giá trị ngoài byte phải lỗi binding. SQL trực tiếp từ chối 0, 4, 255 bằng CHECK và -1/256 bằng miền tinyint; test không ghi đè dữ liệu hiện có |
| Days mask | Weekly thiếu/0 phải bị từ chối, mask hợp lệ 1–127 tạo đúng ngày, kiểm tra cả bit cao bất hợp lệ. Validation hiện tại chỉ kiểm tra mask khác 0 ở service; không mặc định đã bao phủ hết giá trị không hợp lệ qua HTTP |
| Idempotency | Chạy fix hai lần; lần hai không đổi constraint/schema/số dòng. Chạy lại gói tích hợp sau cập nhật, không tạo trùng hoặc reset dữ liệu |
| Hồi quy | Chạy lại toàn bộ 390 unit test, 6 test SQL thanh toán/concurrency/RowVersion và 10 boundary/time/contract test, cùng test mới theo cả ba pattern |
| Bảo toàn | SELECT fingerprint/số dòng bản gốc trước/sau phải khớp; không chạy backend deploy hoặc đổi connection của ứng dụng |

Dữ liệu kiểm thử mới chỉ tạo trong transaction rollback trên rehearsal khi phù hợp; không nhập seed phát triển. Những kiểm thử cần commit để chạy nhiều connection phải được tách rõ thành fixture tổng hợp trên bản thử như vòng trước, không cấp password/role và không xóa dữ liệu người dùng.

Nếu bất kỳ test quan trọng thất bại, dừng và báo cáo nguyên nhân; không tự mở rộng fix để ép toàn bộ test đạt. Đặc biệt, kiểm chứng mask/API là nghĩa vụ kiểm thử mới, chưa được chứng minh bằng kết quả 390 unit test trước đó.

## Hoàn thiện migration sau khi đạt, chưa thực hiện trong vòng này

- Tích hợp fix RepeatPattern vào nguồn sinh/gói migration để không bị tái tạo CHECK cũ; bảo toàn gate cho production và kiểm tra dữ liệu legacy. Không chỉ ghép một đoạn SQL không có baseline hoặc rollback.
- Cập nhật Database_Verify.sql theo CHECK mới và thêm kiểm tra nghĩa mã 1/2/3; giữ ngoại lệ ContractContent có chủ đích.
- Xét sửa comment/schema dùng cho tạo database mới trong một patch riêng được review, giữ dấu vết migration lịch sử và không chạy lại seed. Không âm thầm chỉnh mọi snapshot rồi cho rằng database đã thay đổi.
- Cập nhật test report và kết quả chạy lại. Chỉ lúc toàn bộ test quan trọng đạt mới đánh giá sẵn sàng triển khai, và vẫn cần phê duyệt riêng cho CareNestDB gốc.

## Phạm vi file của vòng phân tích này

Chỉ thêm bốn loại hiện vật trong thư mục rehearsal: báo cáo này, script fix PROPOSED, script inspection chỉ đọc, và bằng chứng syntax/SELECT. Không sửa enum, frontend, DTO, service, repository, controller, source backend hoặc script migration/verify chính thức trong vòng này. Năm mapping đã sửa từ vòng trước vẫn giữ nguyên trong workspace, chưa deploy.

**Phê duyệt cần tiếp theo:** cho phép áp dụng CHECK `IN (1,2,3)` trên đúng database rehearsal và chạy kế hoạch test trên. Phê duyệt này không cho phép thay đổi CareNestDB gốc hoặc deploy backend.
