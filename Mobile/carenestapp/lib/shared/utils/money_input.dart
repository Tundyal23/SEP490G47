import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Keeps currency fields easy to type while storing a plain numeric value.
abstract final class MoneyInput {
  static final digitsOnly = FilteringTextInputFormatter.digitsOnly;

  static String format(Object? value) {
    final source = value is num
        ? value.toInt().toString()
        : value?.toString() ?? '';
    final digits = source
        .replaceAll(RegExp(r'[^0-9]'), '')
        .replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.isEmpty) return '';

    final buffer = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[index]);
    }
    return buffer.toString();
  }

  static double? parse(String? value) {
    final digits = value?.replaceAll(RegExp(r'[^0-9]'), '') ?? '';
    return digits.isEmpty ? null : double.tryParse(digits);
  }

  static void formatController(TextEditingController controller) {
    final formatted = format(controller.text);
    if (formatted == controller.text) return;
    controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
