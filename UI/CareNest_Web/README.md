# CareNest Web UI — Luồng A và B

Web UI hỗ trợ kiểm tra kết nối database, đăng nhập, xem vai trò, làm mới phiên và đăng xuất. Tài khoản Family có thêm các trang hồ sơ gia đình, người cao tuổi và yêu cầu chăm sóc.

## Chạy thử

1. Khởi động Backend API ở `http://localhost:5005` và bảo đảm `/health/db` trả HTTP 200. Backend cần cấu hình SQL Server và Azure Blob trước khi chạy.
2. Trong thư mục `CareNest`, chạy:

   ```powershell
   dotnet run --project UI/CareNest_Web/CareNest_Web.csproj --urls http://localhost:5146
   ```

3. Mở `http://localhost:5146`. Dùng tài khoản thử đã có trong database để đăng nhập.

Nếu Backend dùng URL khác, đặt `CareNestApi__BaseUrl` trong môi trường hoặc sửa `CareNestApi:BaseUrl` trong `appsettings.json`.

## Checklist luồng A

- Trang chủ hiển thị HTTP 200 ở `GET /health/db` khi database sẵn sàng; khi API tắt, trang hiển thị lỗi kết nối.
- Sai mật khẩu hoặc email chưa xác thực hiển thị thông báo từ Backend.
- Đăng nhập đúng chuyển đến “Phiên của tôi”, hiển thị vai trò và HTTP 200 cho `GET /api/profile`.
- “Làm mới phiên” cập nhật thời gian hết hạn; đăng xuất xóa phiên Web UI.
- Sau khi đăng xuất, truy cập lại `/Home/Session` chuyển về trang đăng nhập.

## Checklist luồng B

Đăng nhập bằng tài khoản có vai trò `Family`, sau đó dùng menu **Gia đình**, **Người cao tuổi**, **Yêu cầu chăm sóc**.

1. Mở `/Family/Index`; xem thông tin cá nhân và hồ sơ gia đình. Sửa thông tin tại `/Family/Edit`.
2. Nếu chưa có hồ sơ gia đình, hoàn thiện tại `/Family/Setup`.
3. Mở `/Family/Elders`; thêm, sửa và xem hồ sơ người cao tuổi. Thử tạo yêu cầu khi chưa có Elder để kiểm tra hướng dẫn điều kiện.
4. Mở `/CareRequests/Create`; chọn Elder, nhập thông tin yêu cầu, kỹ năng và lịch. Sau khi lưu, trang chi tiết phải hiển thị trạng thái **Chờ duyệt**.
5. Mở `/CareRequests/Index`; xem danh sách, sửa yêu cầu và kiểm tra trạng thái chờ Moderator duyệt lại. Thử dữ liệu thiếu hoặc sai để xem lỗi validation.
6. Sau khi Moderator duyệt ở luồng C, thử nút ẩn/hiện. Nút này chưa xuất hiện đối với yêu cầu đang chờ duyệt.
7. Thử xóa một yêu cầu thử nghiệm; xác nhận nó không còn trong danh sách.

Các giá trị `CareType` và `RateType` hiện được backend định nghĩa bằng khoảng số nhưng chưa có bảng tên mã; form hiển thị mã 1–10 và 0–5 để không gán nhãn nghiệp vụ sai.

Token được lưu trong session phía server. Session hiện dùng bộ nhớ của tiến trình Web UI, nên khi khởi động lại Web UI cần đăng nhập lại.
