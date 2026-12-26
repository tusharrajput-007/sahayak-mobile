import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/models/user.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:sahayak_mobile/services/lookups.dart';

/// Who is logged in and what they may do.
class Session extends ChangeNotifier {
  Session() {
    api.onSession = _setUser;
    // The live stream runs only while someone is logged in and the app is on screen
    _lifecycle = AppLifecycleListener(
      onPause: liveEvents.stop,
      // Not onResume: that also follows a short loss of focus, e.g. the notification shade
      onRestart: _onReturn,
    );
  }

  late final AppLifecycleListener _lifecycle;
  User? user;

  /// True until the saved login was checked at the start of the app.
  bool isRestoring = true;
  bool _isLoggingIn = false;
  bool _isMapIntroDue = true;

  /// Any one of [permissions] is enough.
  bool canAny(Iterable<String> permissions) =>
      permissions.any((p) => user?.permissions.contains(p) ?? false);

  bool can(String permission) => canAny([permission]);

  Future<void> restore() async {
    try {
      await api.restore();
    } on Exception {
      // Offline or an unreadable store: show the login page, a saved cookie stays for next time
    }
    isRestoring = false;
    notifyListeners();
  }

  void _onReturn() {
    if (user != null) {
      liveEvents.start();
    } else if (!isRestoring && !_isLoggingIn) {
      restore(); // the app may have started offline with a login that is still good
    }
  }

  Future<void> login(
    String email,
    String password, {
    required bool rememberMe,
  }) async {
    _isLoggingIn = true;
    try {
      final user = await api.login(email, password, rememberMe: rememberMe);
      _isMapIntroDue = true;
      _setUser(user);
    } finally {
      _isLoggingIn = false;
    }
  }

  /// True once per app start and once after each login: the War Room map then plays its zoom-out.
  bool takeMapIntro() {
    final isDue = _isMapIntroDue;
    _isMapIntroDue = false;
    return isDue;
  }

  /// Throws when the server could not be told; the phone is logged out anyway.
  Future<void> logout() => api.logout();

  void _setUser(Map<String, dynamic>? json) {
    final wasLoggedIn = user != null;
    user = json == null ? null : User.fromJson(json);
    if (user == null) {
      liveEvents.stop();
      clearLookups();
    } else if (!wasLoggedIn) {
      liveEvents.start();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }
}
