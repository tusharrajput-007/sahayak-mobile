import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_events.dart';

/// Data of a page that stays fresh: it polls, refetches on live events, stops while the app is
/// in the background, and fetches at once when the app returns.
///
/// Create it in initState, show it with a ListenableBuilder, and dispose it.
class LiveQuery<T> extends ChangeNotifier {
  final Future<T> Function() load;

  /// Time between two polls, asked again after each one; null = no polling.
  final Duration? Function()? interval;

  /// Live events that mean "fetch again".
  final bool Function(LiveEvent event)? refreshOn;

  /// Events are gathered for this long before one fetch.
  final Duration gather;

  LiveQuery(
    this.load, {
    this.interval,
    this.refreshOn,
    this.gather = kLiveEventGather,
  }) {
    _lifecycle = AppLifecycleListener(onPause: _pause, onRestart: _resume);
    if (refreshOn != null) {
      _events = liveEvents.events
          .where(refreshOn!)
          .listen(
            (_) => _gatherTimer ??= Timer(gather, () {
              _gatherTimer = null;
              refresh();
            }),
          );
    }
    refresh();
  }

  T? data;
  Object? error;

  /// The first load, or a load after [reload].
  bool get isLoading => data == null && error == null;

  late final AppLifecycleListener _lifecycle;
  StreamSubscription<LiveEvent>? _events;
  Timer? _pollTimer;
  Timer? _gatherTimer;
  int _latest = 0;
  bool _paused = false;
  bool _disposed = false;

  /// Fetches again and keeps the old data on screen meanwhile.
  Future<void> refresh() async {
    final run = ++_latest;
    _pollTimer?.cancel();
    T? result;
    Object? failure;
    try {
      result = await _loadWithRetries(run);
    } catch (e) {
      failure = e;
    }
    // A newer fetch started meanwhile, e.g. for another district: its answer counts
    if (_disposed || run != _latest) return;
    if (failure == null) data = result;
    error = failure;
    notifyListeners();
    _schedule();
  }

  /// Fetches again and shows the loading state, e.g. for another record.
  Future<void> reload() {
    data = null;
    error = null;
    notifyListeners();
    return refresh();
  }

  /// Shows data that a save returned, without another fetch.
  void setData(T value) {
    if (_disposed) return; // the page was left while the save ran
    _latest++; // an answer still on its way is older than this
    data = value;
    error = null;
    notifyListeners();
    _schedule();
  }

  /// A refusal (4xx) is final; anything else is tried twice more.
  Future<T> _loadWithRetries(int run) async {
    for (final delay in kRetryDelays) {
      try {
        return await load();
      } catch (e) {
        final refused = e is ApiException && e.status >= 400 && e.status < 500;
        if (refused || run != _latest) rethrow;
        await Future.delayed(delay);
      }
    }
    return load();
  }

  void _schedule() {
    _pollTimer?.cancel();
    final wait = interval?.call();
    if (wait != null && !_paused) _pollTimer = Timer(wait, refresh);
  }

  void _pause() {
    _paused = true;
    _pollTimer?.cancel();
  }

  void _resume() {
    _paused = false;
    if (interval != null) refresh();
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle.dispose();
    _events?.cancel();
    _pollTimer?.cancel();
    _gatherTimer?.cancel();
    super.dispose();
  }
}
