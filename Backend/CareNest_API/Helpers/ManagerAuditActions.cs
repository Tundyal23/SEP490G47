namespace CareNest_API.Helpers;

public static class ManagerAuditActions
{
    public const string Prefix = "Manager.";
    public const string ReportDecisionRecorded = "Manager.Report.DecisionRecorded";
    public const string SubscriptionPlanCreated = "Manager.SubscriptionPlan.Created";
    public const string SubscriptionPlanUpdated = "Manager.SubscriptionPlan.Updated";
    public const string SubscriptionPlanStatusChanged = "Manager.SubscriptionPlan.StatusChanged";
    public const string SubscriptionPlanDisplayOrderChanged = "Manager.SubscriptionPlan.DisplayOrderChanged";
    public const string BusinessReportExported = "Manager.BusinessReport.Exported";
    public const string SkillCreated = "Manager.Skill.Created";
    public const string SkillUpdated = "Manager.Skill.Updated";
    public const string SkillStatusChanged = "Manager.Skill.StatusChanged";
    public const string ContractTemplateCreated = "Manager.ContractTemplate.Created";
    public const string ContractTemplateUpdated = "Manager.ContractTemplate.Updated";
    public const string ContractTemplateStatusChanged = "Manager.ContractTemplate.StatusChanged";
    public const string AnnouncementCreated = "Manager.SystemAnnouncement.Created";
    public const string AnnouncementUpdated = "Manager.SystemAnnouncement.Updated";
    public const string AnnouncementStatusChanged = "Manager.SystemAnnouncement.StatusChanged";
}
