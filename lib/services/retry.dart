import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/services/api.dart';

/// Runs [load]. A refusal (4xx) is final; anything else is tried twice more, unless [isStale]
/// says that nobody waits for the answer any more.
Future<T> withRetries<T>(
  Future<T> Function() load, {
  bool Function()? isStale,
}) async {
  for (final delay in kRetryDelays) {
    try {
      return await load();
    } catch (e) {
      final refused = e is ApiException && e.status >= 400 && e.status < 500;
      if (refused || (isStale?.call() ?? false)) rethrow;
      await Future.delayed(delay);
    }
  }
  return load();
}
