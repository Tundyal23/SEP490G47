import 'package:flutter/foundation.dart';

/// The Play-distributed Android app can use existing subscriptions but cannot
/// start an external checkout for digital subscription benefits.
@visibleForTesting
bool? subscriptionConsumptionOnlyOverride;

bool get isPlayConsumptionOnly =>
    subscriptionConsumptionOnlyOverride ??
    (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);
