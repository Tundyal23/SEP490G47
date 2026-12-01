using System;
using System.Collections.Generic;
using CareNest_API.Models;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Data;

public partial class CareNestDbContext : DbContext
{
    public CareNestDbContext()
    {
    }

    public CareNestDbContext(DbContextOptions<CareNestDbContext> options)
        : base(options)
    {
    }

    public virtual DbSet<AuditLog> AuditLogs { get; set; }

    public virtual DbSet<Blog> Blogs { get; set; }

    public virtual DbSet<BlogCategory> BlogCategories { get; set; }

    public virtual DbSet<BookingRecord> BookingRecords { get; set; }

    public virtual DbSet<CareApplication> CareApplications { get; set; }

    public virtual DbSet<CareRequest> CareRequests { get; set; }

    public virtual DbSet<CareRequirement> CareRequirements { get; set; }

    public virtual DbSet<CareScheduleRequirement> CareScheduleRequirements { get; set; }

    public virtual DbSet<CareTaskEvidence> CareTaskEvidences { get; set; }

    public virtual DbSet<CareTaskOccurrence> CareTaskOccurrences { get; set; }

    public virtual DbSet<CareTaskStatusHistory> CareTaskStatusHistories { get; set; }

    public virtual DbSet<CareTaskTemplate> CareTaskTemplates { get; set; }

    public virtual DbSet<CaregiverAvailability> CaregiverAvailabilities { get; set; }

    public virtual DbSet<CaregiverCertificate> CaregiverCertificates { get; set; }

    public virtual DbSet<CaregiverProfile> CaregiverProfiles { get; set; }

    public virtual DbSet<CaregiverSkill> CaregiverSkills { get; set; }

    public virtual DbSet<Consultation> Consultations { get; set; }

    public virtual DbSet<ContactRequest> ContactRequests { get; set; }

    public virtual DbSet<Contract> Contracts { get; set; }

    public virtual DbSet<ContractScheduleSlot> ContractScheduleSlots { get; set; }

    public virtual DbSet<ContractTemplate> ContractTemplates { get; set; }

    public virtual DbSet<CustomerSupportRequest> CustomerSupportRequests { get; set; }

    public virtual DbSet<CustomerSupportRequestNote> CustomerSupportRequestNotes { get; set; }

    public virtual DbSet<Conversation> Conversations { get; set; }

    public virtual DbSet<ConversationParticipant> ConversationParticipants { get; set; }

    public virtual DbSet<ElderProfile> ElderProfiles { get; set; }

    public virtual DbSet<FAQ> FAQs { get; set; }

    public virtual DbSet<FamilyProfile> FamilyProfiles { get; set; }

    public virtual DbSet<FavoriteCareRequest> FavoriteCareRequests { get; set; }

    public virtual DbSet<FavoriteCaregiver> FavoriteCaregivers { get; set; }

    public virtual DbSet<Message> Messages { get; set; }

    public virtual DbSet<Notification> Notifications { get; set; }

    public virtual DbSet<OtpCode> OtpCodes { get; set; }

    public virtual DbSet<RefreshToken> RefreshTokens { get; set; }

    public virtual DbSet<Report> Reports { get; set; }

    public virtual DbSet<Review> Reviews { get; set; }

    public virtual DbSet<Role> Roles { get; set; }

    public virtual DbSet<Skill> Skills { get; set; }

    public virtual DbSet<SubscriptionPlan> SubscriptionPlans { get; set; }

    public virtual DbSet<SystemSetting> SystemSettings { get; set; }

    public virtual DbSet<Transaction> Transactions { get; set; }

    public virtual DbSet<User> Users { get; set; }

    public virtual DbSet<UserPushDevice> UserPushDevices { get; set; }

    public virtual DbSet<UserRole> UserRoles { get; set; }

    public virtual DbSet<UserSubscription> UserSubscriptions { get; set; }

    public virtual DbSet<VerificationDocument> VerificationDocuments { get; set; }

    public virtual DbSet<VerificationRequest> VerificationRequests { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<AuditLog>(entity =>
        {
            entity.HasIndex(e => new { e.Action, e.CreatedAt }, "IX_AuditLogs_Action_CreatedAt")
                .IsDescending(false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.UserId, e.CreatedAt }, "IX_AuditLogs_UserId_CreatedAt")
                .IsDescending(false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.EntityType, e.EntityId, e.CreatedAt }, "IX_AuditLogs_EntityType_EntityId_CreatedAt")
                .IsDescending(false, false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Action).HasMaxLength(100);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.EntityType).HasMaxLength(50);
            entity.Property(e => e.IpAddress).HasMaxLength(45);
            entity.Property(e => e.UserAgent).HasMaxLength(500);

            entity.HasOne(d => d.User).WithMany(p => p.AuditLogs)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK_AuditLogs_Users");
        });

        modelBuilder.Entity<Blog>(entity =>
        {
            entity.HasIndex(e => e.AuthorUserId, "IX_Blogs_AuthorUserId");

            entity.HasIndex(e => e.CategoryId, "IX_Blogs_CategoryId");

            entity.HasIndex(e => new { e.Status, e.PublishedAt }, "IX_Blogs_Status_PublishedAt")
                .IsDescending(false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.Slug, "UQ_Blogs_Slug")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Slug).HasMaxLength(300);
            entity.Property(e => e.Summary).HasMaxLength(500);
            entity.Property(e => e.ThumbnailUrl).HasMaxLength(500);
            entity.Property(e => e.Title).HasMaxLength(300);

            entity.HasOne(d => d.AuthorUser).WithMany(p => p.Blogs)
                .HasForeignKey(d => d.AuthorUserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Blogs_Users");

            entity.HasOne(d => d.Category).WithMany(p => p.Blogs)
                .HasForeignKey(d => d.CategoryId)
                .HasConstraintName("FK_Blogs_BlogCategories");
        });

        modelBuilder.Entity<BlogCategory>(entity =>
        {
            entity.HasIndex(e => e.Slug, "UQ_BlogCategories_Slug")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Name).HasMaxLength(100);
            entity.Property(e => e.Slug).HasMaxLength(100);
        });

        modelBuilder.Entity<BookingRecord>(entity =>
        {
            entity.HasIndex(e => e.CareApplicationId, "IX_BookingRecords_CareApplicationId").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.CaregiverProfileId, "IX_BookingRecords_CaregiverProfileId");

            entity.HasIndex(e => e.ContractTemplateId, "IX_BookingRecords_ContractTemplateId");

            entity.HasIndex(e => e.FamilyProfileId, "IX_BookingRecords_FamilyProfileId");

            entity.HasIndex(e => e.Status, "IX_BookingRecords_Status").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.AgreedRate).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.CaregiverDeclineReason).HasMaxLength(500);

            entity.HasOne(d => d.CareApplication).WithMany(p => p.BookingRecords)
                .HasForeignKey(d => d.CareApplicationId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_BookingRecords_CareApplications");

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.BookingRecords)
                .HasForeignKey(d => d.CaregiverProfileId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_BookingRecords_CaregiverProfiles");

            entity.HasOne(d => d.ContractTemplate).WithMany(p => p.BookingRecords)
                .HasForeignKey(d => d.ContractTemplateId)
                .HasConstraintName("FK_BookingRecords_ContractTemplates");

            entity.HasOne(d => d.FamilyProfile).WithMany(p => p.BookingRecords)
                .HasForeignKey(d => d.FamilyProfileId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_BookingRecords_FamilyProfiles");
        });

        modelBuilder.Entity<CareApplication>(entity =>
        {
            entity.HasIndex(e => e.CareRequestId, "IX_CareApplications_CareRequestId").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.CaregiverProfileId, "IX_CareApplications_CaregiverProfileId").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.Status, "IX_CareApplications_Status").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.CareRequestId, e.CaregiverProfileId }, "UQ_CareApplications_CareRequestId_CaregiverProfileId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.RejectionReason).HasMaxLength(500);

            entity.HasOne(d => d.CareRequest).WithMany(p => p.CareApplications)
                .HasForeignKey(d => d.CareRequestId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareApplications_CareRequests");

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.CareApplications)
                .HasForeignKey(d => d.CaregiverProfileId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareApplications_CaregiverProfiles");
        });

        modelBuilder.Entity<CareTaskTemplate>(entity =>
        {
            entity.HasIndex(e => e.ContractId, "IX_CareTaskTemplates_ContractId");
            entity.HasIndex(e => e.ElderProfileId, "IX_CareTaskTemplates_ElderProfileId");
            entity.HasIndex(e => new { e.ContractId, e.IsActive }, "IX_CareTaskTemplates_ContractId_IsActive")
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Description).HasMaxLength(2000);
            entity.Property(e => e.EndDate).HasColumnType("date");
            entity.Property(e => e.StartDate).HasColumnType("date");
            entity.Property(e => e.ScheduledStartTime).HasColumnType("time");
            entity.Property(e => e.ScheduledEndTime).HasColumnType("time");
            entity.Property(e => e.TimeZoneId).HasMaxLength(200).HasDefaultValue("SE Asia Standard Time");
            entity.Property(e => e.Title).HasMaxLength(400);
            entity.Property(e => e.IsActive).HasDefaultValue(true);

            entity.HasOne(e => e.Contract).WithMany()
                .HasForeignKey(e => e.ContractId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareTaskTemplates_Contracts");
            entity.HasOne(e => e.ElderProfile).WithMany()
                .HasForeignKey(e => e.ElderProfileId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareTaskTemplates_ElderProfiles");
            entity.HasOne<User>().WithMany()
                .HasForeignKey(e => e.CreatedBy)
                .HasConstraintName("FK_CareTaskTemplates_CreatedBy");
            entity.HasOne<User>().WithMany()
                .HasForeignKey(e => e.UpdatedBy)
                .HasConstraintName("FK_CareTaskTemplates_UpdatedBy");
        });

        modelBuilder.Entity<CareTaskOccurrence>(entity =>
        {
            entity.HasIndex(e => new { e.CareTaskTemplateId, e.ScheduledStartAtUtc }, "UQ_CareTaskOccurrences_Template_ScheduledStart")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");
            entity.HasIndex(e => new { e.Status, e.ScheduledStartAtUtc }, "IX_CareTaskOccurrences_Status_ScheduledStart")
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CompletedAt).HasColumnType("datetime2");
            entity.Property(e => e.CompletionNote).HasMaxLength(2000);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.ReminderSentAt).HasColumnType("datetime2");
            entity.Property(e => e.ScheduledEndAtUtc).HasColumnType("datetime2");
            entity.Property(e => e.ScheduledStartAtUtc).HasColumnType("datetime2");

            entity.HasOne(e => e.CareTaskTemplate).WithMany(e => e.CareTaskOccurrences)
                .HasForeignKey(e => e.CareTaskTemplateId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareTaskOccurrences_CareTaskTemplates");
            entity.HasOne(e => e.CompletedByUser).WithMany()
                .HasForeignKey(e => e.CompletedByUserId)
                .HasConstraintName("FK_CareTaskOccurrences_CompletedBy");
            entity.HasOne(e => e.CreatedByNavigation).WithMany()
                .HasForeignKey(e => e.CreatedBy)
                .HasConstraintName("FK_CareTaskOccurrences_CreatedBy");
            entity.HasOne(e => e.UpdatedByNavigation).WithMany()
                .HasForeignKey(e => e.UpdatedBy)
                .HasConstraintName("FK_CareTaskOccurrences_UpdatedBy");
        });

        modelBuilder.Entity<CareTaskEvidence>(entity =>
        {
            entity.HasIndex(e => e.CareTaskOccurrenceId, "IX_CareTaskEvidences_OccurrenceId")
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.FileName).HasMaxLength(510);
            entity.Property(e => e.MimeType).HasMaxLength(200);
            entity.Property(e => e.StorageKey).HasMaxLength(1000);
            entity.Property(e => e.StorageProvider).HasMaxLength(100).HasDefaultValue("AzureBlob");
            entity.Property(e => e.UploadedAt).HasDefaultValueSql("(getutcdate())");

            entity.HasOne(e => e.CareTaskOccurrence).WithMany(e => e.CareTaskEvidences)
                .HasForeignKey(e => e.CareTaskOccurrenceId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareTaskEvidences_CareTaskOccurrences");
            entity.HasOne(e => e.UploadedByUser).WithMany()
                .HasForeignKey(e => e.UploadedByUserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareTaskEvidences_UploadedBy");
        });

        modelBuilder.Entity<CareTaskStatusHistory>(entity =>
        {
            entity.HasIndex(e => new { e.CareTaskOccurrenceId, e.CreatedAt }, "IX_CareTaskStatusHistories_Occurrence_CreatedAt");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ActionType).HasMaxLength(100);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Note).HasMaxLength(2000);

            entity.HasOne(e => e.CareTaskOccurrence).WithMany(e => e.CareTaskStatusHistories)
                .HasForeignKey(e => e.CareTaskOccurrenceId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareTaskStatusHistories_CareTaskOccurrences");
            entity.HasOne(e => e.PerformedByUser).WithMany()
                .HasForeignKey(e => e.PerformedByUserId)
                .HasConstraintName("FK_CareTaskStatusHistories_PerformedBy");
        });

        modelBuilder.Entity<CareRequest>(entity =>
        {
            entity.HasIndex(e => new { e.Latitude, e.Longitude }, "IX_CareRequests_Coordinates").HasFilter("([IsDeleted]=(0) AND [Status]=(1))");

            entity.HasIndex(e => e.ElderProfileId, "IX_CareRequests_ElderProfileId").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.FamilyProfileId, "IX_CareRequests_FamilyProfileId").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.City, e.District }, "IX_CareRequests_Location").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.ModeratedBy, "IX_CareRequests_ModeratedBy");

            entity.HasIndex(e => new { e.RateMin, e.RateMax }, "IX_CareRequests_Rate").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.City, e.District, e.CreatedAt }, "IX_CareRequests_Search")
                .IsDescending(false, false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.Status, e.ModerationStatus }, "IX_CareRequests_Status").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.Status, e.ModerationStatus, e.IsDeleted }, "IX_CareRequests_StatusFilter").HasFilter("([IsDeleted]=(0) AND [Status]=(1))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.City).HasMaxLength(100);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.District).HasMaxLength(100);
            entity.Property(e => e.Latitude).HasColumnType("decimal(9, 6)");
            entity.Property(e => e.Location).HasMaxLength(500);
            entity.Property(e => e.Longitude).HasColumnType("decimal(9, 6)");
            entity.Property(e => e.ModerationNote).HasMaxLength(500);
            entity.Property(e => e.RateMax).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.RateMin).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.Title).HasMaxLength(200);

            entity.HasOne(d => d.ElderProfile).WithMany(p => p.CareRequests)
                .HasForeignKey(d => d.ElderProfileId)
                .HasConstraintName("FK_CareRequests_ElderProfiles");

            entity.HasOne(d => d.FamilyProfile).WithMany(p => p.CareRequests)
                .HasForeignKey(d => d.FamilyProfileId)
                .HasConstraintName("FK_CareRequests_FamilyProfiles");

            entity.HasOne(d => d.ModeratedByNavigation).WithMany(p => p.CareRequests)
                .HasForeignKey(d => d.ModeratedBy)
                .HasConstraintName("FK_CareRequests_ModeratedBy");
        });

        modelBuilder.Entity<CareRequirement>(entity =>
        {
            entity.HasIndex(e => new { e.CareRequestId, e.IsDeleted }, "IX_CareRequirements_CareRequest").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.SkillId, "IX_CareRequirements_SkillId");

            entity.HasIndex(e => new { e.CareRequestId, e.SkillId }, "UQ_CareRequirements_CareRequestId_SkillId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.IsRequired).HasDefaultValue(true);

            entity.HasOne(d => d.CareRequest).WithMany(p => p.CareRequirements)
                .HasForeignKey(d => d.CareRequestId)
                .HasConstraintName("FK_CareRequirements_CareRequests");

            entity.HasOne(d => d.Skill).WithMany(p => p.CareRequirements)
                .HasForeignKey(d => d.SkillId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CareRequirements_Skills");
        });

        modelBuilder.Entity<CareScheduleRequirement>(entity =>
        {
            entity.HasIndex(e => new { e.CareRequestId, e.DayOfWeek, e.TimeSlot }, "IX_CareScheduleRequirements_Lookup").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.CareRequestId, e.DayOfWeek, e.TimeSlot }, "UQ_CareScheduleRequirements").IsUnique();

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.IsRequired).HasDefaultValue(true);

            entity.HasOne(d => d.CareRequest).WithMany(p => p.CareScheduleRequirements)
                .HasForeignKey(d => d.CareRequestId)
                .HasConstraintName("FK_CareScheduleRequirements_CareRequests");
        });

        modelBuilder.Entity<CaregiverAvailability>(entity =>
        {
            entity.HasIndex(e => new { e.CaregiverProfileId, e.DayOfWeek, e.TimeSlot }, "IX_CaregiverAvailabilities_Lookup").HasFilter("([IsDeleted]=(0) AND [IsAvailable]=(1))");

            entity.HasIndex(e => new { e.CaregiverProfileId, e.DayOfWeek, e.TimeSlot }, "UQ_CaregiverAvailabilities_CaregiverProfileId_DayOfWeek_TimeSlot")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.IsAvailable).HasDefaultValue(true);

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.CaregiverAvailabilities)
                .HasForeignKey(d => d.CaregiverProfileId)
                .HasConstraintName("FK_CaregiverAvailabilities_CaregiverProfiles");
        });

        modelBuilder.Entity<CaregiverCertificate>(entity =>
        {
            entity.HasIndex(e => e.CaregiverProfileId, "IX_CaregiverCertificates_CaregiverProfileId");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CertificateUrl).HasMaxLength(500);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.IssuingOrganization).HasMaxLength(200);
            entity.Property(e => e.Name).HasMaxLength(200);

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.CaregiverCertificates)
                .HasForeignKey(d => d.CaregiverProfileId)
                .HasConstraintName("FK_CaregiverCertificates_CaregiverProfiles");
        });

        modelBuilder.Entity<CaregiverProfile>(entity =>
        {
            entity.HasIndex(e => e.AverageRating, "IX_CaregiverProfiles_AverageRating")
                .IsDescending()
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.ExpectedRateMin, e.ExpectedRateMax }, "IX_CaregiverProfiles_ExpectedRate").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.ExpectedRateMin, e.ExpectedRateMax }, "IX_CaregiverProfiles_Rate").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.UserId, "IX_CaregiverProfiles_UserId").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.VerificationStatus, e.IsDeleted }, "IX_CaregiverProfiles_VerificationFilter").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.VerificationStatus, "IX_CaregiverProfiles_VerificationStatus").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.VerifiedBy, "IX_CaregiverProfiles_VerifiedBy");

            entity.HasIndex(e => e.UserId, "UQ_CaregiverProfiles_UserId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.AverageRating).HasColumnType("decimal(3, 2)");
            entity.Property(e => e.Bio).HasMaxLength(2000);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.ExpectedRateMax).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.ExpectedRateMin).HasColumnType("decimal(18, 2)");

            entity.HasOne(d => d.User).WithOne(p => p.CaregiverProfileUser)
                .HasForeignKey<CaregiverProfile>(d => d.UserId)
                .HasConstraintName("FK_CaregiverProfiles_Users");

            entity.HasOne(d => d.VerifiedByNavigation).WithMany(p => p.CaregiverProfileVerifiedByNavigations)
                .HasForeignKey(d => d.VerifiedBy)
                .HasConstraintName("FK_CaregiverProfiles_VerifiedBy");
        });

        modelBuilder.Entity<CaregiverSkill>(entity =>
        {
            entity.HasIndex(e => new { e.CaregiverProfileId, e.IsDeleted }, "IX_CaregiverSkills_Profile").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.SkillId, "IX_CaregiverSkills_SkillId");

            entity.HasIndex(e => new { e.CaregiverProfileId, e.SkillId }, "UQ_CaregiverSkills_CaregiverProfileId_SkillId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.CaregiverSkills)
                .HasForeignKey(d => d.CaregiverProfileId)
                .HasConstraintName("FK_CaregiverSkills_CaregiverProfiles");

            entity.HasOne(d => d.Skill).WithMany(p => p.CaregiverSkills)
                .HasForeignKey(d => d.SkillId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CaregiverSkills_Skills");
        });

        modelBuilder.Entity<Consultation>(entity =>
        {
            entity.HasIndex(e => e.CareApplicationId, "IX_Consultations_CareApplicationId").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.CaregiverProfileId, "IX_Consultations_CaregiverProfileId");

            entity.HasIndex(e => e.FamilyProfileId, "IX_Consultations_FamilyProfileId");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.MeetingLink).HasMaxLength(500);
            entity.Property(e => e.Notes).HasMaxLength(1000);

            entity.HasOne(d => d.CareApplication).WithMany(p => p.Consultations)
                .HasForeignKey(d => d.CareApplicationId)
                .HasConstraintName("FK_Consultations_CareApplications");

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.Consultations)
                .HasForeignKey(d => d.CaregiverProfileId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Consultations_CaregiverProfiles");

            entity.HasOne(d => d.FamilyProfile).WithMany(p => p.Consultations)
                .HasForeignKey(d => d.FamilyProfileId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Consultations_FamilyProfiles");
        });

        modelBuilder.Entity<ContactRequest>(entity =>
        {
            entity.HasIndex(e => e.CaregiverProfileId, "IX_ContactRequests_CaregiverProfileId");

            entity.HasIndex(e => new { e.FamilyProfileId, e.CaregiverProfileId }, "UQ_ContactRequests_FamilyProfileId_CaregiverProfileId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Message).HasMaxLength(1000);
            entity.Property(e => e.ResponseMessage).HasMaxLength(1000);

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.ContactRequests)
                .HasForeignKey(d => d.CaregiverProfileId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ContactRequests_CaregiverProfiles");

            entity.HasOne(d => d.FamilyProfile).WithMany(p => p.ContactRequests)
                .HasForeignKey(d => d.FamilyProfileId)
                .HasConstraintName("FK_ContactRequests_FamilyProfiles");
        });

        modelBuilder.Entity<Contract>(entity =>
        {
            entity.HasIndex(e => e.BookingRecordId, "IX_Contracts_BookingRecordId").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.ContractTemplateId, "IX_Contracts_ContractTemplateId");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.ContractContent).HasColumnType("nvarchar(max)");
            entity.Property(e => e.FamilyNameSnapshot).HasMaxLength(201);
            entity.Property(e => e.CaregiverNameSnapshot).HasMaxLength(201);
            entity.Property(e => e.StartDateSnapshot).HasColumnType("date");
            entity.Property(e => e.EndDateSnapshot).HasColumnType("date");
            entity.Property(e => e.AgreedRateSnapshot).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.PdfUrl).HasMaxLength(500);

            entity.HasOne(d => d.BookingRecord).WithMany(p => p.Contracts)
                .HasForeignKey(d => d.BookingRecordId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Contracts_BookingRecords");

            entity.HasOne(d => d.ContractTemplate).WithMany(p => p.Contracts)
                .HasForeignKey(d => d.ContractTemplateId)
                .HasConstraintName("FK_Contracts_ContractTemplates");
        });

        modelBuilder.Entity<ContractScheduleSlot>(entity =>
        {
            entity.HasIndex(e => new { e.ContractId, e.DayOfWeek, e.TimeSlot }, "UQ_ContractScheduleSlots")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");
            entity.HasIndex(e => e.ContractId, "IX_ContractScheduleSlots_ContractId")
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.IsDeleted).HasDefaultValue(false);

            entity.HasOne(e => e.Contract).WithMany(e => e.ContractScheduleSlots)
                .HasForeignKey(e => e.ContractId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ContractScheduleSlots_Contracts");
            entity.HasOne<User>().WithMany()
                .HasForeignKey(e => e.CreatedBy)
                .HasConstraintName("FK_ContractScheduleSlots_CreatedBy");
            entity.HasOne<User>().WithMany()
                .HasForeignKey(e => e.UpdatedBy)
                .HasConstraintName("FK_ContractScheduleSlots_UpdatedBy");
        });

        modelBuilder.Entity<ContractTemplate>(entity =>
        {
            entity.HasIndex(e => e.IsActive, "UQ_ContractTemplates_OneActive")
                .IsUnique()
                .HasFilter("([IsActive]=(1) AND [IsDeleted]=(0))");
            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.IsActive).HasDefaultValue(true);
            entity.Property(e => e.Name).HasMaxLength(200);
            entity.Property(e => e.Version).HasMaxLength(50);
        });

        modelBuilder.Entity<CustomerSupportRequest>(entity =>
        {
            entity.HasIndex(e => new { e.Status, e.CreatedAt }, "IX_CustomerSupportRequests_Status_CreatedAt")
                .IsDescending(false, true)
                .HasFilter("([IsDeleted]=(0))");
            entity.HasIndex(e => e.RequesterUserId, "IX_CustomerSupportRequests_RequesterUserId")
                .HasFilter("([IsDeleted]=(0))");
            entity.HasIndex(e => e.AssignedSupportUserId, "IX_CustomerSupportRequests_AssignedSupportUserId")
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Category).HasMaxLength(100);
            entity.Property(e => e.Subject).HasMaxLength(400);
            entity.Property(e => e.RelatedEntityType).HasMaxLength(100);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(sysutcdatetime())");
            entity.Property(e => e.Status).HasDefaultValue(0);

            entity.HasOne(e => e.RequesterUser).WithMany()
                .HasForeignKey(e => e.RequesterUserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CustomerSupportRequests_Requester");
            entity.HasOne(e => e.AssignedSupportUser).WithMany()
                .HasForeignKey(e => e.AssignedSupportUserId)
                .HasConstraintName("FK_CustomerSupportRequests_AssignedSupport");
        });

        modelBuilder.Entity<CustomerSupportRequestNote>(entity =>
        {
            entity.HasIndex(e => new { e.CustomerSupportRequestId, e.CreatedAt }, "IX_CustomerSupportRequestNotes_RequestId_CreatedAt")
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(sysutcdatetime())");
            entity.Property(e => e.IsInternal).HasDefaultValue(true);

            entity.HasOne(e => e.CustomerSupportRequest).WithMany(e => e.CustomerSupportRequestNotes)
                .HasForeignKey(e => e.CustomerSupportRequestId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CustomerSupportRequestNotes_Request");
            entity.HasOne(e => e.AuthorUser).WithMany()
                .HasForeignKey(e => e.AuthorUserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_CustomerSupportRequestNotes_Author");
        });

        modelBuilder.Entity<Conversation>(entity =>
        {
            entity.HasIndex(e => e.LastMessageAt, "IX_Conversations_LastMessageAt")
                .IsDescending()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Title).HasMaxLength(200);
        });

        modelBuilder.Entity<ConversationParticipant>(entity =>
        {
            entity.HasIndex(e => e.UserId, "IX_ConversationParticipants_UserId");

            entity.HasIndex(e => new { e.ConversationId, e.UserId }, "UQ_ConversationParticipants_ConversationId_UserId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.JoinedAt).HasDefaultValueSql("(getutcdate())");

            entity.HasOne(d => d.Conversation).WithMany(p => p.ConversationParticipants)
                .HasForeignKey(d => d.ConversationId)
                .HasConstraintName("FK_ConversationParticipants_Conversations");

            entity.HasOne(d => d.User).WithMany(p => p.ConversationParticipants)
                .HasForeignKey(d => d.UserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ConversationParticipants_Users");
        });

        modelBuilder.Entity<ElderProfile>(entity =>
        {
            entity.HasIndex(e => e.FamilyProfileId, "IX_ElderProfiles_FamilyProfileId").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Characteristic).HasMaxLength(1000);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Notes).HasMaxLength(1000);
            entity.Property(e => e.SpecialNeeds).HasMaxLength(1000);

            entity.HasOne(d => d.FamilyProfile).WithMany(p => p.ElderProfiles)
                .HasForeignKey(d => d.FamilyProfileId)
                .HasConstraintName("FK_ElderProfiles_FamilyProfiles");
        });

        modelBuilder.Entity<FAQ>(entity =>
        {
            entity.HasIndex(e => new { e.Category, e.IsActive }, "IX_FAQs_Category_IsActive").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Category).HasMaxLength(100);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.IsActive).HasDefaultValue(true);
            entity.Property(e => e.Question).HasMaxLength(500);
        });

        modelBuilder.Entity<FamilyProfile>(entity =>
        {
            entity.HasIndex(e => e.UserId, "UQ_FamilyProfiles_UserId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.FamilyDescription).HasMaxLength(1000);

            entity.HasOne(d => d.User).WithOne(p => p.FamilyProfile)
                .HasForeignKey<FamilyProfile>(d => d.UserId)
                .HasConstraintName("FK_FamilyProfiles_Users");
        });

        modelBuilder.Entity<FavoriteCareRequest>(entity =>
        {
            entity.HasIndex(e => e.CareRequestId, "IX_FavoriteCareRequests_CareRequestId");

            entity.HasIndex(e => new { e.CaregiverProfileId, e.CareRequestId }, "UQ_FavoriteCareRequests_CaregiverProfileId_CareRequestId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Note).HasMaxLength(500);

            entity.HasOne(d => d.CareRequest).WithMany(p => p.FavoriteCareRequests)
                .HasForeignKey(d => d.CareRequestId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_FavoriteCareRequests_CareRequests");

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.FavoriteCareRequests)
                .HasForeignKey(d => d.CaregiverProfileId)
                .HasConstraintName("FK_FavoriteCareRequests_CaregiverProfiles");
        });

        modelBuilder.Entity<FavoriteCaregiver>(entity =>
        {
            entity.HasIndex(e => e.CaregiverProfileId, "IX_FavoriteCaregivers_CaregiverProfileId");

            entity.HasIndex(e => new { e.FamilyProfileId, e.CaregiverProfileId }, "UQ_FavoriteCaregivers_FamilyProfileId_CaregiverProfileId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Note).HasMaxLength(500);

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.FavoriteCaregivers)
                .HasForeignKey(d => d.CaregiverProfileId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_FavoriteCaregivers_CaregiverProfiles");

            entity.HasOne(d => d.FamilyProfile).WithMany(p => p.FavoriteCaregivers)
                .HasForeignKey(d => d.FamilyProfileId)
                .HasConstraintName("FK_FavoriteCaregivers_FamilyProfiles");
        });

        modelBuilder.Entity<Message>(entity =>
        {
            entity.HasIndex(e => new { e.ConversationId, e.CreatedAt }, "IX_Messages_ConversationId_CreatedAt")
                .IsDescending(false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.SenderUserId, "IX_Messages_SenderUserId");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.AttachmentUrl).HasMaxLength(500);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");

            entity.HasOne(d => d.Conversation).WithMany(p => p.Messages)
                .HasForeignKey(d => d.ConversationId)
                .HasConstraintName("FK_Messages_Conversations");

            entity.HasOne(d => d.SenderUser).WithMany(p => p.Messages)
                .HasForeignKey(d => d.SenderUserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Messages_Users");
        });

        modelBuilder.Entity<Notification>(entity =>
        {
            entity.HasIndex(e => new { e.UserId, e.IsRead, e.CreatedAt }, "IX_Notifications_UserId_IsRead")
                .IsDescending(false, false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Content).HasMaxLength(1000);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.RelatedEntityType).HasMaxLength(50);
            entity.Property(e => e.Title).HasMaxLength(200);

            entity.HasOne(d => d.User).WithMany(p => p.Notifications)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK_Notifications_Users");
        });

        modelBuilder.Entity<UserPushDevice>(entity =>
        {
            entity.HasIndex(e => e.TokenHash, "UQ_UserPushDevices_TokenHash")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");
            entity.HasIndex(e => new { e.UserId, e.IsActive }, "IX_UserPushDevices_UserId_IsActive")
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Token).HasColumnType("nvarchar(max)");
            entity.Property(e => e.TokenHash).HasMaxLength(64).IsUnicode(false).IsFixedLength();
            entity.Property(e => e.Platform).HasMaxLength(30);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.LastSeenAt).HasDefaultValueSql("(getutcdate())");

            entity.HasOne(e => e.User).WithMany(user => user.UserPushDevices)
                .HasForeignKey(e => e.UserId)
                .OnDelete(DeleteBehavior.Cascade)
                .HasConstraintName("FK_UserPushDevices_Users");
        });

        modelBuilder.Entity<OtpCode>(entity =>
        {
            entity.HasIndex(e => e.UserId, "IX_OtpCodes_UserId");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Code).HasMaxLength(10);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Email).HasMaxLength(256);
            entity.Property(e => e.PhoneNumber).HasMaxLength(20);

            entity.HasOne(d => d.User).WithMany(p => p.OtpCodes)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK_OtpCodes_Users");
        });

        modelBuilder.Entity<RefreshToken>(entity =>
        {
            entity.HasIndex(e => e.UserId, "IX_RefreshTokens_UserId");

            entity.HasIndex(e => e.Token, "UQ_RefreshTokens_Token")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.CreatedByIp).HasMaxLength(45);
            entity.Property(e => e.JwtId).HasMaxLength(256);
            entity.Property(e => e.ReplacedByToken).HasMaxLength(500);
            entity.Property(e => e.RevokedByIp).HasMaxLength(45);
            entity.Property(e => e.Token).HasMaxLength(500);

            entity.HasOne(d => d.User).WithMany(p => p.RefreshTokens)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK_RefreshTokens_Users");
        });

        modelBuilder.Entity<Report>(entity =>
        {
            entity.HasIndex(e => new { e.ReportedEntityType, e.ReportedEntityId }, "IX_Reports_Entity").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.HandledBy, "IX_Reports_HandledBy");

            entity.HasIndex(e => e.ReporterUserId, "IX_Reports_ReporterUserId");

            entity.HasIndex(e => new { e.Status, e.CreatedAt }, "IX_Reports_Status_CreatedAt")
                .IsDescending(false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.Status, e.Severity, e.CreatedAt }, "IX_Reports_Status_Severity_CreatedAt")
                .IsDescending(false, false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.EscalatedBy, "IX_Reports_EscalatedBy");

            entity.HasIndex(e => e.ManagerDecidedBy, "IX_Reports_ManagerDecidedBy");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.ActionTaken).HasMaxLength(200);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Reason).HasMaxLength(500);
            entity.Property(e => e.ReportedEntityType).HasMaxLength(50);
            entity.Property(e => e.Resolution).HasMaxLength(1000);
            entity.Property(e => e.EscalationReason).HasMaxLength(1000);
            entity.Property(e => e.ModeratorRecommendation).HasMaxLength(1000);
            entity.Property(e => e.ManagerDecision).HasMaxLength(50);
            entity.Property(e => e.ManagerDecisionNote).HasMaxLength(1000);

            entity.HasOne(d => d.HandledByNavigation).WithMany(p => p.ReportHandledByNavigations)
                .HasForeignKey(d => d.HandledBy)
                .HasConstraintName("FK_Reports_HandledBy");

            entity.HasOne(d => d.EscalatedByNavigation).WithMany()
                .HasForeignKey(d => d.EscalatedBy)
                .OnDelete(DeleteBehavior.NoAction)
                .HasConstraintName("FK_Reports_EscalatedBy");

            entity.HasOne(d => d.ManagerDecidedByNavigation).WithMany()
                .HasForeignKey(d => d.ManagerDecidedBy)
                .OnDelete(DeleteBehavior.NoAction)
                .HasConstraintName("FK_Reports_ManagerDecidedBy");

            entity.HasOne(d => d.ReporterUser).WithMany(p => p.ReportReporterUsers)
                .HasForeignKey(d => d.ReporterUserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Reports_Reporter");
        });

        modelBuilder.Entity<Review>(entity =>
        {
            entity.HasIndex(e => e.BookingRecordId, "IX_Reviews_BookingRecordId");

            entity.HasIndex(e => new { e.RevieweeUserId, e.Rating }, "IX_Reviews_RevieweeUserId").HasFilter("([IsDeleted]=(0) AND [IsVisible]=(1))");

            entity.HasIndex(e => new { e.ReviewerUserId, e.BookingRecordId }, "UQ_Reviews_ReviewerUserId_BookingRecordId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Comment).HasMaxLength(2000);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.IsVisible).HasDefaultValue(true);

            entity.HasOne(d => d.BookingRecord).WithMany(p => p.Reviews)
                .HasForeignKey(d => d.BookingRecordId)
                .HasConstraintName("FK_Reviews_BookingRecords");

            entity.HasOne(d => d.RevieweeUser).WithMany(p => p.ReviewRevieweeUsers)
                .HasForeignKey(d => d.RevieweeUserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Reviews_Reviewee");

            entity.HasOne(d => d.ReviewerUser).WithMany(p => p.ReviewReviewerUsers)
                .HasForeignKey(d => d.ReviewerUserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Reviews_Reviewer");
        });

        modelBuilder.Entity<Role>(entity =>
        {
            entity.HasIndex(e => e.Name, "UQ_Roles_Name")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Description).HasMaxLength(256);
            entity.Property(e => e.Name).HasMaxLength(50);
        });

        modelBuilder.Entity<Skill>(entity =>
        {
            entity.HasIndex(e => e.Name, "UQ_Skills_Name")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Category).HasMaxLength(50);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Description).HasMaxLength(500);
            entity.Property(e => e.IsActive).HasDefaultValue(true);
            entity.Property(e => e.Name).HasMaxLength(100);
        });

        modelBuilder.Entity<SubscriptionPlan>(entity =>
        {
            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Description).HasMaxLength(500);
            entity.Property(e => e.IsActive).HasDefaultValue(true);
            entity.Property(e => e.Name).HasMaxLength(100);
            entity.Property(e => e.Price).HasColumnType("decimal(18, 2)");
        });

        modelBuilder.Entity<SystemSetting>(entity =>
        {
            entity.HasIndex(e => e.Key, "UQ_SystemSettings_Key")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.DataType).HasMaxLength(50);
            entity.Property(e => e.Description).HasMaxLength(500);
            entity.Property(e => e.Key).HasMaxLength(100);
        });

        modelBuilder.Entity<Transaction>(entity =>
        {
            entity.HasIndex(e => e.PaymentGatewayTransactionId, "UX_Transactions_PaymentGatewayTransactionId")
                .IsUnique()
                .HasFilter("([PaymentGatewayTransactionId] IS NOT NULL AND [IsDeleted]=(0))");

            entity.HasIndex(e => e.Status, "IX_Transactions_Status").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.PaymentProvider, e.Status, e.CompletedAt }, "IX_Transactions_FinanceReport")
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.UserId, e.CreatedAt }, "IX_Transactions_UserId_CreatedAt")
                .IsDescending(false, true)
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Amount).HasColumnType("decimal(18, 2)");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.Description).HasMaxLength(500);
            entity.Property(e => e.PaymentGatewayTransactionId).HasMaxLength(200);
            entity.Property(e => e.PaymentProvider).HasDefaultValue(0);
            entity.Property(e => e.RowVersion).IsRowVersion();

            entity.HasOne(d => d.User).WithMany(p => p.Transactions)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK_Transactions_Users");
        });

        modelBuilder.Entity<User>(entity =>
        {
            entity.HasIndex(e => new { e.Latitude, e.Longitude }, "IX_Users_Coordinates").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.City, e.District }, "IX_Users_Location");

            entity.HasIndex(e => e.Status, "IX_Users_Status").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.Email, "UQ_Users_Email")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.PhoneNumber, "UQ_Users_PhoneNumber")
                .IsUnique()
                .HasFilter("([PhoneNumber] IS NOT NULL AND [IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.Address).HasMaxLength(500);
            entity.Property(e => e.AvatarUrl).HasMaxLength(500);
            entity.Property(e => e.City).HasMaxLength(100);
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.District).HasMaxLength(100);
            entity.Property(e => e.Email).HasMaxLength(256);
            entity.Property(e => e.FirstName).HasMaxLength(100);
            entity.Property(e => e.FailedLoginCount).HasDefaultValue(0);
            entity.Property(e => e.GoogleId).HasMaxLength(100);
            entity.Property(e => e.LastName).HasMaxLength(100);
            entity.Property(e => e.Latitude).HasColumnType("decimal(9, 6)");
            entity.Property(e => e.Longitude).HasColumnType("decimal(9, 6)");
            entity.Property(e => e.PasswordHash).HasMaxLength(500);
            entity.Property(e => e.PhoneNumber).HasMaxLength(20);
            entity.Property(e => e.Status).HasDefaultValue(3);
            entity.Property(e => e.Ward).HasMaxLength(100);
        });

        modelBuilder.Entity<UserRole>(entity =>
        {
            entity.HasIndex(e => e.RoleId, "IX_UserRoles_RoleId");

            entity.HasIndex(e => e.UserId, "UQ_UserRoles_OneActiveRole")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.UserId, e.RoleId }, "UQ_UserRoles_UserId_RoleId")
                .IsUnique()
                .HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");

            entity.HasOne(d => d.Role).WithMany(p => p.UserRoles)
                .HasForeignKey(d => d.RoleId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_UserRoles_Roles");

            entity.HasOne(d => d.User).WithMany(p => p.UserRoles)
                .HasForeignKey(d => d.UserId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_UserRoles_Users");
        });

        modelBuilder.Entity<UserSubscription>(entity =>
        {
            entity.HasIndex(e => e.EndDate, "IX_UserSubscriptions_EndDate").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.PaymentTransactionId, "UX_UserSubscriptions_PaymentTransactionId")
                .IsUnique()
                .HasFilter("([PaymentTransactionId] IS NOT NULL AND [IsDeleted]=(0))");

            entity.HasIndex(e => e.SubscriptionPlanId, "IX_UserSubscriptions_SubscriptionPlanId");

            entity.HasIndex(e => new { e.UserId, e.Status }, "IX_UserSubscriptions_UserId_Status").HasFilter("([IsDeleted]=(0))");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");

            entity.HasOne(d => d.PaymentTransaction).WithMany(p => p.UserSubscriptions)
                .HasForeignKey(d => d.PaymentTransactionId)
                .HasConstraintName("FK_UserSubscriptions_Transactions");

            entity.HasOne(d => d.SubscriptionPlan).WithMany(p => p.UserSubscriptions)
                .HasForeignKey(d => d.SubscriptionPlanId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_UserSubscriptions_SubscriptionPlans");

            entity.HasOne(d => d.User).WithMany(p => p.UserSubscriptions)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK_UserSubscriptions_Users");
        });

        modelBuilder.Entity<VerificationDocument>(entity =>
        {
            entity.HasIndex(e => e.VerificationRequestId, "IX_VerificationDocuments_VerificationRequestId");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.DocumentUrl).HasMaxLength(500);
            entity.Property(e => e.FileName).HasMaxLength(200);

            entity.HasOne(d => d.VerificationRequest).WithMany(p => p.VerificationDocuments)
                .HasForeignKey(d => d.VerificationRequestId)
                .HasConstraintName("FK_VerificationDocuments_VerificationRequests");
        });

        modelBuilder.Entity<VerificationRequest>(entity =>
        {
            entity.HasIndex(e => new { e.CaregiverProfileId, e.Status }, "IX_VerificationRequests_CaregiverProfileId_Status").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => new { e.CaregiverCertificateId, e.Status }, "IX_VerificationRequests_CaregiverCertificateId_Status").HasFilter("([IsDeleted]=(0))");

            entity.HasIndex(e => e.ReviewedBy, "IX_VerificationRequests_ReviewedBy");

            entity.Property(e => e.Id).HasDefaultValueSql("(newid())");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getutcdate())");
            entity.Property(e => e.RejectionReason).HasMaxLength(1000);
            entity.Property(e => e.RequestType).HasDefaultValue(1);

            entity.HasOne(d => d.CaregiverProfile).WithMany(p => p.VerificationRequests)
                .HasForeignKey(d => d.CaregiverProfileId)
                .HasConstraintName("FK_VerificationRequests_CaregiverProfiles");

            entity.HasOne(d => d.ReviewedByNavigation).WithMany(p => p.VerificationRequests)
                .HasForeignKey(d => d.ReviewedBy)
                .HasConstraintName("FK_VerificationRequests_Users");

            entity.HasOne(d => d.CaregiverCertificate).WithMany(p => p.VerificationRequests)
                .HasForeignKey(d => d.CaregiverCertificateId)
                .OnDelete(DeleteBehavior.NoAction)
                .HasConstraintName("FK_VerificationRequests_CaregiverCertificates");
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}
