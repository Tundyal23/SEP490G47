# Kết quả áp dụng CHECK RepeatPattern trên rehearsal

## Kết luận

Đã áp dụng thành công `CK_CareTaskTemplates_RepeatPattern` thành `IN (1,2,3)` **chỉ trên `CareNestDB_Rehearsal_20261023_202657`** theo phê duyệt của người dùng.

Lỗi Weekly cũ đã được giải quyết: test trước đây thất bại nay đạt; ba kiểu Once/Daily/Weekly đều tạo lịch, lưu/đọc lại và xử lý occurrence đúng trong các test mới.

**Đã dừng sau khi bộ test mới có 2 lỗi assertion.** SQL Server thực sự từ chối -1/256, nhưng test do tôi viết đòi mã 8115, trong khi UPDATE vào tinyint trên instance này trả mã 220. Đây là lỗi kỳ vọng quá chặt của test harness, chưa phải bằng chứng lỗi CHECK hoặc việc hệ thống chấp nhận dữ liệu không hợp lệ. Không đổi kết quả đỏ thành đạt khi chưa sửa/rerun test; chưa tích hợp bản sửa vào migration/verify chính thức và chưa đề xuất triển khai thật.

CareNestDB gốc không bị migration/DML, không deploy backend, không nhập seed, không thay connection string hoặc bảo mật.

## Preflight và thay đổi thực tế

Đã kiểm tra lại trước khi chạy:

- Server `Duxgn\SQLEXPRESS` và database đúng `CareNestDB_Rehearsal_20261023_202657`; không phải `CareNestDB`.
- Extended property `CareNest.RehearsalRunId = 20261023_202657` đúng.
- CareTaskTemplates có 0 dòng, kể cả dòng xóa mềm.
- CHECK cũ đúng biểu thức 0/1/2, enabled và trusted.

Tạo bản thực thi của `08_RepeatPattern_Fix_PROPOSED.sql`, chỉ bật gate phê duyệt trong bản copy; bản proposal mặc định gate 0 được giữ nguyên. Script giữ hard guard cấm CareNestDB gốc, kiểm tra cấu trúc, app lock, TABLOCKX/HOLDLOCK, transaction, XACT_ABORT và rollback khi lỗi. Không remap dữ liệu cũ, không đổi enum/source nghiệp vụ.

Lần thực thi đầu trả `REHEARSAL_REPEAT_PATTERN_ALIGNED`. Sau test, truy vấn chỉ đọc xác nhận CHECK thực tế là:

```sql
([RepeatPattern]=(3) OR [RepeatPattern]=(2) OR [RepeatPattern]=(1))
```

`is_disabled=0`, `is_not_trusted=0`. CareTaskTemplates vẫn 0 dòng sau rollback test. Các fixture thanh toán được phép của bộ integration chỉ nằm trong rehearsal; không có dữ liệu test ở bản gốc.

Bằng chứng: [preflight.txt](preflight.txt), [fix-first.log](fix-first.log), [post-test-readonly.txt](post-test-readonly.txt).

## Kết quả chạy lại

| Bộ test | Tổng | Đạt | Lỗi |
|---|---:|---:|---:|
| Toàn bộ unit test backend | 390 | 390 | 0 |
| SQL thanh toán/concurrency/RowVersion cũ | 6 | 6 | 0 |
| Biên chuỗi/time/hợp đồng cũ | 10 | 10 | 0 |
| Weekly từng chặn triển khai | 1 | 1 | 0 |
| Workflow lịch chăm sóc mới | 10 | 8 | 2 |
| Tổng | **417** | **415** | **2** |

Toàn bộ 27 integration test nằm trong cùng lượt xUnit; hai test lỗi ở cuối lượt, sau đó không chạy thêm kiểm thử ghi/migration. Chỉ truy vấn SELECT bảo toàn và lập báo cáo được thực hiện.

[all-backend-unit-tests.trx](test-results/all-backend-unit-tests.trx), [all-sqlserver-integration-tests.trx](test-results/all-sqlserver-integration-tests.trx), [results-summary.json](results-summary.json).

Các hành vi đã đạt:

- Once=1: qua controller/service/repository thật, tạo đúng 1 occurrence, đọc lại giá trị 1.
- Daily=2: khoảng 7 ngày tạo đúng 7 occurrence, đọc lại 2, giờ UTC đúng với timezone và phần lẻ time(7).
- Weekly=3: chọn hai weekday trong 7 ngày, tạo đúng 2 occurrence, đọc lại 3 và DaysOfWeekMask đúng; test Weekly cũ cũng đạt.
- RepeatPattern=0/4/255: backend trả BadRequest và không thêm template; SQL trực tiếp từ chối bằng CHECK, giá trị fixture trước đó vẫn giữ 1.
- Weekly thiếu mask/0 và Once có hai ngày khác nhau: service từ chối.
- Đổi Daily sang Weekly: giữ nguyên occurrence đã hoàn thành, xóa mềm 6 occurrence pending cũ và tạo đúng 1 pending mới trên fixture trong transaction rollback.
- 6 test thanh toán và 10 test biên dữ liệu cũ đều đạt; không có regression được ghi nhận trong phạm vi đó.

Đây là test gọi controller trực tiếp với identity giả lập, dùng service/repository và SQL Server thật; chưa phải thử HTTP end-to-end/auth trên deployment thật. PayOS/Casso/Blob bên ngoài không được gọi.

## Hai test lỗi: nguyên nhân và hướng sửa harness

`ValuesOutsideByteRangeRejectedByJsonAndSql(-1)` và `(256)`:

1. JSON deserialization đã từ chối giá trị ngoài miền byte đúng như mong đợi.
2. SQL UPDATE vào tinyint đã phát SqlException, không nhận dữ liệu sai.
3. Assertion tiếp theo `Assert.Equal(8115, error.Number)` thất bại vì mã thực tế là **220**.
4. Transaction fixture tự rollback khi test thoát; SELECT cuối xác nhận CareTaskTemplates rỗng.

Sai sót thuộc kỳ vọng mã lỗi do tôi đặt trong test mới. Không cần sửa CHECK, kiểu cột hoặc backend để chữa hai lỗi assertion này. Đã chuẩn bị [Correct_Overflow_Test_Assertion.patch](Correct_Overflow_Test_Assertion.patch) để chấp nhận riêng các mã overflow 220/8115 và xác minh thêm giá trị fixture không đổi. **Patch chưa áp dụng và chưa chạy lại**, tuân thủ yêu cầu dừng khi test thất bại; không xóa/ghi đè chứng từ test lỗi.

Không nên nới test thành chấp nhận bất kỳ exception nào, vì như vậy lỗi kết nối hoặc lỗi FK có thể bị nhầm thành từ chối miền dữ liệu đúng.

## Những bước còn lại chưa thực hiện

1. Áp dụng correction của test harness và chạy lại toàn bộ các bộ test, giữ bằng chứng lượt lỗi hiện tại.
2. Sau khi test đạt, chạy lại fix CHECK lần hai và so schema/số dòng để chứng minh idempotency thực tế. Ở lượt này chưa chạy lần hai do đã dừng; hiện mới có thiết kế nhánh `ALREADY_ALIGNED_NO_CHANGES`, không báo thành test đạt.
3. Tích hợp CHECK mới vào `Database_Migration_Safe.sql` và nguồn sinh script, giữ gate production mặc định chặn, kiểm tra baseline và dữ liệu legacy.
4. Cập nhật `Database_Verify.sql`/target inventory sang tập 1/2/3, kiểm tra cả miền số và nghĩa lịch; chạy lại verify và gói migration trên rehearsal.
5. Chỉ khi mọi kiểm thử quan trọng đạt mới tổng hợp release candidate. Thay đổi CareNestDB gốc vẫn cần phê duyệt riêng, backup mới và cửa sổ triển khai.

Không chỉnh migration/verify chính thức trước khi điều kiện “tất cả kiểm thử đạt” của người dùng được thỏa mãn. Những snapshot/seed cũ vẫn là lịch sử, không chạy lại để đồng bộ.

## Bảo toàn bản gốc và danh sách file vòng này

Đã so fingerprint của toàn bộ 50 bảng và số dòng chính xác trước/sau: CareNestDB gốc vẫn 644 cột và tổng 0 dòng, metadata bảng/constraint/index và số dòng khớp. Bằng chứng `original-before-*.json`, `original-after-*.json` và `results-summary.json` trong thư mục này. CHECK gốc vẫn 0/1/2.

File mới:

- `08_RepeatPattern_Fix_APPROVED_Rehearsal.sql`: bản copy có gate rehearsal được bật theo phê duyệt; đã thực thi.
- `../integration-tests/RepeatPatternWorkflowTests.cs`: test Once/Daily/Weekly, readback, invalid values, update và JSON/SQL overflow; chưa chỉnh assertion sau lỗi.
- `Correct_Overflow_Test_Assertion.patch`: correction harness có thể review, chưa áp dụng.
- Báo cáo, log, snapshot chỉ đọc, `.trx`, summary/hash của lượt này.

Không có thay đổi source nghiệp vụ mới trong vòng này. Năm mapping ở CareNestDbContext là patch từ vòng trước, chưa deploy; appsettings vẫn giữ thay đổi sẵn có của người dùng.

## Rủi ro và điều kiện triển khai

- Điều kiện kiểm thử xanh toàn bộ chưa đạt vì hai assertion; chưa kết luận sẵn sàng production.
- Fix CHECK mới chỉ được chứng minh trên bảng template rỗng. Nếu có template dưới quy ước cũ khi triển khai, phải dừng để xét ý nghĩa 0/1/2, không tự cộng 1/remap.
- Tests không thay thế kiểm tra auth/HTTP/gateway thật, tải lớn, thời gian khóa/log hoặc kế hoạch phục hồi vận hành.
- ContractContent vẫn giữ SQL max và giới hạn nghiệp vụ 4000 như đã duyệt; không thu hẹp cột.

**Trạng thái cuối: CHECK rehearsal đã sửa đúng; dừng tại lỗi harness; chưa phát hành migration chính thức và chưa triển khai CareNestDB gốc.**
