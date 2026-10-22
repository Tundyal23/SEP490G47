# Báo cáo Caregiver Complete Profile — 21/10/2026

## Kết quả

Đã thay biểu mẫu Caregiver cũ bằng bốn bước: thông tin cá nhân; kinh nghiệm và kỳ vọng công việc; kỹ năng chăm sóc người cao tuổi; lịch tuần. Giữ màu xanh, nền sáng và font Lato của CareNest. Biểu mẫu hai cột trên màn hình rộng, một cột trên điện thoại; lịch có thể cuộn ngang và giữ nhãn ca cố định.

Quay lại giữ giá trị chưa lưu trong cùng phiên. “Lưu và thoát” lưu bản nháp qua API; đăng nhập lại khôi phục dữ liệu và mở bước còn thiếu theo Onboarding/status. Tiếp tục chỉ kiểm tra bước hiện tại; Hoàn tất kiểm tra cả bốn bước, lưu và kiểm tra trạng thái máy chủ trước khi chuyển màn hình. Không cập nhật trạng thái xác minh danh tính/chứng chỉ.

## Tệp thay đổi trong đợt Caregiver

- Mobile/carenestapp/lib/features/profile/presentation/caregiver_profile_form.dart: giao diện, validation, khôi phục dữ liệu, upload ảnh, lưu bản nháp/hoàn tất, xử lý lỗi và chặn gửi lặp.
- Mobile/carenestapp/lib/features/profile/presentation/profile_edit_screen.dart: điểm vào dùng lại FamilyProfileForm cho Family và CaregiverProfileForm cho Caregiver.
- Mobile/carenestapp/lib/features/profile/models/caregiver_onboarding.dart: danh mục enum từ máy chủ, nhãn kỹ năng, lịch tuần và mẫu lịch.
- Mobile/carenestapp/lib/features/profile/data/profile_service.dart: bổ sung lời gọi endpoint Caregiver hiện có và endpoint options.
- Mobile/carenestapp/lib/features/auth/presentation/session_gate.dart: chỉ bổ sung ánh xạ bước còn thiếu cho Caregiver.
- Backend/CareNest_API/Controllers/OnboardingController.cs: metadata options; trả 403 cho lỗi quyền ở service.
- Backend/CareNest_API/Services/OnboardingService.cs: kiểm tra vai trò, ID kỹ năng đang hoạt động, trình độ hợp lệ, trùng kỹ năng/ngày và phạm vi ngày trước khi thay dữ liệu cũ.
- Backend/CareNest_API/DTOs/Profile/PersonalProfileDto.cs và Services/ProfileService.cs: trả thêm RateType để FE phát hiện chu kỳ lương khác.
- Kiểm thử: caregiver_profile_form_test.dart, caregiver_fixtures.dart, profile_features_test.dart, CaregiverOnboardingTests.cs; bốn ảnh tham chiếu trong test/goldens/caregiver_step_*.png.

Giữ nguyên nội dung FamilyProfileForm, RoleSelectionScreen và các luồng xác thực đang hoạt động. Không sửa cấu hình kết nối của người dùng, tạo migration, cập nhật master data, commit hoặc push trong đợt này. Không thêm package: dùng lại file_selector/http và dịch vụ upload đã có.

## API và ánh xạ dữ liệu

| API | Mục đích |
| --- | --- |
| GET /api/Profile | Dữ liệu cá nhân, nghề nghiệp, kỹ năng, lịch, RateType |
| GET /api/address/location-tree | Địa chỉ phân cấp và tọa độ; đổi tỉnh sẽ xóa lựa chọn huyện/xã |
| GET /api/Onboarding/caregiver/options | Endpoint bổ sung: enum học vấn/trình độ, giới hạn nghiệp vụ, đơn vị lương |
| GET /api/Onboarding/skills | ID kỹ năng thật, đang hoạt động |
| PUT /api/Profile | Thông tin cá nhân và nghề nghiệp hiện tại; gửi kèm nghề nghiệp để tránh PUT xóa giá trị cũ |
| POST /api/Profile/upload-avatar | Multipart ảnh qua dịch vụ có sẵn, giới hạn 5 MB và kiểm tra chữ ký định dạng |
| PUT /api/Onboarding/caregiver/profile | Giới thiệu, kinh nghiệm, học vấn, khoảng lương, khoảng cách |
| PUT /api/Onboarding/caregiver/skills | ID thật và trình độ tùy chọn; giữ null nếu chưa chọn |
| PUT /api/Onboarding/caregiver/availability | Bảy ngày, bốn cờ ca/ngày |
| GET /api/Onboarding/status | Xác nhận hoàn tất hoặc bước còn thiếu |

Người dùng đã xác nhận RateType = 0 là **theo tháng**. Hiển thị VNĐ/tháng; dùng giới hạn RateValidationRules hiện tại 8–50 triệu. Không ghi RateType mới từ FE hoặc chuyển chu kỳ ngầm. Nếu hồ sơ cũ có RateType khác 0, FE chặn lưu và yêu cầu xử lý chu kỳ trước.

Lịch hiển thị thứ 2 đến Chủ nhật nhưng gửi đúng DayOfWeek: Chủ nhật=0, thứ 2=1,...thứ 7=6. TimeSlot: sáng=0, chiều=1, tối=2, đêm=3. Mẫu nhanh: hành chính thứ 2–6 sáng/chiều; chỉ sáng/chiều/tối; cuối tuần cả bốn ca; toàn thời gian cả 28 ô. Chỉnh tay chuyển về lịch tùy chỉnh. Khôi phục chỉ các ca IsAvailable=true.

Danh mục hiện có sáu kỹ năng chăm sóc: chăm sóc người cao tuổi, hỗ trợ sinh hoạt hằng ngày, nấu ăn dinh dưỡng, sơ cấp cứu cơ bản, giao tiếp nhẹ nhàng, hỗ trợ việc nhà nhẹ. FE chỉ sửa dấu tiếng Việt cho những nhãn đã nhận diện và giữ ID thật; các kỹ năng chuyên cho trẻ em được lọc khỏi lựa chọn. Không tạo 14 ID giả hoặc đổi ID kỹ năng trẻ em thành kỹ năng người cao tuổi. Muốn mở rộng danh mục cần rà soát dữ liệu, chuẩn hóa nhãn, tránh trùng và duyệt master data riêng. Nếu hồ sơ đang gắn ID không còn trong danh mục phù hợp, giữ dữ liệu và chặn thao tác thay thế để tránh mất kỹ năng cũ.

## Các hợp đồng chưa có và giới hạn

CCCD, giấy tờ và chứng chỉ thuộc quy trình xác minh riêng; onboarding DTO không có trường số CCCD. Danh sách quận muốn làm và loại dịch vụ mong muốn cũng chưa có hợp đồng lưu trong onboarding này. Không thêm trường chỉ để hiển thị rồi bỏ dữ liệu, không dùng khoảng cách/địa chỉ thay thế các trường đó. Cần thiết kế hợp đồng và quy trình riêng nếu bổ sung sau.

Các API lưu riêng biệt, không phải một giao dịch nguyên tử xuyên suốt. Khi một bước ghi thất bại sau bước trước đã thành công, giao diện thông báo lưu một phần và cho phép thử lại; chỉ chuyển sang Welcome sau khi máy chủ xác nhận không còn onboarding. Dữ liệu chưa bấm lưu chỉ tồn tại trong phiên form. Logout thất bại ở mạng vẫn kết thúc phiên cục bộ theo ApiClient hiện có.

Kiểm thử tự động dùng HTTP giả lập theo hợp đồng thật, không thay API production bằng mock. Chưa kiểm tra upload thật lên Azure hay thao tác trên thiết bị Android/iOS. Sau khi cập nhật cần khởi động lại backend để có endpoint options mới và tải lại FE.

## Kiểm chứng

- Flutter analyze: không còn vấn đề.
- Flutter: 46 kiểm thử luồng Family/Role Selection/profile và Caregiver đạt.
- .NET: 47 kiểm thử đạt, bao gồm các tình huống từ chối dữ liệu trước khi xóa kỹ năng/lịch cũ và kiểm tra vai trò.
- Flutter web build thành công.
- Đã dựng và xem ảnh cả bốn bước; kiểm thử màn hình 390 px gồm cuộn sang Chủ nhật, chọn/bỏ ca đêm. Ảnh sử dụng dữ liệu fixture, không phải ảnh dữ liệu tài khoản thật.

