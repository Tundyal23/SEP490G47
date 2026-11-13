namespace CareNest_API.Services;

public sealed class EmailDeliveryException(Exception innerException)
    : InvalidOperationException(
        "Hiện không thể gửi mã xác thực email. Vui lòng liên hệ quản trị viên để kiểm tra dịch vụ gửi email, rồi thử lại.",
        innerException);
