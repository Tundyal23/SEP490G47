using System.ComponentModel.DataAnnotations;

namespace CareNest_API.DTOs.Subcription;
    public class CreateSubscriptionPaymentRequest
    {
        [Required(ErrorMessage = "Gói dịch vụ không được để trống.")]
        public Guid SubscriptionPlanId { get; set; }

        public string? ClientIp { get; set; }
    }

