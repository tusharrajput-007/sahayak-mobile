/// Not trimmed: a space can be part of the password.
String? passwordError(String password) {
  if (password.isEmpty) return 'Password is required.';
  return password.length > 200
      ? 'String must contain at most 200 character(s)'
      : null;
}
