import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/services/api.dart';

/// The one live stream of the app. Events carry ids only: they tell a page to fetch again.
/// Pages keep polling as well, so everything works without the stream.
final liveEvents = LiveEvents(api);

/// A decoded event, e.g. {type: 'task', taskIds: [...]}.
typedef LiveEvent = Map<String, dynamic>;

class LiveEvents {
  final Api _api;

  /// One client per connection: closing it is how a silent connection is dropped.
  final http.Client Function() _newClient;

  LiveEvents(this._api, {http.Client Function()? newClient})
    : _newClient = newClient ?? http.Client.new;

  final _events = StreamController<LiveEvent>.broadcast();
  Stream<LiveEvent> get events => _events.stream;

  final _random = Random();
  http.Client? _client;
  int _run = 0; // a new number ends the loop of the old one

  void start() {
    stop();
    _loop(_run);
  }

  void stop() {
    _run++;
    _client?.close();
    _client = null;
  }

  Future<void> _loop(int run) async {
    var failures = 0;
    var refused = 0;
    while (run == _run) {
      final token = _api.accessToken;
      final status = await _connect(run, token);
      if (run != _run) return;

      if (status == _StreamEnd.unauthorized) {
        // The usual end: the server closes the stream when the access token expires
        refused++;
        try {
          if (!await _api.refreshToken(token)) return;
        } on ApiException {
          refused = 3; // offline: wait like after any other failure
        }
        if (refused < 3) continue;
      } else {
        refused = 0;
      }

      if (status == _StreamEnd.wasLive) {
        failures = 0;
        await Future.delayed(
          Duration(milliseconds: 250 + _random.nextInt(500)),
        );
      } else {
        await Future.delayed(backoff(failures++, _random.nextDouble()));
      }
    }
  }

  /// Reads one stream until it ends.
  Future<_StreamEnd> _connect(int run, String? token) async {
    final client = _client = _newClient();
    var live = false;
    // Silence for too long means a dead connection, or a proxy that holds the stream back
    var watchdog = Timer(kStreamReadyTimeout, client.close);
    try {
      final request = http.Request('GET', apiUrl('/events'))
        ..headers['Accept'] = 'text/event-stream'
        ..headers['Authorization'] = 'Bearer $token';
      final response = await client.send(request);
      if (response.statusCode == 401) return _StreamEnd.unauthorized;
      if (response.statusCode != 200) return _StreamEnd.failed;

      final block = <String>[];
      final lines = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in lines) {
        if (run != _run) break;
        if (line.isNotEmpty) {
          block.add(line);
          continue;
        }
        final event = parseEvent(block);
        block.clear();
        if (event?['type'] == 'ready') live = true;
        if (live) {
          watchdog.cancel();
          watchdog = Timer(kStreamIdleTimeout, client.close);
        }
        if (event != null) _events.add(event);
      }
    } on Exception {
      // Connection lost or closed by us
    } finally {
      watchdog.cancel();
      client.close();
    }
    return live ? _StreamEnd.wasLive : _StreamEnd.failed;
  }
}

enum _StreamEnd { wasLive, unauthorized, failed }

/// 1 s, doubling to 30 s, spread by a quarter so that phones do not all return at once.
Duration backoff(int failures, double random) {
  final seconds = min(
    kStreamMaxBackoff.inSeconds,
    pow(2, min(failures, 5)).toInt(),
  );
  return Duration(milliseconds: (seconds * 1000 * (0.75 + random / 2)).round());
}

/// The JSON of one event ("event: x", "data: {...}"); null for a heartbeat.
LiveEvent? parseEvent(List<String> lines) {
  final data = [
    for (final line in lines)
      if (line.startsWith('data:')) line.substring(5).trimLeft(),
  ];
  if (data.isEmpty) return null;
  try {
    return jsonDecode(data.join('\n'));
  } on FormatException {
    return null;
  }
}
