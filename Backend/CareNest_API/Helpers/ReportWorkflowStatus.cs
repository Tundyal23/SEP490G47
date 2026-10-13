namespace CareNest_API.Helpers;

public static class ReportWorkflowStatus
{
    public const int Pending = 0;
    public const int ResolvedByModerator = 1;
    public const int Escalated = 2;
    public const int ClosedByManager = 3;
}
