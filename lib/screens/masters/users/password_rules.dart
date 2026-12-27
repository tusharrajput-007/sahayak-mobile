import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/screens/masters/users/users_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

typedef PasswordRule = ({String label, String message, bool ok});

/// The server's rules for a password of the person with these details.
List<PasswordRule> checkPassword(
  String password, {
  required String name,
  required String email,
  required String mobile,
}) {
  final lower = password.toLowerCase();
  final ownEmail = email.trim().toLowerCase();
  final personal = [
    ownEmail,
    ownEmail.split('@').first,
    mobile.replaceAll(RegExp(r'\D'), ''),
    ...name.toLowerCase().split(RegExp('[^a-z]+')),
  ].where((part) => part.length >= 4);
  bool has(String pattern) => password.contains(RegExp(pattern));

  return [
    (
      label: 'At least $kPasswordMinLength characters',
      message: 'Password must be at least $kPasswordMinLength characters.',
      ok: password.length >= kPasswordMinLength,
    ),
    (
      label: 'An upper-case letter (A–Z)',
      message: 'Password must contain an upper-case letter.',
      ok: has('[A-Z]'),
    ),
    (
      label: 'A lower-case letter (a–z)',
      message: 'Password must contain a lower-case letter.',
      ok: has('[a-z]'),
    ),
    (
      label: 'A number (0–9)',
      message: 'Password must contain a number.',
      ok: has('[0-9]'),
    ),
    (
      label: r'A symbol, such as ! @ # $ %',
      message: r'Password must contain a symbol, such as ! @ # $ %.',
      ok: has(r'[^A-Za-z0-9\s]'),
    ),
    (
      label: 'Not the name, email or mobile',
      message: 'Password must not contain the name, email or mobile number.',
      ok: !personal.any(lower.contains),
    ),
  ];
}

/// What is wrong with the password; null when it can be saved.
String? passwordProblem(String password, List<PasswordRule> rules) =>
    rules.where((rule) => !rule.ok).firstOrNull?.message ??
    (password.length > kPasswordMaxLength
        ? 'Password must be at most $kPasswordMaxLength characters.'
        : null);

/// The rules with a check mark on those the typed password meets.
class PasswordChecklist extends StatelessWidget {
  final List<PasswordRule> rules;

  /// Nothing is checked before the first letter.
  final bool isEmpty;

  const PasswordChecklist(this.rules, {super.key, required this.isEmpty});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          'Password rules',
          style: kTextXs.medium.colored(c.mutedForeground),
        ),
        for (final rule in rules) _row(c, rule.label, rule.ok && !isEmpty),
      ],
    );
  }

  Widget _row(AppColors c, String label, bool isMet) => Semantics(
    checked: isMet,
    child: Row(
      spacing: 6,
      children: [
        Icon(
          isMet ? LucideIcons.check : LucideIcons.circle,
          size: 14,
          color: isMet ? c.success : c.mutedForeground.withValues(alpha: 0.6),
        ),
        Expanded(
          child: Text(
            label,
            style: kTextXs.colored(isMet ? c.foreground : c.mutedForeground),
          ),
        ),
      ],
    ),
  );
}
