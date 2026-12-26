import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_events.dart';

void main() {
  test('reads an event and skips a heartbeat', () {
    expect(
      parseEvent(['event: task', 'data: {"type":"task","taskIds":["1"]}']),
      {
        'type': 'task',
        'taskIds': ['1'],
      },
    );
    expect(parseEvent([': hb']), null);
    expect(parseEvent(['data: not json']), null);
  });

  test('the wait doubles up to 30 seconds', () {
    expect(backoff(0, 0.5).inSeconds, 1);
    expect(backoff(3, 0.5).inSeconds, 8);
    expect(backoff(50, 0.5).inSeconds, 30);
  });

  test('delivers events and connects again when the stream ends', () async {
    var connections = 0;
    final live = LiveEvents(
      Api()..accessToken = 'token',
      newClient: () => MockClient.streaming((request, _) async {
        connections++;
        expect(request.headers['Authorization'], 'Bearer token');
        // An event cut in two pieces must still arrive whole
        return http.StreamedResponse(
          Stream.fromIterable([
            utf8.encode('event: ready\ndata: {"type":"ready"}\n\nevent: ta'),
            utf8.encode('sk\ndata: {"type":"task","taskIds":["$connections"]}'),
            utf8.encode('\n\n'),
          ]),
          200,
        );
      }),
    );
    final tasks = live.events
        .where((e) => e['type'] == 'task')
        .map((e) => e['taskIds'][0])
        .take(2)
        .toList();
    live.start();
    expect(await tasks, ['1', '2']);
    live.stop();
  });

  testWidgets('a quiet stream stays open between heartbeats', (tester) async {
    var connections = 0;
    final server = StreamController<List<int>>.broadcast();
    final live = LiveEvents(
      Api()..accessToken = 'token',
      newClient: () => _ClosableClient(server.stream, () => connections++),
    );
    live.start();
    server.add(utf8.encode('event: ready\ndata: {"type":"ready"}\n\n'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 25));
      server.add(utf8.encode(': hb\n\n'));
    }
    await tester.pump();
    expect(connections, 1);
    live.stop();
    await tester.pump(kStreamIdleTimeout);
  });
}

/// Ends its stream with an error when closed, like the real client.
class _ClosableClient extends http.BaseClient {
  _ClosableClient(Stream<List<int>> server, this.onConnect) {
    server.listen(_body.add);
  }

  final void Function() onConnect;
  final _body = StreamController<List<int>>();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    onConnect();
    return http.StreamedResponse(_body.stream, 200);
  }

  @override
  void close() {
    if (_body.isClosed) return;
    _body
      ..addError(http.ClientException('closed'))
      ..close();
  }
}
