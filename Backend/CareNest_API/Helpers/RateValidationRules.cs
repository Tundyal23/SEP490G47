namespace CareNest_API.Helpers;
    public static class RateValidationRules
    {
        public const decimal MinimumRateVnd = 8_000_000m;
        public const decimal MaximumRateVnd = 50_000_000m;
        public const string RateRangeText = "8.000.000 - 50.000.000 VND";

        public static bool IsWithinAllowedRange(decimal rate) =>
            rate >= MinimumRateVnd && rate <= MaximumRateVnd;

        public static string? GetFirstError(
            decimal? minRate,
            decimal? maxRate,
            string minLabel = "Lương từ",
            string maxLabel = "Đến")
        {
            if (minRate.HasValue && !IsWithinAllowedRange(minRate.Value))
                return $"{minLabel} phải trong khoảng {RateRangeText}.";

            if (maxRate.HasValue && !IsWithinAllowedRange(maxRate.Value))
                return $"{maxLabel} phải trong khoảng {RateRangeText}.";

            if (minRate.HasValue && maxRate.HasValue && minRate.Value > maxRate.Value)
                return $"{minLabel} không được lớn hơn {maxLabel}.";

            return null;
        }
    }

