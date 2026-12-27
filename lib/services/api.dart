import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:sahayak_mobile/constants.dart';

/// The one API client of the app. Paths start after "/api", e.g. `api.get('/tasks')`.
final api = Api();

/// An error with a message that can be shown to the user as it is.
class ApiException implements Exception {
  final int status; // 0 = the server was not reached
  final String code;
  final String message;

  /// Messages for single form fields, by field name.
  final Map<String, String> fields;

  ApiException(this.status, this.code, this.message, [this.fields = const {}]);

  @override
  String toString() => message;
}

String errorText(Object error) =>
    error is ApiException ? error.message : kSomethingWentWrong;

/// Like [errorText], but names the first wrong field when the server does.
/// For actions without a form.
String errorDetail(Object error) =>
    error is ApiException && error.fields.isNotEmpty
    ? error.fields.values.first
    : errorText(error);

/// One page of a list.
class ApiPage {
  final List<dynamic> rows;
  final int total;

  ApiPage(this.rows, this.total);
}

class ApiFile {
  final String name;
  final Uint8List bytes;

  ApiFile(this.name, this.bytes);
}

class Api {
  /// Replaced by a mock client in tests.
  http.Client client = IOClient(
    HttpClient()..idleTimeout = kIdleConnectionTimeout,
  );

  /// Called with the user after every refresh, and with null when the session is over.
  void Function(Map<String, dynamic>? user)? onSession;

  static const _storage = FlutterSecureStorage();

  // A 401 of these two is an answer, not an expired token
  static const _noRefresh = {'/auth/login', '/auth/refresh'};

  String? accessToken; // lasts 15 minutes, so it is never saved
  String? _refreshCookie;
  Future<void>? _refreshing;

  // Calls. Each returns the "data" part of the answer.

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async =>
      _json(await _request('GET', path, query: query))['data'];

  Future<ApiPage> getPage(String path, {Map<String, dynamic>? query}) async {
    final json = _json(await _request('GET', path, query: query));
    return ApiPage(json['data'], json['meta']['total']);
  }

  Future<dynamic> post(String path, [Object? body]) =>
      _write('POST', path, body);

  Future<dynamic> patch(String path, [Object? body]) =>
      _write('PATCH', path, body);

  Future<dynamic> put(String path, [Object? body]) => _write('PUT', path, body);

  Future<dynamic> delete(String path, [Object? body]) =>
      _write('DELETE', path, body);

  /// Sends one file as the multipart field "file".
  Future<dynamic> upload(
    String path,
    String fileName,
    Uint8List bytes, {
    Map<String, dynamic>? query,
  }) async => _json(
    await _request('POST', path, query: query, file: ApiFile(fileName, bytes)),
  )['data'];

  Future<ApiFile> download(String path, {Map<String, dynamic>? query}) async {
    final response = await _request('GET', path, query: query, isFile: true);
    return ApiFile(
      fileNameOf(response.headers['content-disposition']),
      response.bodyBytes,
    );
  }

  // Session

  Future<Map<String, dynamic>> login(
    String email,
    String password, {
    required bool rememberMe,
  }) async {
    // A refresh that ends later would replace this login
    await _refreshing?.catchError((_) {});
    return _startSession(
      await post('/auth/login', {
        'email': email,
        'password': password,
        'rememberMe': rememberMe,
      }),
    );
  }

  /// Logs in with the saved refresh cookie. False when there is none or it ended.
  Future<bool> restore() async {
    _refreshCookie = await _storage.read(key: kRefreshCookieKey);
    if (_refreshCookie == null) return false;
    return refreshToken(null);
  }

  /// Ends the session on the phone even when the server cannot be told.
  Future<void> logout() async {
    try {
      // A refresh that ends later would bring the session back
      await _refreshing;
      await post('/auth/logout');
    } finally {
      await _forgetSession();
    }
  }

  /// Gets a new access token unless another call already replaced [usedToken].
  /// False when the session is over. Throws when the server cannot be reached.
  Future<bool> refreshToken(String? usedToken) async {
    if (accessToken == null || accessToken == usedToken) {
      // One refresh for all waiting calls: each cookie works only once
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
      await _refreshing;
    }
    return accessToken != null;
  }

  Future<void> _refresh() async {
    final usedCookie = _refreshCookie;
    if (usedCookie == null) return _forgetSession();
    try {
      final user = _startSession(await _write('POST', '/auth/refresh', null));
      onSession?.call(user);
    } on ApiException catch (e) {
      // Only a refusal of the newest cookie ends the login; a lost connection must not
      if (e.status != 401 || _refreshCookie != usedCookie) rethrow;
      await _forgetSession();
    }
  }

  Map<String, dynamic> _startSession(dynamic session) {
    accessToken = session['accessToken'];
    return session['user'];
  }

  Future<void> _forgetSession() async {
    accessToken = null;
    onSession?.call(null); // first: the phone's storage can fail
    await _saveCookie(null);
  }

  Future<void> _saveCookie(String? value) async {
    _refreshCookie = value;
    if (value == null) {
      await _storage.delete(key: kRefreshCookieKey);
    } else {
      await _storage.write(key: kRefreshCookieKey, value: value);
    }
  }

  // Sending

  Future<dynamic> _write(String method, String path, Object? body) async =>
      _json(await _request(method, path, body: body))['data'];

  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    ApiFile? file,
    bool isFile = false,
  }) async {
    Future<http.Response> send() =>
        _send(method, path, query, body, file, isFile || file != null);

    final usedToken = accessToken;
    var response = await send();
    if (response.statusCode == 401 &&
        !_noRefresh.contains(path) &&
        await refreshToken(usedToken)) {
      response = await send();
    }
    if (response.statusCode < 200 || response.statusCode > 299) {
      throw _exceptionOf(response);
    }
    return response;
  }

  Future<http.Response> _send(
    String method,
    String path,
    Map<String, dynamic>? query,
    Object? body,
    ApiFile? file,
    bool slow,
  ) async {
    final url = apiUrl(path, query);
    final http.BaseRequest request;
    if (file != null) {
      request = http.MultipartRequest(method, url)
        ..files.add(
          http.MultipartFile.fromBytes('file', file.bytes, filename: file.name),
        );
    } else {
      request = http.Request(method, url);
      // The server refuses a JSON content type without a body
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        (request as http.Request).body = jsonEncode(body);
      }
    }
    request.headers['Accept'] = 'application/json';
    if (accessToken != null) {
      request.headers['Authorization'] = 'Bearer $accessToken';
    }
    final isAuth = path.startsWith('/auth/');
    final usedCookie = _refreshCookie;
    if (isAuth && usedCookie != null) {
      request.headers['Cookie'] = '$kRefreshCookieName=$usedCookie';
    }

    final answer = client.send(request).then(http.Response.fromStream);
    final http.Response response;
    try {
      response = await answer.timeout(slow ? kFileTimeout : kRequestTimeout);
    } on Exception catch (e) {
      if (e is TimeoutException && path == '/auth/refresh') {
        // The server may already have replaced the cookie: take the new one even when it is late
        answer.then((late) async {
          if (_refreshCookie == usedCookie) await _readCookie(late);
        }).ignore();
      }
      throw ApiException(0, 'NETWORK', kCannotReachServer);
    }
    if (isAuth) await _readCookie(response);
    return response;
  }

  /// Every login and refresh sends a new cookie; the old one stops working.
  Future<void> _readCookie(http.Response response) async {
    // The server also clears the cookie on a fault of its own (500), when the login is still good
    if (response.statusCode > 299) return;
    final match = RegExp('$kRefreshCookieName=([^;]*)')
        .firstMatch(response.headers['set-cookie'] ?? '');
    if (match != null) await _saveCookie(match[1]!.isEmpty ? null : match[1]);
  }

  // Reading

  /// An empty answer (204) has no data.
  Map<String, dynamic> _json(http.Response response) =>
      response.bodyBytes.isEmpty
      ? const {}
      : jsonDecode(utf8.decode(response.bodyBytes));

  ApiException _exceptionOf(http.Response response) {
    try {
      final error = jsonDecode(utf8.decode(response.bodyBytes))['error'];
      return ApiException(
        response.statusCode,
        error['code'],
        error['message'],
        Map<String, String>.from(error['fields'] ?? const {}),
      );
    } catch (_) {
      // Not our format, e.g. the HTML error page of a proxy
      return ApiException(response.statusCode, 'INTERNAL', kSomethingWentWrong);
    }
  }
}

/// Empty query values are left out, as on the website.
Uri apiUrl(String path, [Map<String, dynamic>? query]) {
  final values = {
    for (final MapEntry(:key, :value) in (query ?? const {}).entries)
      if (value != null && value != '') key: '$value',
  };
  return Uri.parse('$kApiBaseUrl$path')
      .replace(queryParameters: values.isEmpty ? null : values);
}

/// The file name of a Content-Disposition header, the UTF-8 one first.
String fileNameOf(String? header) {
  final text = header ?? '';
  final utf8Name = RegExp(
    r"filename\*=UTF-8''([^;]+)",
    caseSensitive: false,
  ).firstMatch(text)?[1];
  if (utf8Name != null) return Uri.decodeComponent(utf8Name);
  return RegExp(r'filename="?([^";]+)"?').firstMatch(text)?[1] ?? 'download';
}
