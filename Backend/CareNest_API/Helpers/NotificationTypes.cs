namespace CareNest_API.Helpers;

public static class NotificationTypes
{
    public const int SubscriptionReminder = 1;
    public const int CareRequestReceived = 2;
    public const int CareRequestApproved = 3;
    public const int CareRequestRejected = 4;
    public const int AdminBroadcast = 5;
    public const int SubscriptionPurchased = 6;
    public const int CareRequestScheduled = 7;
    public const int CareRequestCancelled = 8;
    public const int CareRequestPending = 9;
    public const int CaregiverProfileFavorited = 10;
    public const int VerificationRequestSubmitted = 98;
    public const int ReportSubmitted = 92;
    public const int MessageToModerator = 93;
    public const int CareReviewRequired = 94;
    public const int VerificationRequestApproved = 95;
    public const int VerificationRequestRejected = 96;
    public const int VerificationRequestCreated = 97;
    public const int CareRequestSubmitted = 11;
    public const int FamilyContactRequestReceived = 12;
    public const int FamilyContactRequestAccepted = 13;
    public const int FamilyContactRequestRejected = 14;
    public const int ShiftOffer = 15;
    public const int ShiftAccepted = 16;
    public const int ShiftDeclined = 17;
    public const int ShiftCompleted = 18;
    public const int ShiftConfirmed = 19;
    public const int BookingExpired = 20;
    public const int ContractCreated = 21;
    public const int ShiftCancelled = 22;
    public const int CareApplicationReceived = 23;
    public const int CareApplicationSubmitted = 24;
    public const int CareApplicationApproved = 25;
    public const int CareApplicationRejected = 26;
    public const int ModeratorBroadcast = 99;

    public static string getLabel(int type) => type switch
    {
        SubscriptionReminder => "Nhắc gia hạn gói",
        CareRequestReceived => "Có yêu cầu chăm sóc mới",
        CareRequestApproved => "Yêu cầu chăm sóc được chấp nhận",
        CareRequestRejected => "Yêu cầu chăm sóc bị từ chối",
        AdminBroadcast => "Thông báo từ Admin",
        SubscriptionPurchased => "Đăng ký gói thành công",
        CareRequestScheduled => "Yêu cầu chăm sóc đã được lên lịch",
        CareRequestCancelled => "Yêu cầu chăm sóc bị hủy",
        CareRequestPending => "Yêu cầu chăm sóc đang chờ xử lý",
        CaregiverProfileFavorited => "Hồ sơ người chăm sóc được yêu thích",
        VerificationRequestSubmitted => "Yêu cầu xác minh mới",
        ReportSubmitted => "Báo cáo mới",
        MessageToModerator => "Tin nhắn tới moderator",
        CareReviewRequired => "Yêu cầu chăm sóc cần duyệt",
        VerificationRequestApproved => "Yêu cầu xác minh được chấp thuận",
        VerificationRequestRejected => "Yêu cầu xác minh bị từ chối",
        VerificationRequestCreated => "Đã gửi yêu cầu xác minh",
        CareRequestSubmitted => "Đã gửi yêu cầu chăm sóc",
        FamilyContactRequestReceived => "Nhận yêu cầu liên hệ từ gia đình",
        FamilyContactRequestAccepted => "Yêu cầu liên hệ được chấp nhận",
        FamilyContactRequestRejected => "Yêu cầu liên hệ bị từ chối",
        ShiftOffer => "Đề nghị ca làm việc",
        ShiftAccepted => "Đã chấp nhận đề nghị ca",
        ShiftDeclined => "Từ chối đề nghị ca",
        ShiftCompleted => "Ca làm việc đã hoàn thành",
        ShiftConfirmed => "Xác nhận ca làm việc",
        BookingExpired => "Booking đã hết hạn",
        ContractCreated => "Hợp đồng đã được tạo",
        ShiftCancelled => "Ca làm việc đã bị hủy",
        CareApplicationReceived => "Có đơn ứng tuyển mới",
        CareApplicationSubmitted => "Đã gửi đơn ứng tuyển",
        CareApplicationApproved => "Đơn ứng tuyển được chấp nhận",
        CareApplicationRejected => "Đơn ứng tuyển bị từ chối",
        ModeratorBroadcast => "Thông báo từ Moderator",
        _ => "Thông báo hệ thống"
    };
}
