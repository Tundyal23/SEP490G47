# Báo cáo đồng bộ CareNest – 08/11/2026

## Git và bảo toàn dữ liệu
- Ban đầu: develop tại 401d317, chậm origin/develop 5 commit; DungVT tại fdea2b4 khớp origin/DungVT, không có commit chưa push trên hai nhánh này.
- Pull bị chặn vì main.dart có thay đổi chưa commit và remote cũng cập nhật tệp này.
- Sao lưu nguyên trạng cả 5 tệp, gồm untracked, tại nhánh codex/backup-local-flutter-20261108, commit dc2405b. Nhánh sao lưu chỉ ở local.
- Không dùng reset --hard, clean, discard hoặc force push. Không commit lên develop và không merge vào develop.
- Tích hợp origin/develop d2dd5d5 vào DungVT. Conflict tại AuditAuthenticationRegressionTests.cs: giữ credential lock/rollback của remote cùng SessionConnectionRegistry. Conflict main.dart: giữ notification routing của remote và payment callback của local.

## Năm tệp ban đầu
1. lib/main.dart: tích hợp routing, giữ messages/notifications/verification, kiểm tra GUID payment callback và bảo vệ bằng phiên đăng nhập; giữ khôi phục moderator và onboarding cho người dùng thông thường.
2. pubspec.yaml: sửa uname thành name; giữ camera ^0.12.2 vì face_camera_session.dart thực sự sử dụng package này. pub get thành công, lockfile hiện có không đổi.
3. lib/features/subscription/models/subscription_models.dart: giữ nhãn Hết hạn cho status 0; các test subscription đã chạy.
4. test/widget_test.dart: giữ font và preferences mock, cập nhật user bắt buộc của ModeratorShell, kiểm tra menu hiện tại và giải phóng widget/timer.
5. test/app_routing_test.dart (untracked ban đầu): giữ và bổ sung kiểm tra đường dẫn riêng tư, payment callback, đăng nhập moderator và khôi phục phiên moderator.

Các đường dẫn trên tính từ Mobile/carenestapp.

## Các sửa lỗi bổ sung
- API mặc định Web/Android emulator dùng cổng 5005, khớp launchSettings và config development, thay vì 5006. API_BASE_URL vẫn có thể ghi đè theo môi trường.
- Cập nhật test subscription và verification theo menu tài khoản hiện tại, không xóa hoặc skip test. Kiểm tra history route và truyền đúng user thay cho màn hình placeholder cũ.
- Hủy retry timer notification khi không còn subscriber; test đóng widget và chờ hết khoảng trì hoãn disconnect có sẵn.
- Thêm key ổn định cho menu để kiểm tra giới hạn hiển thị tại các kích thước màn hình.
- Không thay đổi database, DTO, secrets hoặc cấu hình backend.

## Kiểm chứng
- flutter pub get: đạt; 28 package có phiên bản mới ngoài constraints, không tự nâng cấp.
- flutter analyze: exit 1, không còn error; 21 warning và 16 info trong các phần mã có sẵn (unused/deprecated/style). Không vô hiệu hóa lint để che kết quả.
- Flutter tests: 131 đạt, 0 fail. Build Web development: đạt. Log local: Mobile/carenestapp/audit-flutter-test.log và audit-flutter-build-final.log.
- dotnet restore Backend/CareNest_BackEnd.sln: đạt.
- dotnet build Backend/CareNest_BackEnd.sln --no-restore --configuration Release: đạt, 0 warning, 0 error.
- dotnet test Backend/CareNest_BackEnd.sln --no-build --configuration Release: 530 đạt, 0 fail, 0 skip; gồm authentication/session connection/public profile privacy regressions.
- Restore/build UI/CareNest_Web.sln Release theo CI: đạt, 0 warning/error.
- Các endpoint subscription/payment yêu cầu Family/Caregiver; verification yêu cầu Caregiver; các test API sử dụng mock/in-memory. Chưa có chứng cứ chạy end-to-end với hệ thống thật.

## Điều kiện chưa đạt trước PR
- Chưa chạy đăng ký/đăng nhập/đăng xuất, phân quyền, payment provider callback, verification upload và camera trên thiết bị thật với backend/database/email/storage/provider đang hoạt động. Unit/widget tests không thay thế kiểm thử này.
- Chưa xác nhận cấu hình production, domain, HTTPS/CORS và webhook thật.
- Analyze còn 37 chẩn đoán; giữ phạm vi sửa thay vì xóa mã chức năng không liên quan.
- CI chỉ cấu hình push develop/main hoặc PR vào develop/main, nên push DungVT tự nó không kích hoạt workflow này. Không tuyên bố GitHub Actions pass từ kết quả local.
- Chưa tạo PR DungVT → develop vì các điều kiện kiểm chứng nêu trên chưa đủ. Không tự động merge.

Nhánh làm việc: DungVT. Commit hash và kết quả push cuối được cung cấp trong phản hồi để tránh ghi hash tự tham chiếu vào commit.
