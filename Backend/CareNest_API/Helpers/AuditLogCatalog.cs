namespace CareNest_API.Helpers;

public static class AuditLogCatalog
{
    public const string AdminRoleGroup = "Admin";
    public const string ManagerRoleGroup = "Manager";
    public const string ModeratorRoleGroup = "Moderator";
    public const string CustomerSupportRoleGroup = "CustomerSupport";
    public const string OtherRoleGroup = "Other";

    public static readonly IReadOnlyList<string> RoleGroups =
    [AdminRoleGroup, ManagerRoleGroup, ModeratorRoleGroup, CustomerSupportRoleGroup, OtherRoleGroup];

    public static string GetRoleGroup(string action)
    {
        if (action.StartsWith("Admin.", StringComparison.Ordinal)) return AdminRoleGroup;
        if (action.StartsWith("Manager.", StringComparison.Ordinal)) return ManagerRoleGroup;
        if (action.StartsWith("Moderator.", StringComparison.Ordinal)) return ModeratorRoleGroup;
        if (action.StartsWith("CustomerSupport.", StringComparison.Ordinal)) return CustomerSupportRoleGroup;
        return OtherRoleGroup;
    }

    public static string GetActionLabel(string action) => action switch
    {
        AdminInternalStaffAuditActions.Created => "Tạo tài khoản nhân sự nội bộ",
        AdminInternalStaffAuditActions.Updated => "Cập nhật tài khoản nhân sự nội bộ",
        AdminInternalStaffAuditActions.StatusChanged => "Thay đổi trạng thái tài khoản nhân sự",
        AdminInternalStaffAuditActions.RoleChanged => "Thay đổi role nhân sự",
        AdminMasterDataAuditActions.SkillCreated => "Tạo kỹ năng",
        AdminMasterDataAuditActions.SkillUpdated => "Cập nhật kỹ năng",
        AdminMasterDataAuditActions.SkillStatusChanged => "Thay đổi trạng thái kỹ năng",
        AdminMasterDataAuditActions.ContractTemplateCreated => "Tạo mẫu hợp đồng",
        AdminMasterDataAuditActions.ContractTemplateUpdated => "Cập nhật mẫu hợp đồng",
        AdminMasterDataAuditActions.ContractTemplateStatusChanged => "Thay đổi trạng thái mẫu hợp đồng",
        AdminSystemConfigurationAuditActions.Updated => "Cập nhật cấu hình hệ thống",
        AdminSystemAnnouncementAuditActions.Created => "Gửi thông báo hệ thống",
        AdminSystemAnnouncementAuditActions.Updated => "Cập nhật thông báo hệ thống",
        AdminSystemAnnouncementAuditActions.StatusChanged => "Thay đổi trạng thái thông báo hệ thống",
        AccountAuditActions.ManagerAccountStatusChanged => "Thay đổi trạng thái tài khoản",
        ManagerAuditActions.ReportDecisionRecorded => "Ghi nhận quyết định report nghiêm trọng",
        ManagerAuditActions.SubscriptionPlanCreated => "Tạo gói đăng ký",
        ManagerAuditActions.SubscriptionPlanUpdated => "Cập nhật gói đăng ký",
        ManagerAuditActions.SubscriptionPlanStatusChanged => "Thay đổi trạng thái gói đăng ký",
        ManagerAuditActions.SubscriptionPlanDisplayOrderChanged => "Thay đổi thứ tự hiển thị gói đăng ký",
        ManagerAuditActions.BusinessReportExported => "Xuất báo cáo nghiệp vụ",
        ManagerAuditActions.SkillCreated => "Tạo kỹ năng",
        ManagerAuditActions.SkillUpdated => "Cập nhật kỹ năng",
        ManagerAuditActions.SkillStatusChanged => "Thay đổi trạng thái kỹ năng",
        ManagerAuditActions.ContractTemplateCreated => "Tạo mẫu hợp đồng",
        ManagerAuditActions.ContractTemplateUpdated => "Cập nhật mẫu hợp đồng",
        ManagerAuditActions.ContractTemplateStatusChanged => "Thay đổi trạng thái mẫu hợp đồng",
        ManagerAuditActions.AnnouncementCreated => "Gửi thông báo hệ thống",
        ManagerAuditActions.AnnouncementUpdated => "Cập nhật thông báo hệ thống",
        ManagerAuditActions.AnnouncementStatusChanged => "Thay đổi trạng thái thông báo hệ thống",
        "Manager.Account.Created" => "Tạo tài khoản",
        "Manager.Account.Updated" => "Cập nhật tài khoản",
        "Manager.Account.PasswordReset" => "Quản trị viên đặt lại mật khẩu",
        "Admin.Account.PasswordReset" => "Quản trị viên đặt lại mật khẩu",
        "Account.PasswordResetByOtp" => "Đặt lại mật khẩu bằng OTP",
        "Manager.Account.RoleChanged" => "Đổi vai trò tài khoản",
        "Manager.Account.Deactivated" => "Vô hiệu hóa tài khoản",
        "Manager.Account.Restored" => "Khôi phục tài khoản",
        ModerationAuditActions.CareRequestApproved => "Duyệt yêu cầu chăm sóc",
        ModerationAuditActions.CareRequestRejected => "Từ chối yêu cầu chăm sóc",
        ModerationAuditActions.CareRequestHidden => "Ẩn bài đăng chăm sóc",
        ModerationAuditActions.CareRequestDeactivated => "Vô hiệu hóa yêu cầu chăm sóc",
        ModerationAuditActions.VerificationApproved => "Duyệt xác minh Caregiver",
        ModerationAuditActions.VerificationRejected => "Từ chối xác minh Caregiver",
        ModerationAuditActions.ReportResolved => "Xử lý report",
        ModerationAuditActions.AccountStatusChanged => "Khóa hoặc mở khóa tài khoản",
        ModerationAuditActions.ReportEscalated => "Đánh dấu report nghiêm trọng",
        ModerationAuditActions.ReportActivated => "Kích hoạt report",
        ModerationAuditActions.ReportDeactivated => "Vô hiệu hóa report",
        ModerationAuditActions.NotificationSent => "Gửi thông báo kiểm duyệt",
        ModerationAuditActions.BlogCreated => "Tạo bài viết",
        ModerationAuditActions.BlogUpdated => "Cập nhật bài viết",
        ModerationAuditActions.BlogActivated => "Xuất bản bài viết",
        ModerationAuditActions.BlogDeactivated => "Ẩn bài viết",
        ModerationAuditActions.FaqCreated => "Tạo FAQ",
        ModerationAuditActions.FaqUpdated => "Cập nhật FAQ",
        ModerationAuditActions.FaqActivated => "Xuất bản FAQ",
        ModerationAuditActions.FaqDeactivated => "Ẩn FAQ",
        ModerationAuditActions.BlogCategoryCreated => "Tạo danh mục blog",
        ModerationAuditActions.BlogCategoryUpdated => "Cập nhật danh mục blog",
        ModerationAuditActions.BlogCategoryActivated => "Kích hoạt danh mục blog",
        ModerationAuditActions.BlogCategoryDeactivated => "Vô hiệu hóa danh mục blog",
        CustomerSupportAuditActions.Created => "Tạo yêu cầu hỗ trợ",
        CustomerSupportAuditActions.Assigned => "Phân công yêu cầu hỗ trợ",
        CustomerSupportAuditActions.StatusChanged => "Cập nhật trạng thái yêu cầu hỗ trợ",
        CustomerSupportAuditActions.NoteAdded => "Thêm ghi chú hỗ trợ",
        CustomerSupportLoginAssistanceAuditActions.LoginAssistanceViewed => "Tra cứu hỗ trợ đăng nhập",
        CustomerSupportLoginAssistanceAuditActions.VerificationOtpResent => "Gửi lại OTP xác thực",
        CustomerSupportLoginAssistanceAuditActions.PasswordResetOtpSent => "Gửi OTP đặt lại mật khẩu",
        CustomerSupportNotificationAuditActions.DirectNotificationSent => "Gửi thông báo hỗ trợ trực tiếp",
        CustomerSupportCustomerInformationAuditActions.OverviewViewed => "Tra cứu thông tin khách hàng",
        _ => action
    };
}
