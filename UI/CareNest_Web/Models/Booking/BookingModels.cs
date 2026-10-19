namespace CareNest_Web.Models.Booking;

public sealed class BookingPage
{
    public IReadOnlyList<BookingItem> Items { get; set; } = [];
    public int Total { get; set; }
    public bool IsFamily { get; set; }
    public string? Error { get; set; }
}
public sealed class BookingListResponse
{
    public List<BookingItem> Items { get; set; } = [];
    public int Total { get; set; }
}
public sealed class BookingParty
{
    public string FullName { get; set; } = string.Empty;
}
public sealed class BookingItem
{
    public Guid Id { get; set; }
    public Guid CareRequestId { get; set; }
    public string CareRequestTitle { get; set; } = string.Empty;
    public DateOnly StartDate { get; set; }
    public DateOnly? EndDate { get; set; }
    public decimal? AgreedRate { get; set; }
    public string StatusLabel { get; set; } = string.Empty;
    public string LifecycleLabel { get; set; } = string.Empty;
    public bool CanFamilyEdit { get; set; }
    public List<BookingScheduleSlot> ScheduleSlots { get; set; } = [];
    public bool CanCaregiverRespond { get; set; }
    public BookingParty Family { get; set; } = new();
    public BookingParty Caregiver { get; set; } = new();
    public CareAgreement? CareAgreement { get; set; }
}
public sealed class CareAgreement
{
    public Guid Id { get; set; }
    public string ContractContent { get; set; } = string.Empty;
    public string StatusLabel { get; set; } = string.Empty;
    public bool SignedByFamily { get; set; }
    public bool SignedByCaregiver { get; set; }
    public bool CanCurrentUserSign { get; set; }
    public bool CanDownloadPdf { get; set; }
    public List<BookingScheduleSlot> ScheduleSlots { get; set; } = [];
}
public sealed class BookingScheduleSlot
{
    public int DayOfWeek { get; set; }
    public int TimeSlot { get; set; }
}
public sealed class BookingEditPage
{
    public Guid Id { get; set; }
    public string CareRequestTitle { get; set; } = "";
    public DateOnly StartDate { get; set; }
    public DateOnly EndDate { get; set; }
    public decimal? AgreedRate { get; set; }
    public List<BookingScheduleSlot> ScheduleSlots { get; set; } = [];
    public string? Error { get; set; }
}
public sealed class ApprovedApplication
{
    public Guid CareApplicationId { get; set; }
    public Guid CareRequestId { get; set; }
    public string CareRequestTitle { get; set; } = string.Empty;
    public BookingParty Caregiver { get; set; } = new();
}
public sealed class BookingCreatePage
{
    public List<ApprovedApplication> Applications { get; set; } = [];
    public Guid CareApplicationId { get; set; }
    public DateOnly? StartDate { get; set; }
    public DateOnly? EndDate { get; set; }
    public decimal? AgreedRate { get; set; }
    public string? Error { get; set; }
}
public sealed class AgreementListResponse
{
    public List<AgreementListItem> Items { get; set; } = [];
    public int Total { get; set; }
}
public sealed class AgreementListItem
{
    public Guid Id { get; set; }
    public Guid BookingId { get; set; }
    public string CareRequestTitle { get; set; } = string.Empty;
    public string StatusLabel { get; set; } = string.Empty;
    public bool CanCurrentUserSign { get; set; }
    public bool SignedByFamily { get; set; }
    public bool SignedByCaregiver { get; set; }
    public BookingParty Family { get; set; } = new();
    public BookingParty Caregiver { get; set; } = new();
}
public sealed class AgreementPage
{
    public IReadOnlyList<AgreementListItem> Items { get; set; } = [];
    public bool IsFamily { get; set; }
    public string? Error { get; set; }
}
