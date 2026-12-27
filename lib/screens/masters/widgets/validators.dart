import 'package:flutter/widgets.dart';

// Checks of the master forms, with the website's messages. The server trims and upper-cases.

typedef Validator = String? Function();

/// [label] is the server's name of the field, e.g. "State name".
Validator requiredText(TextEditingController controller, String label) =>
    () => controller.text.trim().isEmpty ? '$label is required.' : null;

/// An incident code part, e.g. "AS" or "FLD".
Validator shortCode(TextEditingController controller, int min, int max) => () {
  final code = controller.text.trim().toUpperCase();
  if (code.isEmpty) return 'Code is required.';
  return RegExp('^[A-Z0-9]{$min,$max}\$').hasMatch(code)
      ? null
      : 'Code must be $min–$max letters or digits.';
};

Validator lgdCode(TextEditingController controller) =>
    () => RegExp(r'^\d{0,10}$').hasMatch(controller.text.trim())
    ? null
    : 'LGD code must be up to 10 digits.';

/// Optional: from -[limit] to [limit] degrees.
Validator coordinate(
  TextEditingController controller,
  String label,
  int limit,
) => () {
  final text = controller.text.trim();
  if (text.isEmpty) return null;
  final degrees = double.tryParse(text);
  // "NaN" is a number for tryParse; the comparison refuses it
  return degrees != null && degrees.abs() <= limit
      ? null
      : '$label must be a number between -$limit and $limit.';
};

/// One coordinate of a team's base: [text], with [other] being the other one. Both or neither.
String? checkBase(String text, String other, String label, int limit) {
  if (text.trim().isEmpty) {
    return other.trim().isEmpty
        ? null
        : 'Give both latitude and longitude, or neither.';
  }
  final degrees = double.tryParse(text.trim());
  if (degrees == null || degrees.isNaN) return '$label must be a number.';
  return degrees.abs() <= limit
      ? null
      : '$label must be between -$limit and $limit.';
}
