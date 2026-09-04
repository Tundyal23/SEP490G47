namespace CareNest_API.DTOs.Profile;
    public class ElderProfileDto
    {
        public Guid Id { get; set; }
        public Guid FamilyProfileId { get; set; }
        public string? SpecialNeeds { get; set; }
        public string? Notes { get; set; }
        public string? Characteristic { get; set; }
        public byte? ElderCareLevel { get; set; }
        public DateTime CreatedAt { get; set; }
    }


