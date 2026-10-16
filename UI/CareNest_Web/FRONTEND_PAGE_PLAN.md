# CareNest Web UI — danh mục trang và luồng

## Mục tiêu

Lấy danh mục chức năng của NannyMatch Web UI tại `C:\SEP490\SEP490_G100\UI\WebSite\WebSite\Views` làm tham chiếu. CareNest dùng giao diện riêng và tên nghiệp vụ riêng: Parent → Family, Nanny → Caregiver, Child → Elder. Mỗi trang nghiệp vụ phải gọi API thật, có trạng thái tải, rỗng, thành công, lỗi xác thực, lỗi phân quyền và lỗi máy chủ. Không hiển thị thành công giả khi API thất bại.

NannyMatch có 61 file `.cshtml`, bao gồm trang, partial và layout. Danh mục dưới đây là **trang/luồng cần có**, không phải yêu cầu tạo đúng 61 file hay sao chép giao diện.

## Trang chung và khách chưa đăng nhập

| Nhóm | Trang CareNest | Tham chiếu NannyMatch |
| --- | --- | --- |
| Giới thiệu | Trang chủ, cách hoạt động, dịch vụ, bảo mật, FAQ | Home/Index và các partial Home |
| Tìm Caregiver | Danh sách, bộ lọc, chi tiết hồ sơ | Nanny/List, Nanny/Profile |
| Nội dung | Danh sách blog, chi tiết bài viết | Blog/Index, Blog/Detail |
| Tài khoản | Đăng nhập, đăng ký, xác thực email, chọn vai trò, quên/đặt lại/đổi mật khẩu, từ chối truy cập | Auth/* |
| Hệ thống | Trạng thái API/database, trang lỗi | Home, Shared/Error |

## Family

| Nhóm | Trang CareNest | Luồng chính |
| --- | --- | --- |
| Bắt đầu | Hồ sơ Family, tạo hồ sơ Elder | Đăng nhập → onboarding → hồ sơ hoàn chỉnh |
| Hồ sơ | Xem/sửa hồ sơ, danh sách/thêm/sửa Elder, ảnh đại diện | Profile, FamilyOnboarding |
| Caregiver | Tìm kiếm, chi tiết, yêu thích, gửi yêu cầu liên hệ | Caregivers, ContactRequest |
| Yêu cầu chăm sóc | Danh sách, tạo mới, chi tiết, sửa, ẩn/hiện | CareRequest |
| Ứng viên | Danh sách ứng tuyển của từng yêu cầu, duyệt/từ chối | CareApplications |
| Đặt lịch | Danh sách, tạo từ đơn đã duyệt, chi tiết, chỉnh sửa | Bookings |
| Hợp đồng | Danh sách, chi tiết, ký, tải PDF | CareAgreements |
| Nhiệm vụ chăm sóc | Danh sách theo hợp đồng/ngày, mẫu nhiệm vụ, xem tiến độ và bằng chứng | CareTask |
| Tương tác | Hội thoại, thông báo, đánh giá, báo cáo vi phạm | Communication, Notification, Reviews, Report |
| Gói dịch vụ | Gói hiện tại, lịch sử, thanh toán/kết quả thanh toán | Subscription |

## Caregiver

| Nhóm | Trang CareNest | Luồng chính |
| --- | --- | --- |
| Bắt đầu | Thông tin cơ bản, kỹ năng, lịch rảnh | Onboarding |
| Xác minh | Danh sách yêu cầu, tạo bản nháp, tải tài liệu, gửi, xem trạng thái | CaregiverVerification |
| Công việc | Dashboard, khám phá yêu cầu, bộ lọc/chi tiết, đã lưu, đơn ứng tuyển/rút đơn | CaregiverDashboard, CaregiverCareRequestDiscovery, CaregiverFavoriteCareRequests, CareApplications |
| Liên hệ/đặt lịch | Yêu cầu liên hệ đã nhận, danh sách/chi tiết booking, chấp nhận/từ chối | ContactRequest, Bookings |
| Hợp đồng | Danh sách, chi tiết, ký, tải PDF | CareAgreements |
| Thực hiện chăm sóc | Việc hôm nay, lịch theo ngày, hoàn thành việc, tải bằng chứng | CareTask |
| Tương tác | Hội thoại, thông báo, hồ sơ, đánh giá, báo cáo | Communication, Notification, Profile, Reviews, Report |
| Gói dịch vụ | Danh sách gói, đăng ký, lịch sử và trạng thái thanh toán | Subscription |

## Moderator

| Nhóm | Trang CareNest | API tương ứng |
| --- | --- | --- |
| Tổng quan | Dashboard kiểm duyệt | Dashboard |
| Yêu cầu chăm sóc | Danh sách chờ duyệt, chi tiết, duyệt/từ chối, vô hiệu hóa | CareRequestAdmin |
| Xác minh Caregiver | Danh sách, chi tiết tài liệu, duyệt/từ chối | ModeratorVerification |
| Tài khoản | Danh sách/chi tiết Family và Caregiver, khóa/mở khóa, lịch sử | Account, ModeratorAccountStatus, ModerationHistory |
| Nội dung | Blog, danh mục blog, FAQ | Blog, BlogCategory, Faq |
| Báo cáo | Danh sách, chi tiết, xử lý báo cáo | Report |
| Thông báo | Gửi thông báo, xem trạng thái | Notification |

## Manager, Admin và FinanceStaff

| Nhóm | Trang CareNest | API tương ứng |
| --- | --- | --- |
| Tổng quan | Dashboard theo vai trò | Dashboard |
| Tài khoản nhân sự/người dùng | Danh sách, chi tiết, tạo, sửa, gán vai trò, khóa/khôi phục | ManagerAccounts |
| Dữ liệu hệ thống | Skills, mẫu hợp đồng, danh mục cần quản lý | ManagerMasterData |
| Gói dịch vụ | Danh sách, tạo/sửa, bật/tắt | ManagerSubscriptionPlan |
| Vận hành | Thông báo hệ thống, nhật ký kiểm toán | ManagerSystemAnnouncement, ManagerAuditLog |
| Báo cáo | Báo cáo kinh doanh, báo cáo tài chính, xuất file | ManagerBusinessReport, FinanceReport |

## Thành phần dùng chung

- Layout và menu theo vai trò; không cho mở trang bằng URL nếu không có quyền.
- `CareNestApiClient` dùng chung, tự làm mới token một lần khi hết hạn; lưu token ở session phía server.
- Thành phần danh sách/lọc/phân trang; form hiển thị lỗi validation từ API; thông báo thao tác; hộp xác nhận.
- Bộ hiển thị trạng thái API: endpoint, HTTP status, thời gian phản hồi, thông báo; không hiển thị mật khẩu hoặc token.
- Trang 403, 404, lỗi API và màn hình trống có hướng dẫn thao tác tiếp theo.

## Chênh lệch cần xử lý khi nối API

- NannyMatch có RecommendationConfig; hiện chưa thấy API gợi ý/cấu hình gợi ý tương ứng trong CareNest. Chỉ tạo trang này khi có nghiệp vụ và API xác định.
- CareNest `FaqController` hiện giới hạn Moderator, nên FAQ công khai ở trang chủ cần kiểm tra/mở endpoint đọc công khai trước khi nối dữ liệu thật.
- Các action trong `SubscriptionController` cần xác nhận route thực tế trong Swagger trước khi nối trang gói dịch vụ/thanh toán.
- CareNest có CareTask và FinanceReport mà danh mục trang NannyMatch không có; cần thêm vào Web UI CareNest.
- Kiểm tra lại enum, DTO và route trước mỗi luồng vì backend đang có thay đổi chưa commit.

## Thứ tự thực hiện và điểm duyệt

1. **A — Kết nối/xác thực:** đã code; người dùng test và duyệt.
2. **B — Family:** đã code onboarding/hồ sơ Family, hồ sơ Elder và yêu cầu chăm sóc; chờ người dùng test và duyệt.
3. **C — Moderator:** duyệt yêu cầu và xác minh Caregiver.
4. **D — Caregiver:** onboarding, khám phá yêu cầu, ứng tuyển.
5. **E — Family + Caregiver:** duyệt ứng viên, booking, hợp đồng.
6. **F — Sau ký:** nhiệm vụ, liên hệ, chat, thông báo, đánh giá, báo cáo.
7. **G — Vận hành:** gói dịch vụ/thanh toán, nội dung, Manager/Admin/FinanceStaff.

Sau mỗi luồng, bàn giao trang chạy được, checklist thao tác và kết quả build/test. Chỉ bắt đầu luồng tiếp theo sau khi người dùng test và duyệt luồng trước.
