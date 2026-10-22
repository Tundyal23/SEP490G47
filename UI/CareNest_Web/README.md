# CareNest Web UI

Web UI cho Family, Caregiver và Moderator, dùng API thật của CareNest. Giao diện và cách điều hướng lấy NannyMatch làm tham chiếu, thay nghiệp vụ giữ trẻ bằng chăm sóc người cao tuổi.

## Chạy tại máy

```powershell
dotnet run --project Backend/CareNest_API/CareNest_API.csproj --urls http://localhost:5005
dotnet run --project UI/CareNest_Web/CareNest_Web.csproj --urls http://localhost:5146
```

Mở `http://localhost:5146`. Nếu API dùng URL khác, đổi `CareNestApi__BaseUrl` hoặc `CareNestApi:BaseUrl` trong `appsettings.json`.

## Tài khoản mẫu trong seed

| Vai trò | Email | Mật khẩu |
| --- | --- | --- |
| Family | `family.linh@carenest.local` | `Password123!` |
| Caregiver | `caregiver.mai@carenest.local` | `Password123!` |
| Moderator | `moderator@carenest.local` | `Password123!` |

Các tài khoản Family chưa điền hồ sơ để thử từ đầu luồng B: `family.flowb01@carenest.local` và các tài khoản flow B khác trong seed, mật khẩu `Test123!`.

## Các luồng đã nối API

- Công khai: trang chủ, tìm và xem Caregiver, blog, FAQ, gói dịch vụ.
- Xác thực: đăng ký, xác thực email, đăng nhập, quên/đặt lại/đổi mật khẩu, chọn vai trò.
- Family: hồ sơ, địa chỉ và tọa độ, Elder, yêu cầu chăm sóc, duyệt ứng viên, tìm/lưu/liên hệ Caregiver, booking, Care Agreement, nhiệm vụ chăm sóc, tin nhắn, thông báo, đánh giá, thanh toán gói.
- Caregiver: hồ sơ, địa chỉ, kỹ năng, lịch rảnh, xác minh, tìm/lưu/ứng tuyển yêu cầu, phản hồi liên hệ và booking, ký thỏa thuận, nhiệm vụ và minh chứng, tin nhắn, thông báo, đánh giá nhận được.
- Xác minh Caregiver có ba luồng riêng: CCCD (ba ảnh), giấy khám sức khỏe (JPG/PNG/PDF, ngày cấp trong 12 tháng gần nhất) và chứng chỉ chuyên môn. Moderator lọc, xem tệp và duyệt từng yêu cầu. Giấy khám sức khỏe được lưu trong bảng `VerificationRequests`/`VerificationDocuments` và container Blob `verification-documents`; ngày hết hiệu lực tính từ ngày cấp cộng 12 tháng. Ứng tuyển yêu cầu chăm sóc cần cả CCCD, giấy khám sức khỏe còn hiệu lực và ít nhất một chứng chỉ chuyên môn đã duyệt.
- Moderator: dashboard, duyệt yêu cầu, xác minh Caregiver, xử lý báo cáo, trạng thái tài khoản, FAQ, blog, danh mục blog, thông báo trực tiếp.
- Family/Caregiver có thể gửi báo cáo kèm tối đa 5 ảnh và 1 video (tổng tối đa 50 MB). Backend giữ nguyên bảng `Reports`, lưu tệp trong Azure Blob container riêng `report-media` và lưu tham chiếu trong `Reports.Evidence`. Moderator xem ảnh/video qua liên kết đọc có thời hạn, lọc báo cáo và xử lý. API báo cáo JSON cũ vẫn hoạt động cho ứng dụng Mobile.

### API báo cáo có ảnh/video cho Mobile

- `POST /api/reports/care-requests/{id}/with-media` hoặc `POST /api/reports/profiles/{id}/with-media` với Bearer token và `multipart/form-data`: `reason` (bắt buộc), `evidence` (mô tả tùy chọn), nhiều trường `files` (JPG/PNG/WEBP tối đa 5 MB mỗi ảnh hoặc MP4 tối đa 25 MB; tối đa 5 ảnh, 1 video, tổng 50 MB).
- API JSON cũ `POST /api/reports/care-requests/{id}` và `POST /api/reports/profiles/{id}` vẫn nhận `reason`/`evidence` như trước.
- `GET /api/reports/moderator-view-report-detail/{id}` trả thêm `evidenceText` và `evidenceMedia` gồm `url`, `contentType`. URL là liên kết đọc riêng có thời hạn; khi hết hạn cần tải lại chi tiết báo cáo.

## Điều hướng theo NannyMatch

- Thanh đầu trang có năm mục: Trang chủ, Tìm công việc, Tìm Caregiver, Blog, Hỏi đáp. Mục Tìm công việc đưa Caregiver tới danh sách yêu cầu; Family tới lịch sử bài đăng; khách tới đăng nhập vì API tìm việc yêu cầu vai trò Caregiver.
- Trang tìm công việc và tìm Caregiver có thanh tìm kiếm, danh sách cạnh bản đồ, nút xem chi tiết và các lối sang mục đã lưu, lịch sử, gói dịch vụ. Tab Gợi ý thông minh lấy kết quả từ Recommendation API.
- Family mở Lịch sử bài đăng để lọc trạng thái, tìm bài, xem đơn ứng tuyển, chỉnh sửa và tìm Caregiver phù hợp cho từng yêu cầu.
- Menu tài khoản dẫn tới các màn hình của đúng vai trò; Moderator sử dụng thanh điều hướng bên trái và thanh trạng thái phía trên như NannyMatch.
- Màu xanh, nền sáng và font Lato lấy từ giao diện CareNest Mobile. Dữ liệu danh sách, bản đồ và gợi ý lấy từ Backend API, không dùng dữ liệu giả trong UI.

## Thứ tự kiểm thử đầu cuối

1. Family mới: đăng nhập → hoàn thiện hồ sơ/địa chỉ → thêm Elder → tạo yêu cầu chăm sóc.
2. Moderator: duyệt yêu cầu; Caregiver: hoàn thiện hồ sơ/xác minh → tìm yêu cầu → ứng tuyển.
3. Family: xem ứng viên → chấp nhận → tạo booking; Caregiver: chấp nhận booking; hai bên ký Care Agreement.
4. Family: tạo nhiệm vụ; Caregiver: xem việc, tải minh chứng và hoàn thành; hai bên thử tin nhắn/thông báo.
5. Family: đánh giá sau booking đủ điều kiện; Moderator: xem báo cáo và nội dung; thử trang gói dịch vụ mà không cần tạo thanh toán thật nếu chỉ kiểm thử UI.

API quyết định các điều kiện hiển thị nút theo trạng thái. Khi API từ chối thao tác, Web UI hiển thị thông báo lỗi trả về. Mật khẩu và access token chỉ dùng trong phiên phía server; khởi động lại Web UI cần đăng nhập lại.

## Giới hạn hiện tại

- Danh sách trang đã lên và gọi API thật; các POST có điều kiện nghiệp vụ vẫn cần kiểm thử với dữ liệu riêng ở từng trạng thái. Kiểm tra GET bằng tài khoản seed không xác nhận toàn bộ vòng đời thanh toán, ký, ứng tuyển hoặc kiểm duyệt.
- Tin nhắn hiện tải lại trang sau khi gửi, chưa dùng SignalR để cập nhật tức thời.
- Nội dung blog đang hiển thị dạng văn bản an toàn; chưa có trình soạn thảo văn bản phong phú.
- Admin, Manager và FinanceStaff có khu vực riêng tại `/Staff/Index?role=Admin`, `/Staff/Index?role=Manager` và `/Staff/Index?role=FinanceStaff`. Admin/Manager dùng chung các trang tài khoản, kỹ năng, mẫu hợp đồng, thông báo hệ thống và nhật ký hoạt động. Manager có thêm dashboard, gói dịch vụ và báo cáo kinh doanh/tài chính. FinanceStaff chỉ có tổng quan tài chính, gói dịch vụ và báo cáo tài chính theo quyền Backend.
- Trong chi tiết tài khoản, Admin/Manager có thể chuyển giữa Đang hoạt động và Tạm ngừng khi nhập lý do. Với tài khoản nhân sự chưa xác thực, thao tác kích hoạt đồng thời xác nhận email; Family/Caregiver vẫn phải xác thực email bằng OTP. Nút xóa mềm/khôi phục là thao tác riêng với trạng thái tài khoản.
- Bản đồ dùng Leaflet và tile OpenStreetMap; cần kết nối mạng để hiện nền bản đồ. Nếu dữ liệu chưa có tọa độ, danh sách vẫn hiển thị và bản đồ thông báo chưa có vị trí.
