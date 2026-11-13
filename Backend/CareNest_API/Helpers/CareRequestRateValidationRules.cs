using System.Globalization;

namespace CareNest_API.Helpers;

public static class CareRequestRateValidationRules
{
    public static string? GetFirstError(
        decimal? minimumRate,
        decimal? maximumRate,
        int rateType,
        bool rateNegotiable)
    {
        if (rateNegotiable)
            return null;

        if (!minimumRate.HasValue || !maximumRate.HasValue)
            return "Vui lòng nhập mức giá từ và mức giá đến khi không chọn thương lượng.";

        if (minimumRate.Value > maximumRate.Value)
            return "Mức giá từ không được lớn hơn mức giá đến.";

        if (!TryGetBounds(rateType, out var minimum, out var maximum, out var unitLabel))
            return "Vui lòng chọn đơn vị mức giá hợp lệ.";

        if (minimumRate.Value < minimum || minimumRate.Value > maximum)
            return $"Mức giá từ {unitLabel} phải từ {FormatVnd(minimum)} đến {FormatVnd(maximum)} đ.";

        if (maximumRate.Value < minimum || maximumRate.Value > maximum)
            return $"Mức giá đến {unitLabel} phải từ {FormatVnd(minimum)} đến {FormatVnd(maximum)} đ.";

        return null;
    }

    private static bool TryGetBounds(
        int rateType,
        out decimal minimum,
        out decimal maximum,
        out string unitLabel)
    {
        switch (rateType)
        {
            case 0:
            case 4:
                minimum = 20_000m;
                maximum = 200_000m;
                unitLabel = "theo giờ hoặc theo ca";
                return true;
            case 1:
                minimum = 100_000m;
                maximum = 1_000_000m;
                unitLabel = "theo ngày";
                return true;
            case 2:
                minimum = 20_000m;
                maximum = 5_000_000m;
                unitLabel = "theo tuần";
                return true;
            case 3:
                minimum = 2_000_000m;
                maximum = 50_000_000m;
                unitLabel = "theo tháng";
                return true;
            default:
                minimum = 0;
                maximum = 0;
                unitLabel = string.Empty;
                return false;
        }
    }

    private static string FormatVnd(decimal amount) =>
        amount.ToString("#,0", CultureInfo.GetCultureInfo("vi-VN"));
}
