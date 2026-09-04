using System;
using System.Collections.Generic;

namespace CareNest_API.Models;

public partial class CaregiverProfile
{
    public Guid Id { get; set; }

    public Guid UserId { get; set; }

    public string? Bio { get; set; }

    public int? YearsOfExperience { get; set; }

    public int? EducationLevel { get; set; }

    public decimal? ExpectedRateMin { get; set; }

    public decimal? ExpectedRateMax { get; set; }

    public int RateType { get; set; }

    public int? MaxTravelDistance { get; set; }

    public int VerificationStatus { get; set; }

    public DateTime? VerifiedAt { get; set; }

    public Guid? VerifiedBy { get; set; }

    public decimal? AverageRating { get; set; }

    public int TotalReviews { get; set; }

    public int ProfileCompleteness { get; set; }

    public DateTime CreatedAt { get; set; }

    public Guid? CreatedBy { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public Guid? UpdatedBy { get; set; }

    public bool IsDeleted { get; set; }

    public string? Embedding { get; set; }

    public DateTime? EmbeddingUpdatedAt { get; set; }

    public virtual ICollection<BookingRecord> BookingRecords { get; set; } = new List<BookingRecord>();

    public virtual ICollection<CareApplication> CareApplications { get; set; } = new List<CareApplication>();

    public virtual ICollection<CaregiverAvailability> CaregiverAvailabilities { get; set; } = new List<CaregiverAvailability>();

    public virtual ICollection<CaregiverCertificate> CaregiverCertificates { get; set; } = new List<CaregiverCertificate>();

    public virtual ICollection<CaregiverSkill> CaregiverSkills { get; set; } = new List<CaregiverSkill>();

    public virtual ICollection<Consultation> Consultations { get; set; } = new List<Consultation>();

    public virtual ICollection<ContactRequest> ContactRequests { get; set; } = new List<ContactRequest>();

    public virtual ICollection<FavoriteCareRequest> FavoriteCareRequests { get; set; } = new List<FavoriteCareRequest>();

    public virtual ICollection<FavoriteCaregiver> FavoriteCaregivers { get; set; } = new List<FavoriteCaregiver>();

    public virtual User User { get; set; } = null!;

    public virtual ICollection<VerificationRequest> VerificationRequests { get; set; } = new List<VerificationRequest>();

    public virtual User? VerifiedByNavigation { get; set; }
}
