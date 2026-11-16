namespace CareNest_API.DTOs.Subcription;
    public class SubscriptionBenefitResponse
    {
        public int MonthlyCareRequestLimit { get; set; }
        public int MonthlyContactRequestLimit { get; set; }
        public int MonthlyApplicationLimit { get; set; }
        public bool FeaturedBadge { get; set; }
        public bool SearchPriority { get; set; }
        public int ListingDurationDays { get; set; }
        public bool CanUseRecommendation { get; set; }

        public static SubscriptionBenefitResponse FreeFamily => new()
        {
            MonthlyCareRequestLimit = 1,
            MonthlyContactRequestLimit = 0,
            MonthlyApplicationLimit = 0,
            FeaturedBadge = false,
            SearchPriority = false,
            ListingDurationDays = 7,
            CanUseRecommendation = false
        };

        public static SubscriptionBenefitResponse FreeCaregiver => new()
        {
            MonthlyCareRequestLimit = 0,
            MonthlyContactRequestLimit = 0,
            MonthlyApplicationLimit = 2,
            FeaturedBadge = false,
            SearchPriority = false,
            ListingDurationDays = 0,
            CanUseRecommendation = false
        };
}

