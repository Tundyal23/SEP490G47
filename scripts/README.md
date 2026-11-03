# Chạy CareNest Development trên Windows

Từ thư mục gốc repository, mở hai cửa sổ PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run-development.ps1 -Target Api
powershell -ExecutionPolicy Bypass -File .\scripts\run-development.ps1 -Target Flutter
```

Nếu dùng Web UI ASP.NET thay Flutter, chạy cửa sổ thứ hai với `-Target Web`.

## Chạy bằng nút Run trong Android Studio

Mở project `Mobile/carenestapp`. Từ thư mục gốc repository, tạo cấu hình URL local:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run-development.ps1 -Target Configure
```

Chạy Backend bằng `-Target Api`, sau đó trong Android Studio chọn run configuration
**main.dart** (đã lưu tại `.run/main.dart.run.xml`), chọn thiết bị **Chrome** hoặc
**Edge** rồi bấm Run. Cấu hình **CareNest Web Development** vẫn có thể dùng thay thế.
Nếu cấu hình mới chưa hiện, mở lại project. Dừng phiên Flutter cũ trước khi chạy lại;
hot reload không thay đổi cấu hình lúc biên dịch.

Run configuration đọc `.dart_tool/carenest-development.json`, được script tạo từ
profile Backend. File này không nằm trong Git. Sau `flutter clean` hoặc đổi URL profile,
chạy lại `-Target Configure`. Nếu tự tạo cấu hình `main.dart` mới, thêm Additional run args:
`--dart-define-from-file=.dart_tool/carenest-development.json`.

Script lấy URL từ profile `http` trong `Backend/CareNest_API/Properties/launchSettings.json`,
truyền cùng URL cho Backend và Frontend. Flutter nhận `API_BASE_URL` qua `--dart-define-from-file`;
ASP.NET Web nhận `CareNestApi:BaseUrl`. Không cần sửa URL trong mã Dart.
HTTP chỉ dùng cho Development local; cấu hình Production không bị thay đổi.
Flutter phải được khởi động lại hoàn toàn khi đổi `--dart-define`.
Script `-Target Flutter` kiểm tra API và database trước khi mở Chrome.

Backend đọc kết nối SQL Server từ `appsettings.Development.json` (file local không nằm trong Git)
hoặc biến môi trường `ConnectionStrings__DefaultConnection`. Cần cung cấp server/instance,
database đã có dữ liệu và thông tin xác thực phù hợp với máy. Script không tạo/reset database
hay chạy migration. Các chức năng lưu minh chứng/tài liệu cần thêm `AzureBlob__ConnectionString`
hợp lệ; không ghi secret vào repository.

Nếu tự chạy không qua script, bỏ `Urls` cũ trong cấu hình Development để profile chạy có hiệu lực.
Không dùng HTTPS tới một cổng đang chỉ lắng nghe HTTP. `.env` không được Flutter tự đọc;
biến `API_BASE_URL` ở đây là cấu hình lúc biên dịch.

Kiểm tra `/health/db` trên URL API đã chọn: HTTP 200 xác nhận database kết nối được.
`POST /api/Auth/login` với email/password không hợp lệ phải trả HTTP 401 JSON;
đó là phản hồi xác thực hợp lệ, không phải lỗi mất kết nối.
