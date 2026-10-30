# F02 + F06 — kết quả triển khai và kiểm chứng

Ngày 26/10/2026. Chỉ triển khai nhóm được phê duyệt. Không đổi schema/model database, không tạo/chạy migration, không kết nối database hiện tại, không commit/push/deploy, không thêm package dependency.

## Kết quả hành vi

- Đổi/reset mật khẩu thành công thu hồi mọi refresh-token record chưa bị thu hồi và chưa xóa của tài khoản, bao gồm phiên đang sử dụng và các token đã used. Token đã revoked/deleted tiếp tục không hợp lệ.
- Password hash và UpdatedAt được lưu cùng transaction với việc thu hồi phiên. Reset còn bao gồm việc sử dụng OTP trong transaction đó.
- Kiểm tra đầy đủ chính sách mật khẩu mới trước khi đọc/tiêu thụ OTP. Chỉ hash bằng BCrypt sau khi credential/OTP hợp lệ để không làm BCrypt cho mỗi mã reset giả.
- OTP sai vẫn tăng số lần thử; trả lỗi sau khi transaction ghi nhận số lần thử đã commit. OTP hết hạn/đã dùng/vượt attempts không thể reset.
- Web xóa session hiện tại và chuyển về Login ngay khi đổi mật khẩu thành công. Khi API từ chối đổi mật khẩu, Web giữ session và hiện lỗi.
- API giữ nguyên route, HTTP success status và cấu trúc response; message yêu cầu đăng nhập lại bằng mật khẩu mới.
- Access token cũ bị middleware từ chối ở request HTTP tiếp theo; refresh token cũ không cấp phiên mới. Sau reset/đổi mật khẩu, mật khẩu mới đăng nhập và truy cập endpoint được bảo vệ thành công trong regression tests.
- Trong API process hiện tại, các kết nối SignalR cũ cũng bị cưỡng bức ngắt sau commit. Kết nối mới phải kiểm tra lại phiên dưới cùng credential lock để chặn race handshake/reset. Không ngắt kết nối nếu transaction rollback và không ngắt kết nối mới nằm ngoài snapshot phiên cũ.

## Nguyên nhân gốc và giải pháp

### F02: mật khẩu thay đổi nhưng phiên vẫn còn

Trước đây UpdatePasswordAsync chỉ thay PasswordHash/UpdatedAt rồi SaveChanges, không revoke refresh token. Middleware vốn đã kiểm tra trạng thái refresh-token record theo JWT ID, nên token cũ vẫn được chấp nhận khi record còn hiệu lực.

Giải pháp: UpdatePasswordAsync thu hồi toàn bộ phiên và lưu password trong cùng credential transaction. Không cấp token thay thế tự động. JwtSessionValidation chỉ tách nguyên logic OnTokenValidated vốn có thành hàm dùng chung để test đúng callback production; không thay thuật toán xác thực JWT hoặc nới policy.

### F06: OTP bị dùng trước khi mật khẩu được chấp nhận

Trước đây OtpService.ValidateAsync đánh dấu IsUsed và SaveChanges trước bước PasswordValidator. OTP hợp lệ bị mất khi mật khẩu đủ 8 ký tự nhưng không đạt chính sách, hoặc bước cập nhật password thất bại.

Giải pháp: ValidatePasswordOrThrow trước khi gọi OTP; transaction ngoài bao trùm các SaveChanges trong OtpService, UserRepository và RefreshTokenRepository. Các repository production đều được đăng ký scoped và dùng chung CareNestDbContext. SaveChanges bên trong không commit transaction ngoài.

### Transaction và OTP đồng thời, không đổi schema

UserRepository.WithCredentialLockAsync mở transaction, lấy hàng Users bằng SELECT có `UPDLOCK, HOLDLOCK`, reload entity để không dùng hash/status đã track trước khi lấy khóa, rồi thực hiện callback và commit. Có exception thì rollback và Clear ChangeTracker, kể cả khi rollback gặp lỗi, để tránh scope lưu lại trạng thái đã bị rollback.

OtpRepository.FindActiveAsync cho ForgotPassword yêu cầu transaction tường minh và khóa truy vấn OTP bằng `UPDLOCK, HOLDLOCK`. Hai request reset cùng tài khoản phải chờ nhau trên hàng Users; bên sau đọc lại OTP sau khi bên trước commit. Không cần rowversion/cột/index/migration mới để thực hiện bảo vệ này.

Login và refresh dùng cùng khóa tài khoản trước khi kiểm tra mật khẩu/token và phát phiên. Đây là phần phụ thuộc trực tiếp của F02: nếu chỉ khóa reset, một refresh/login đã đọc credential cũ có thể phát phiên sau lúc reset đã revoke xong. Hai thứ tự đều được test: refresh trước reset thì phiên vừa phát cũng bị revoke; reset trước refresh/login cũ thì request sau bị từ chối. SetRole hiện đã dùng khóa SQL trên cùng hàng Users; luồng Google không sử dụng mật khẩu và không được sửa trong nhóm này.

SessionConnectionRegistry giữ các handle kết nối SignalR trong process. ChatHub.OnConnectedAsync kiểm tra lại trạng thái account/token và đăng ký handle trong credential transaction; disconnect dọn handle. Password change/reset chụp danh sách kết nối trong khóa và chỉ gọi Abort sau khi transaction đã commit. Nếu registration/commit thất bại, hub bỏ handle và đóng kết nối. Không chỉ gửi một sự kiện logout mà client có thể bỏ qua. Đây là thay đổi trực tiếp cần cho yêu cầu thu hồi mọi phiên của F02, không phải sửa nghiệp vụ chat hoặc F08.

Failed-login counters/lockout vẫn commit khi xác thực thất bại, thay vì bị rollback bởi exception UnauthorizedAccessException. OTP email cho pending login được gửi sau khi credential transaction kết thúc, tránh giữ khóa database trong lúc chờ SMTP.

Không triển khai riêng các nhóm F01/F04/F05/F07/F08/F09. Không tuyên bố hoàn tất toàn bộ F03; chỉ sửa tương tác phát phiên với thay đổi mật khẩu cần cho F02.

## File thay đổi trong nhóm này

| File | Mục đích |
|---|---|
| `Backend/CareNest_API/Services/AuthService.cs` | Policy trước OTP; đổi/reset nguyên tử; revoke mọi phiên; khóa phối hợp login/refresh; giữ attempts/lockout |
| `Backend/CareNest_API/Repositories/Interfaces/IUserRepository.cs` | Thêm hợp đồng transaction/credential lock |
| `Backend/CareNest_API/Repositories/UserRepository.cs` | Transaction, khóa hàng Users, reload, commit/rollback và clear tracking |
| `Backend/CareNest_API/Repositories/OtpRepository.cs` | Khóa OTP reset trong transaction; không đổi luồng OTP VerifyEmail |
| `Backend/CareNest_API/Services/JwtSessionValidation.cs` (mới) | Hàm OnTokenValidated dùng chung production và test, giữ nguyên logic |
| `Backend/CareNest_API/Services/SessionConnectionRegistry.cs` (mới) | Lưu handle kết nối cục bộ; capture/abort snapshot sau commit |
| `Backend/CareNest_API/Hubs/ChatHub.cs` | Đăng ký kết nối trong credential lock, chặn token cũ sau handshake và dọn handle |
| `Backend/CareNest_API/Program.cs` | Gắn callback JWT đã tách và đăng ký singleton connection registry; không đổi schema/config |
| `Backend/CareNest_API/Controllers/AuthController.cs` | Message đăng nhập lại sau đổi/reset thành công |
| `UI/CareNest_Web/Controllers/AuthController.cs` | Xóa session Web sau đổi mật khẩu và chuyển Login |
| `Backend/CareNest_API.Tests/PasswordSecurityTests.cs` (mới) | Regression nghiệp vụ, concurrency giả lập, fault injection, JWT/authorization |
| `Backend/CareNest_API.Tests/SessionSnapshotDb.cs` (mới) | Dữ liệu truy vấn in-memory cho callback JWT production |
| `Backend/CareNest_API.Tests/CredentialTransactionTests.cs` (mới) | Production repository/EF provider chạy với fake ADO connection để kiểm tra commit/rollback/clear tracking/SQL khóa |
| `Backend/CareNest_API.Tests/PasswordChangeWebTests.cs` (mới) | Web clear/redirect khi thành công; giữ session khi thất bại |
| `Backend/CareNest_API.Tests/PasswordSessionConnectionTests.cs` (mới) | Hub từ chối phiên revoked/used/expired/missing, cleanup khi lỗi và bảo toàn kết nối mới |
| `Backend/CareNest_API.Tests/SessionConnectionTransportTests.cs` (mới) | Test transport SignalR/WebSocket thật trên localhost với auth/data doubles |
| `Backend/CareNest_API.Tests/RoleSelectionTests.cs` | Truyền dependency registry mới vào fixture; giữ nguyên assertions và policy role |
| `Backend/CareNest_API.Tests/CareNest_API.Tests.csproj` | Thêm ProjectReference Web cho test controller thực tế; không thêm PackageReference |
| `docs/F02_F06_Implementation_20261026.md` (mới) | Báo cáo này |

## Test và build

| Kiểm tra cuối | Kết quả |
|---|---|
| Regression F02/F06 + Web + transaction repository + SignalR | **35 passed, 0 failed, 0 skipped** |
| Toàn bộ Backend solution tests, Release | **425 passed, 0 failed, 0 skipped** (390 cũ + 35 mới) |
| Backend Release build | Thành công; 0 warning, 0 error |
| Web Release build | Thành công; 0 warning, 0 error |
| `git diff --check` | Đạt |

Các lệnh chính:

```powershell
dotnet build Backend/CareNest_API.Tests/CareNest_API.Tests.csproj --no-restore -c Release -m:1
dotnet test Backend/CareNest_API.Tests/CareNest_API.Tests.csproj --no-build --no-restore -c Release --filter 'FullyQualifiedName~PasswordSecurityTests|FullyQualifiedName~PasswordChangeWebTests|FullyQualifiedName~CredentialTransactionTests|FullyQualifiedName~PasswordSessionConnectionTests|FullyQualifiedName~SessionConnectionTransportTests'
dotnet test Backend/CareNest_BackEnd.sln --no-build --no-restore -c Release -m:1 --logger 'trx;LogFileName=F02-F06-full-backend.trx'
dotnet build Backend/CareNest_BackEnd.sln --no-restore -c Release -m:1
dotnet build UI/CareNest_Web.sln --no-restore -c Release -m:1
```

Kết quả máy lưu tại `Backend/CareNest_API.Tests/TestResults/F02-F06-full-backend.trx` (được Git ignore). Restore ban đầu có NU1900 do không truy cập metadata NuGet trong giới hạn môi trường; restore lại với quyền phù hợp thành công. Các build cuối không có cảnh báo; không vô hiệu kiểm tra NuGet hoặc test để đạt.

### Phân biệt bằng chứng

1. **Service regression:** AuthService, OtpService, PasswordValidator, BCrypt và JwtService thật; repository cùng cơ chế transaction/khóa được mô phỏng. Test fail ở OTP save, password/session save, final save và commit; đối chiếu hash, OTP flags/attempts, token flags và khả năng dùng token trước/sau. Các test này chứng minh orchestration và hành vi với test double, không chứng minh SQL Server rollback dữ liệu thật.
2. **Repository transaction:** chạy UserRepository.WithCredentialLockAsync thật và EF Core SQL Server provider thật, nhưng ADO connection/transaction/reader là fake. Test kiểm tra callback nằm trong transaction đúng connection, query có khóa, reload, commit khi thành công, rollback và clear tracking khi callback/commit lỗi. Không phải kiểm thử SQL Server engine/lock manager/durability.
3. **Protected endpoint:** chạy AuthenticationMiddleware, JWT Bearer signature/lifetime validation và AuthorizationMiddleware thật, cùng callback production. Users/RefreshTokens dùng query data in-memory. Endpoint trả 204 trước đổi password, 401 với access cũ sau đổi/reset, 204 với phiên đăng nhập bằng password mới. Không mở listener cho các test HTTP middleware này.
4. **Web:** controller/service thật, HTTP response và ISession/TempData là fake; chưa browser E2E.
5. **SignalR:** unit test dùng HubCallerContext, data và transaction doubles; test transport riêng khởi động một ASP.NET test host trên cổng localhost tạm thời, bắt tay SignalR JSON và mở WebSocket thật, rồi xác nhận Abort đóng transport. Host dùng auth/data doubles; không khởi động Program production hay hosted jobs. Service tests kiểm tra Abort chỉ chạy sau commit và không chạy khi rollback. Chưa phải E2E password API + JWT + SQL + WebSocket trong cùng hệ thống thật.
6. **Database tích hợp thực tế: chưa chạy.** Không mở kết nối SQL Server/LocalDB, không tạo database test, bảng hoặc dữ liệu, không chạy script. Không suy rộng test giả lập thành bằng chứng transaction/locking trên database hiện tại.

## Giới hạn và rủi ro còn lại

- Cần SQL Server integration tests được cho phép trong môi trường cô lập để xác nhận khóa giữa nhiều DbContext/tiến trình, rollback thực tế, deadlock/timeout và tương tác với OTP cleanup/generate/những writer ngoài luồng auth. Chưa áp dụng schema/index mới; truy vấn khóa OTP theo Email/Purpose có thể khóa rộng nếu thiếu index phù hợp.
- Các request cùng tài khoản có thể chờ nhau trong lúc kiểm tra BCrypt/lưu token. Đây là đánh đổi có chủ đích để tránh phiên phát muộn thoát revoke. Không giữ account lock trong lúc gửi email pending-login.
- Nếu kết nối mất đúng lúc COMMIT, client có thể không biết chắc DB đã commit hay chưa. Code cố rollback và bỏ tracking; test fake không thể chứng minh tình trạng durable của SQL Server trong trường hợp mất xác nhận commit.
- Phạm vi kiểm chứng: request HTTP mới sau commit, kết nối/xác thực JWT mới và ngắt SignalR trên **một API process**. Không hủy request/hub invocation đã bắt đầu xử lý trước lúc thu hồi. Connection registry cục bộ không phát lệnh ngắt socket sang API process khác: nếu triển khai nhiều instance, token DB vẫn bị thu hồi và request HTTP/handshake mới bị chặn, nhưng cần cơ chế invalidation chia sẻ để ngắt ngay socket cũ trên các node khác. Chưa kiểm chứng hoặc bổ sung hạ tầng nhiều instance/backplane trong nhóm này; không tuyên bố đã đáp ứng ngắt socket đồng thời trên toàn cluster.
- Mobile không có màn đổi mật khẩu trong source đã rà; reset đã điều hướng về đăng nhập. Không sửa/chạy lại toàn bộ Flutter trong nhóm này; API field/route contract giữ nguyên.
- Không sửa các vấn đề khác trong báo cáo tổng thể. F02/F06 đã có implementation và regression coverage ở phạm vi nêu trên; chưa được chứng nhận end-to-end trên DB thật.

## Bảo toàn thay đổi của người dùng

Nội dung ba file có sẵn được đối chiếu SHA-256 trước/sau và giữ nguyên:

| File | SHA-256 |
|---|---|
| `Backend/CareNest_API/Data/CareNestDbContext.cs` | `D1AFAB68DFF6E2900775CF2D5A3CB7C8975A5C9CA6678DE0AB2CBEDC7FB38105` |
| `Backend/CareNest_API/appsettings.json` | `AFAA16105E0458F967F5A316E8C1CC68782B8E05F786FCA85815474DE1A08B89` |
| `Database/DBSQL22102026.sql` (untracked trước khi sửa) | `B25B66226703881516B7C77AEBC337BC3BF951E5CFC9C8EDC7E570112D1CC8CD` |

Giữ nguyên báo cáo tổng thể và thư mục `docs/database-review-20261023/` đã có sẵn. Dừng sau nhóm F02/F06 để người dùng review; không tự chuyển sang nhóm tiếp theo.
