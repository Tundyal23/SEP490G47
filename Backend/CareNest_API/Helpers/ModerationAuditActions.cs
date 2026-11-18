namespace CareNest_API.Helpers;

public static class ModerationAuditActions
{
    public const string Prefix = "Moderator.";

    public const string CareRequestApproved = "Moderator.CareRequest.Approved";
    public const string CareRequestRejected = "Moderator.CareRequest.Rejected";
    public const string CareRequestHidden = "Moderator.CareRequest.Hidden";
    public const string CareRequestDeactivated = "Moderator.CareRequest.Deactivated";
    public const string VerificationApproved = "Moderator.Verification.Approved";
    public const string VerificationRejected = "Moderator.Verification.Rejected";
    public const string ReportResolved = "Moderator.Report.Resolved";
    public const string ReportEscalated = "Moderator.Report.Escalated";
    public const string ReportActivated = "Moderator.Report.Activated";
    public const string ReportDeactivated = "Moderator.Report.Deactivated";
    public const string AccountStatusChanged = "Moderator.Account.StatusChanged";
    public const string NotificationSent = "Moderator.Notification.Sent";
    public const string BlogCreated = "Moderator.Blog.Created";
    public const string BlogUpdated = "Moderator.Blog.Updated";
    public const string BlogActivated = "Moderator.Blog.Activated";
    public const string BlogDeactivated = "Moderator.Blog.Deactivated";
    public const string FaqCreated = "Moderator.FAQ.Created";
    public const string FaqUpdated = "Moderator.FAQ.Updated";
    public const string FaqActivated = "Moderator.FAQ.Activated";
    public const string FaqDeactivated = "Moderator.FAQ.Deactivated";
    public const string BlogCategoryCreated = "Moderator.BlogCategory.Created";
    public const string BlogCategoryUpdated = "Moderator.BlogCategory.Updated";
    public const string BlogCategoryActivated = "Moderator.BlogCategory.Activated";
    public const string BlogCategoryDeactivated = "Moderator.BlogCategory.Deactivated";
}
