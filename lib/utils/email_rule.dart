// The website's own pattern (zod), so that both accept the same addresses
final _email = RegExp(
  r"^(?!\.)(?!.*\.\.)([A-Z0-9_'+\-.]*)[A-Z0-9_+-]@([A-Z0-9][A-Z0-9\-]*\.)+[A-Z]{2,}$",
  caseSensitive: false,
);

String? emailError(String text) {
  final email = text.trim();
  if (email.isEmpty) return 'Email is required.';
  if (email.length > 191) return 'Email must be at most 191 characters.';
  return _email.hasMatch(email) ? null : 'Enter a valid email address.';
}
