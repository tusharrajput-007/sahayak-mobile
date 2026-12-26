import 'package:flutter/foundation.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/models/console_frame.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The header's data and the operation center that every page works with.
class Console extends ChangeNotifier {
  Console(this._session, this._preferences)
    : _selectedId = _preferences.getString(kIncidentKey) {
    _session.addListener(_followSession);
    _followSession();
  }

  final Session _session;
  final SharedPreferences _preferences;
  String? _selectedId;
  String? _userId;
  LiveQuery<ConsoleFrame>? _query;

  ConsoleFrame? get frame => _query?.data;
  bool get isLoading => _query?.isLoading ?? true;
  List<Incident> get incidents => frame?.incidents ?? const [];

  /// The chosen operation center, else the newest, else null ("No active incident").
  Incident? get incident =>
      incidents.where((i) => i.id == _selectedId).firstOrNull ??
      incidents.firstOrNull;

  void select(String incidentId) {
    _selectedId = incidentId;
    _preferences.setString(kIncidentKey, incidentId);
    notifyListeners();
  }

  /// After a change that the header shows, e.g. a renamed or closed operation center.
  Future<void> refresh() async => _query?.refresh();

  /// Each login starts empty; without a login nothing is fetched.
  void _followSession() {
    final userId = _session.user?.id;
    if (userId == _userId) return;
    _userId = userId;
    _query?.dispose();
    _query = userId == null ? null : _newQuery();
    notifyListeners();
  }

  LiveQuery<ConsoleFrame> _newQuery() => LiveQuery(
    () async => ConsoleFrame.fromJson(await api.get('/console/frame')),
    interval: () => kConsoleFramePoll,
    refreshOn: _changesFrame,
    gather: kConsoleFrameEventGap,
  )..addListener(notifyListeners);

  static bool _changesFrame(LiveEvent event) => const {
    'help-request',
    'sitrep',
    'integrations',
    'incident',
  }.contains(event['type']);

  @override
  void dispose() {
    _session.removeListener(_followSession);
    _query?.dispose();
    super.dispose();
  }
}
