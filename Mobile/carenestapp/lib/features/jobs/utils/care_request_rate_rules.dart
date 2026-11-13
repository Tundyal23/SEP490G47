class CareRequestRateBounds {
  const CareRequestRateBounds({
    required this.minimum,
    required this.maximum,
    required this.unitLabel,
  });

  final int minimum;
  final int maximum;
  final String unitLabel;
}

/// Validation limits for the pay range of a family care request.
abstract final class CareRequestRateRules {
  static CareRequestRateBounds? boundsFor(int rateType) => switch (rateType) {
    0 || 4 => const CareRequestRateBounds(
      minimum: 20000,
      maximum: 200000,
      unitLabel: 'theo giờ hoặc theo ca',
    ),
    1 => const CareRequestRateBounds(
      minimum: 100000,
      maximum: 1000000,
      unitLabel: 'theo ngày',
    ),
    2 => const CareRequestRateBounds(
      minimum: 20000,
      maximum: 5000000,
      unitLabel: 'theo tuần',
    ),
    3 => const CareRequestRateBounds(
      minimum: 2000000,
      maximum: 50000000,
      unitLabel: 'theo tháng',
    ),
    _ => null,
  };

  static String? validate({
    required double? minimum,
    required double? maximum,
    required int rateType,
    required bool negotiable,
  }) {
    if (negotiable) return null;
    if (minimum == null || maximum == null) {
      return 'Vui lòng nhập mức giá từ và mức giá đến.';
    }
    if (minimum > maximum) {
      return 'Mức giá từ không được lớn hơn mức giá đến.';
    }

    final bounds = boundsFor(rateType);
    if (bounds == null) {
      return 'Vui lòng chọn đơn vị mức giá hợp lệ.';
    }
    if (minimum < bounds.minimum || minimum > bounds.maximum) {
      return 'Mức giá từ ${bounds.unitLabel} phải từ ${bounds.minimum} đến ${bounds.maximum} đ.';
    }
    if (maximum < bounds.minimum || maximum > bounds.maximum) {
      return 'Mức giá đến ${bounds.unitLabel} phải từ ${bounds.minimum} đến ${bounds.maximum} đ.';
    }
    return null;
  }
}
