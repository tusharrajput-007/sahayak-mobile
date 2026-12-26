import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/services/api.dart';

/// A small server: access tokens t1, t2, …; each refresh cookie works once, like the real one.
class FakeServer {
  int token = 0;
  String? cookie;
  int refreshes = 0;
  bool isOnline = true;

  /// A database fault: refresh answers 500 and clears the cookie, like the real server.
  bool isBroken = false;
  Duration refreshDelay = Duration.zero;
  final requests = <http.Request>[];

  /// Answers every path except login and refresh.
  http.Response Function(http.Request request) page = (_) => json({'ok': true});

  static http.Response json(Object? data, {int status = 200, String? cookie}) =>
      http.Response.bytes(
        utf8.encode(jsonEncode({'data': data})),
        status,
        headers: {
          'content-type': 'application/json',
          if (cookie != null)
            'set-cookie':
                '$kRefreshCookieName=$cookie; Path=/api/auth; HttpOnly',
        },
      );

  static http.Response error(
    int status,
    String message, {
    Map<String, String>? fields,
    String? setCookie,
  }) => http.Response(
    jsonEncode({
      'error': {'code': 'CODE', 'message': message, 'fields': ?fields},
    }),
    status,
    headers: {'set-cookie': ?setCookie},
  );

  http.Response _newSession() {
    token++;
    cookie = 's%3Acookie$token';
    return json({
      'accessToken': 't$token',
      'user': {'name': 'Test User'},
    }, cookie: cookie);
  }

  Future<http.Response> handle(http.Request request) async {
    await Future<void>.delayed(Duration.zero);
    if (!isOnline) throw http.ClientException('offline');
    requests.add(request);
    final path = request.url.path.replaceFirst('/api', '');
    if (path == '/auth/login') return _newSession();
    if (path == '/auth/refresh') {
      refreshes++;
      if (isBroken) {
        return error(
          500,
          'Something went wrong.',
          setCookie: '$kRefreshCookieName=; Path=/api/auth',
        );
      }
      if (request.headers['Cookie'] != '$kRefreshCookieName=$cookie') {
        return error(
          401,
          'Your session has ended. Please log in again.',
          setCookie: '$kRefreshCookieName=; Path=/api/auth',
        );
      }
      final session = _newSession();
      await Future<void>.delayed(refreshDelay);
      return session;
    }
    if (request.headers['Authorization'] != 'Bearer t$token') {
      return error(401, 'Expired');
    }
    return page(request);
  }

  /// Every access token handed out so far stops working.
  void expireToken() => token++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeServer server;
  late Api api;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    server = FakeServer();
    api = Api()..client = MockClient(server.handle);
    await api.login('user@example.com', 'secret', rememberMe: true);
  });

  Future<String?> savedCookie() =>
      const FlutterSecureStorage().read(key: kRefreshCookieKey);

  Future<ApiException> failureOf(Future<dynamic> call) async {
    try {
      await call;
    } on ApiException catch (e) {
      return e;
    }
    fail('the call should fail');
  }

  test('login sends rememberMe and saves the cookie unchanged', () async {
    expect(jsonDecode(server.requests.single.body)['rememberMe'], true);
    expect(await savedCookie(), 's%3Acookie1');
  });

  test('an expired token is refreshed once and the call repeated', () async {
    server.expireToken();
    expect(await api.get('/tasks'), {'ok': true});
    expect(server.refreshes, 1);
    expect(await savedCookie(), server.cookie);
  });

  test('calls that expire together share one refresh', () async {
    server.expireToken();
    await Future.wait([for (var i = 0; i < 5; i++) api.get('/tasks')]);
    expect(server.refreshes, 1);
  });

  test('a refused refresh ends the session', () async {
    var ended = false;
    api.onSession = (user) => ended = user == null;
    server
      ..expireToken()
      ..cookie = 'another';
    expect((await failureOf(api.get('/tasks'))).status, 401);
    expect(ended, true);
    expect(await savedCookie(), null);
  });

  test('a lost connection does not end the session', () async {
    server.isOnline = false;
    final error = await failureOf(api.get('/tasks'));
    expect(error.message, kCannotReachServer);
    expect(await savedCookie(), 's%3Acookie1');
  });

  test('a server fault during a refresh keeps the saved login', () async {
    server
      ..expireToken()
      ..isBroken = true;
    expect((await failureOf(api.get('/tasks'))).status, 500);
    expect(await savedCookie(), 's%3Acookie1');

    server.isBroken = false;
    expect(await api.get('/tasks'), {'ok': true});
  });

  testWidgets('a refresh that answers too late still saves its cookie', (
    tester,
  ) async {
    server
      ..expireToken()
      ..refreshDelay = kRequestTimeout + const Duration(seconds: 5);
    final failure = failureOf(api.get('/tasks'));
    await tester.pump(); // the refused call
    await tester.pump();
    await tester.pump(kRequestTimeout);
    expect((await failure).message, kCannotReachServer);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(await savedCookie(), server.cookie);
  });

  test('a storage that fails still ends the session on screen', () async {
    var ended = false;
    api.onSession = (user) => ended = user == null;
    FlutterSecureStorage.setMockInitialValues(const {}); // cannot be changed
    await expectLater(api.logout(), throwsUnsupportedError);
    expect(ended, true);
  });

  test('restore logs in with the saved cookie of the last start', () async {
    final restarted = Api()..client = MockClient(server.handle);
    expect(await restarted.restore(), true);
    expect(await restarted.get('/tasks'), {'ok': true});
  });

  test('logout refreshes an expired token, then forgets the login', () async {
    server.expireToken();
    await api.logout();
    expect(server.requests.last.url.path, '/api/auth/logout');
    expect(await savedCookie(), null);
  });

  test('logout forgets the login even when offline', () async {
    server.isOnline = false;
    await failureOf(api.logout());
    expect(api.accessToken, null);
    expect(await savedCookie(), null);
  });

  test('a wrong password shows the message and never refreshes', () async {
    api.client = MockClient(
      (_) async => FakeServer.error(401, 'Email or password is incorrect.'),
    );
    final error = await failureOf(
      api.login('user@example.com', 'wrong', rememberMe: false),
    );
    expect(error.message, 'Email or password is incorrect.');
    expect(server.refreshes, 0);
  });

  test('field errors are kept by field', () async {
    server.page = (_) => FakeServer.error(
      400,
      'Please check the highlighted fields.',
      fields: {'title': 'Title is required.'},
    );
    final error = await failureOf(api.post('/tasks', {'title': ''}));
    expect(error.fields, {'title': 'Title is required.'});
    expect(errorText(error), 'Please check the highlighted fields.');
    expect(errorDetail(error), 'Title is required.');
  });

  test('a page that is not JSON gives the general message', () async {
    server.page = (_) => http.Response('<html>Bad gateway</html>', 502);
    final error = await failureOf(api.get('/tasks'));
    expect((error.status, error.message), (502, kSomethingWentWrong));
  });

  test('an empty answer has no data', () async {
    server.page = (_) => http.Response('', 204);
    expect(await api.delete('/things/1'), null);
  });

  test('a call without a body sends no JSON content type', () async {
    await api.post('/tasks/1/remind');
    expect(server.requests.last.headers['Content-Type'], null);
    await api.patch('/tasks/1', {'a': 1});
    expect(
      server.requests.last.headers['Content-Type'],
      startsWith('application/json'),
    );
  });

  test('a list keeps its total, and empty filters are not sent', () async {
    server.page = (request) {
      expect(request.url.queryParameters, {'page': '1', 'search': 'a b'});
      return http.Response(
        jsonEncode({
          'data': [1, 2],
          'meta': {'page': 1, 'pageSize': 20, 'total': 134},
        }),
        200,
      );
    };
    final page = await api.getPage(
      '/states',
      query: {'page': 1, 'search': 'a b', 'status': null, 'stateId': ''},
    );
    expect((page.rows.length, page.total), (2, 134));
  });

  test('an upload is repeated in full after a refresh', () async {
    server.page = (request) {
      expect(request.body, contains('filename="TEST-note.txt"'));
      expect(request.body, contains('hello'));
      return FakeServer.json({'id': 'f1'});
    };
    server.expireToken();
    final file = await api.upload(
      '/files',
      'TEST-note.txt',
      Uint8List.fromList(utf8.encode('hello')),
    );
    expect(file, {'id': 'f1'});
  });

  test('a download prefers the UTF-8 file name', () {
    expect(
      fileNameOf(
        "attachment; filename=\"a.xlsx\"; filename*=UTF-8''caf%C3%A9.xlsx",
      ),
      'café.xlsx',
    );
    expect(fileNameOf('attachment; filename="a.xlsx"'), 'a.xlsx');
    expect(fileNameOf(null), 'download');
  });
}
