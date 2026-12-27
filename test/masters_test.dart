import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart'
    show FlutterSecureStorage;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/list_state.dart';
import 'package:sahayak_mobile/utils/format.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/masters_routes.dart';
import 'package:sahayak_mobile/screens/masters/teams/team_status.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/screens/masters/users/password_rules.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

import 'api_test.dart';

const _assam = {'id': 's1', 'name': 'TEST- Assam', 'code': 4, 'isActive': true};
const _oldState = {
  'id': 's9',
  'name': 'TEST- Old',
  'code': 9,
  'isActive': false,
};

const _records = {
  'states': {
    'id': 's1',
    'code': 4,
    'shortCode': 'TA',
    'lgdCode': null,
    'name': 'TEST- Assam',
    'isActive': true,
    'districtsCount': 2,
  },
  'districts': {
    'id': 'd1',
    'code': 'DMJ',
    'name': 'TEST- Dhemaji',
    'lgdCode': '285',
    'lat': 27.4833,
    'lon': 94,
    'isActive': true,
    'state': _assam,
    'usersCount': 3,
  },
  'blocks': {
    'id': 'b1',
    'name': 'TEST- Block',
    'lgdCode': '2006',
    'isActive': true,
    'state': _assam,
    'district': {'id': 'd1', 'name': 'TEST- Dhemaji'},
    'villagesCount': 81,
    'hasApprover': false,
  },
  'departments': {
    'id': 'p1',
    'code': 7,
    'name': 'TEST- Department',
    'isActive': true,
    'states': [
      _assam,
      _oldState,
      {'id': 's3', 'name': 'Third', 'code': 3, 'isActive': true},
      {'id': 's4', 'name': 'Fourth', 'code': 5, 'isActive': true},
    ],
    'nodalOfficer': {
      'id': 'u1',
      'name': 'Test Officer',
      'mobile': '9000001318',
      'isActive': true,
    },
  },
  'designations': {
    'id': 'g1',
    'name': 'TEST- Designation',
    'isActive': false,
    'usersCount': 0,
  },
  'disaster-types': {
    'id': 't1',
    'code': 'TFL',
    'name': 'TEST- Flood',
    'isActive': true,
    'teamsCount': 1,
    'meetingsCount': 4,
  },
  'team-types': {
    'id': 'y1',
    'name': 'TEST- NDRF',
    'fullName': null,
    'isActive': true,
    'teamsCount': 5,
  },
  'villages': {
    'id': 'v1',
    'name': 'TEST- Village',
    'lgdCode': '300100',
    'isActive': true,
    'state': _assam,
    'district': {'id': 'd1', 'name': 'TEST- Dhemaji'},
    'block': {'id': 'b1', 'name': 'TEST- Block'},
  },
  'users': {
    'id': 'u7',
    'name': 'TEST- Person',
    'email': 'person@example.com',
    'mobile': '9000001234',
    'isActive': true,
    'canEdit': true,
    'department': {'id': 'p1', 'name': 'TEST- Department'},
    'designation': {'id': 'g1', 'name': 'TEST- Designation'},
    'role': {'id': 'r2', 'name': 'Field User'},
    'states': [_assam],
    'district': null,
    'reportsTo': null,
    'preferredLanguage': 'as',
    'authenticatorSince': '2026-11-17T08:35:00.000Z',
  },
  'irs-posts': {
    'id': 'i1',
    'section': 'COMMAND',
    'title': 'TEST- Commander',
    'code': 'IC',
    'sort': 1,
    'isCommander': true,
    'fromLevel': 2,
    'isActive': true,
    'state': _assam,
    'defaultUser': {'id': 'u1', 'name': 'Test Officer'},
    'defaultHolderText': null,
    'defaultStatus': 'ON_DUTY',
    'officers': <Object>[],
  },
  'response-teams': _team,
};

const _member = {
  'id': 'u1',
  'name': 'Test Officer',
  'email': 'user@example.com',
  'mobile': '9000001318',
  'isActive': true,
  'designation': {'id': 'g1', 'name': 'TEST- Designation'},
  'department': {'id': 'p1', 'name': 'TEST- Department'},
};

const _team = {
  'id': 'm1',
  'name': 'TEST- Team',
  'isActive': true,
  'state': _assam,
  'teamType': {'id': 'y1', 'name': 'TEST- NDRF', 'fullName': 'Rescue force'},
  'agency': 'NDRF',
  'opStatus': 'STANDBY',
  'opStatusAt': '2026-11-17T08:35:00.000Z',
  'opStatusBy': {'id': 'u1', 'name': 'Test Officer'},
  'baseName': 'TEST- Post',
  'baseLat': 26.5,
  'baseLon': 92.25,
  'activeMembers': 1,
  'totalMembers': 2,
  'lead': {
    'id': 'u1',
    'name': 'Test Officer',
    'mobile': '9000001318',
    'reportsTo': 'Test Chief',
  },
  'rules': [
    {
      'disasterType': {'id': 't8', 'name': 'Old flood'},
      'minLevel': 2,
      'districts': [
        {'id': 'd1', 'name': 'TEST- Dhemaji'},
      ],
      'text': 'Old flood, Level 2 and above · TEST- Dhemaji',
    },
  ],
  'members': [_member],
};

/// Answers of paths that are not a list of the records above.
const _details = {
  '/api/users/u7': {
    'blocks': [
      {'id': 'b9', 'name': 'TEST- Old block', 'district': 'TEST- Dhemaji'},
    ],
    'villages': [
      {'id': 'v1', 'label': 'TEST- Village', 'blockId': 'b1'},
    ],
  },
  '/api/response-teams/m1': _team,
  '/api/irs-post-templates/summary/s1': {
    'stateName': 'TEST- Assam',
    'customised': false,
    'activeCount': 0,
    'hasCommander': false,
  },
};

class _TestPicker extends FilePickerPlatform {
  PlatformFile? file;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => file;
}

base class _TestFile extends PlatformFile {
  @override
  final String name;
  final int size;

  _TestFile(this.name, this.size);

  @override
  Uri get uri => Uri.file('/tmp/$name');

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => size;

  @override
  Future<int?> length() async => size;

  @override
  Future<Uint8List> readAsBytes() async => utf8.encode('LGD rows');

  @override
  Stream<Uint8List> readAsByteStream() => throw UnimplementedError();
}

const _lookups = {
  'states': [
    {'id': 's1', 'label': 'TEST- Assam'},
    {'id': 's2', 'label': 'TEST- Bihar'},
  ],
  'districts': [
    {'id': 'd1', 'label': 'TEST- Dhemaji', 'lat': 27.4833, 'lon': 94.5833},
  ],
  'blocks': [
    {'id': 'b1', 'label': 'TEST- Block', 'district': 'TEST- Dhemaji'},
  ],
  'villages': [
    {'id': 'v1', 'label': 'TEST- Village', 'blockId': 'b1'},
    {'id': 'v2', 'label': 'TEST- Second', 'blockId': 'b2'},
  ],
  'departments': [
    {'id': 'p1', 'label': 'TEST- Department'},
  ],
  'designations': [
    {'id': 'g1', 'label': 'TEST- Designation'},
  ],
  'roles': [
    {'id': 'r2', 'label': 'Field User'},
    {'id': 'r3', 'label': 'Guest Observer'},
  ],
  'disaster-types': [
    {'id': 't1', 'label': 'TEST- Flood'},
  ],
  'team-types': [
    {'id': 'y1', 'label': 'TEST- NDRF'},
  ],
  'users': [
    {
      'id': 'u1',
      'label': 'Test Officer',
      'name': 'Test Officer',
      'email': 'user@example.com',
      'designation': null,
      'department': null,
    },
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('rules', () {
    test('a new state clears its district and goes to page 1', () {
      const filters = [kStatusFilter, kStateFilter, kDistrictFilter];
      final list = ListState()
        ..setFilter('status', 'active', filters)
        ..setFilter('stateId', 's1', filters)
        ..setFilter('districtId', 'd1', filters)
        ..page = 3;
      list.setFilter('stateId', 's2', filters);
      expect(list.filters, {'status': 'active', 'stateId': 's2'});
      expect(list.page, 1);
    });

    test('sorting turns with every tap; a reset keeps sort and page size', () {
      final list = ListState()..pageSize = 50;
      list.sortBy('name');
      expect(list.sort, 'name');
      list.sortBy('name');
      expect(list.sort, '-name');
      list.setSearch('x');
      expect(list.isFiltered, isTrue);
      list.reset();
      expect(list.query, {
        'page': 1,
        'pageSize': 50,
        'search': '',
        'sort': '-name',
      });
    });

    test('field checks', () {
      String? code(String text) =>
          shortCode(TextEditingController(text: text), 2, 3)();
      String? lat(String text) =>
          coordinate(TextEditingController(text: text), 'Latitude', 90)();
      expect(code(' as '), isNull);
      expect(code(''), 'Code is required.');
      expect(code('A-1'), 'Code must be 2–3 letters or digits.');
      expect(lat(''), isNull);
      expect(lat('-90'), isNull);
      for (final wrong in ['90.1', 'NaN', 'Infinity', 'north']) {
        expect(lat(wrong), 'Latitude must be a number between -90 and 90.');
      }
      expect(
        lgdCode(TextEditingController(text: '12a'))(),
        'LGD code must be up to 10 digits.',
      );
    });

    test('the base of a team has both coordinates or none', () {
      const both = 'Give both latitude and longitude, or neither.';
      String? lat(String text, String other) =>
          checkBase(text, other, 'Latitude', 90);
      expect(lat('', ' '), isNull);
      expect(lat('26.5', ''), isNull); // the empty one gets the error
      expect(lat('', '92'), both);
      expect(lat('north', '92'), 'Latitude must be a number.');
      expect(lat('NaN', '92'), 'Latitude must be a number.');
      expect(lat('91', '92'), 'Latitude must be between -90 and 90.');
    });

    test('password rules', () {
      String? problem(String password) => passwordProblem(
        password,
        checkPassword(
          password,
          name: 'Asha Test-Officer',
          email: 'asha.t@example.com',
          mobile: '9000001234',
        ),
      );
      expect(problem('Blue#River42'), isNull);
      expect(problem('Blue#1'), 'Password must be at least 10 characters.');
      expect(
        problem('blue#river42'),
        'Password must contain an upper-case letter.',
      );
      expect(
        problem('Blue River42'), // a space is no symbol
        r'Password must contain a symbol, such as ! @ # $ %.',
      );
      const personal =
          'Password must not contain the name, email or mobile number.';
      for (final part in ['OFFICER', 'asha', 'asha.t', '9000001234']) {
        expect(problem('Blue#River42$part'), personal);
      }
      expect(
        problem('Blue#River42${'x' * 61}'),
        'Password must be at most 72 characters.',
      );
    });

    test('the text of an auto-notify rule', () {
      expect(ruleText(null, 3, const []), 'Any, Level 3');
      expect(
        ruleText('Flood', 2, const ['A', 'B', 'C', 'D', 'E']),
        'Flood, Level 2 and above · A, B, C +2 more',
      );
    });

    test('masks a mobile number', () {
      expect(maskMobile('9000001318'), '+91 90••• ••318');
      expect(maskMobile('+91 90000 01318'), '+91 90••• ••318');
      expect(maskMobile('123'), '+91 ••••• •••••');
      expect(maskMobile(null), '—');
    });

    test('a disabled value of the record stays a choice', () {
      List<String> labels(List<dynamic>? rows) => [
        for (final option in optionsWithCurrent(rows, [_assam, _oldState]))
          option.label,
      ];
      expect(labels(_lookups['states']), [
        'TEST- Assam',
        'TEST- Bihar',
        'TEST- Old (disabled)',
      ]);
      expect(labels(null), ['TEST- Assam', 'TEST- Old']); // still loading
    });
  });

  group('pages', () {
    late List<http.Request> requests;

    /// Answers a write; null = 200 with the record.
    http.Response? Function(http.Request request) onWrite = (_) => null;

    /// Holds back the answer of a read; null = the usual one at once.
    Future<http.Response>? Function(http.Request request) onRead = (_) => null;

    Iterable<String> writes() => requests
        .where((r) => r.method != 'GET')
        .map((r) => '${r.method} ${r.url.path} ${r.body}');

    Map<String, String> lastList() => requests
        .lastWhere((r) => r.method == 'GET' && !r.url.path.contains('lookups'))
        .url
        .queryParameters;

    Future<http.Response> answer(http.Request request) async {
      requests.add(request);
      if (onRead(request) case final held?) return held;
      final [_, resource, ...rest] = request.url.pathSegments;
      if (resource == 'lookups' && rest.single != 'villages') {
        return FakeServer.json(_lookups[rest.single]);
      }
      final record =
          _records[resource == 'irs-post-templates' ? 'irs-posts' : resource];
      if (request.method != 'GET') {
        return onWrite(request) ?? FakeServer.json(record);
      }
      if (_details[request.url.path] case final details?) {
        return FakeServer.json(details);
      }
      final rows = resource == 'lookups'
          ? _lookups['villages']!
          : rest.lastOrNull == 'members'
          ? [
              {'id': 'u1', 'isActive': true, 'user': _member},
            ]
          : [record];
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'data': rows,
            'meta': {'page': 1, 'pageSize': 20, 'total': 41},
          }),
        ),
        200,
      );
    }

    Future<void> wait(WidgetTester tester) async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tap(WidgetTester tester, Finder target) async {
      await wait(tester); // a focused field scrolls into view first
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(target); // twice: a list inside a list
        await tester.pump();
      }
      await tester.tap(target);
      await wait(tester);
    }

    /// The smallest phone we support, with larger text: an overflow fails the test.
    Future<void> open(
      WidgetTester tester,
      String resource, {
      String subPath = '',
      List<String> rights = const ['view', 'create', 'edit', 'toggle'],
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(360, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      FlutterSecureStorage.setMockInitialValues({});
      clearLookups();
      requests = [];
      onWrite = (_) => null;
      onRead = (_) => null;
      api.client = MockClient(answer);
      final session = Session();
      addTearDown(session.dispose);
      api.onSession!({
        // A user of its own for every test: lists are kept per user
        'id': tester.testDescription,
        'name': 'Test User',
        'email': 'user@example.com',
        'role': {'id': 'r1', 'name': 'Administrator'},
        'designation': null,
        'permissions': [for (final right in rights) '$resource:$right'],
        'authenticatorSince': null,
      });
      liveEvents.stop();
      final router = GoRouter(
        initialLocation: '$kMastersPath/$resource$subPath',
        routes: mastersRoutes,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: session,
          child: MaterialApp.router(
            theme: buildTheme(Brightness.light),
            routerConfig: router,
            builder: (_, page) => ToastHost(child: Material(child: page)),
          ),
        ),
      );
      await wait(tester);
    }

    /// Toasts leave on their own; the test may not end before.
    Future<void> endToasts(WidgetTester tester) =>
        tester.pump(kToastDuration * 2);

    for (final MapEntry(key: resource, value: record) in _records.entries) {
      if (const {'irs-posts', 'response-teams'}.contains(resource)) continue;
      testWidgets('$resource: list and forms fit a small phone', (
        tester,
      ) async {
        await open(tester, resource);
        final name = record['name']! as String;
        expect(find.text(name), findsWidgets);
        await tap(tester, find.byTooltip('Actions for $name'));
        await tap(tester, find.text('Edit'));
        expect(find.text('Change the details of $name.'), findsOneWidget);
        expect(find.text('Status'), findsWidgets);
        await tap(tester, find.text('Cancel'));

        final add = find.widgetWithIcon(TextButton, LucideIcons.plus);
        await tap(tester, add);
        await tap(tester, find.text('Save'));
        expect(
          find.textContaining(RegExp('is required|at least')),
          findsWidgets,
        );
        expect(writes(), isEmpty);
      });
    }

    testWidgets('search, filter, sort and paging go to the server', (
      tester,
    ) async {
      await open(tester, 'blocks');
      expect(lastList(), {'page': '1', 'pageSize': '20'});

      await tap(tester, find.text('Next'));
      expect(lastList()['page'], '2');
      expect(find.text('Showing 21–40 of 41'), findsOneWidget);

      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), ' demo ');
      await wait(tester);
      expect(lastList(), {'page': '1', 'pageSize': '20', 'search': 'demo'});

      await tap(tester, find.text('All states'));
      await tap(tester, find.text('TEST- Bihar'));
      expect(lastList()['stateId'], 's2');
      expect(find.text('All districts'), findsOneWidget);

      await tap(tester, find.text('Sort'));
      await tap(tester, find.widgetWithText(MenuItemButton, 'Villages'));
      expect(lastList()['sort'], 'villagesCount');

      await tap(tester, find.text('Export'));
      expect(requests.last.url.path, '/api/blocks/export');
      expect(lastList(), {
        'search': 'demo',
        'stateId': 's2',
        'sort': 'villagesCount',
      });

      await tap(tester, find.text('Reset filters'));
      expect(lastList(), {
        'page': '1',
        'pageSize': '20',
        'sort': 'villagesCount',
      });
      expect(find.text('Pick a state first'), findsOneWidget);
      await endToasts(tester);
    });

    testWidgets('a late answer does not change the page of a newer filter', (
      tester,
    ) async {
      await open(tester, 'blocks');
      final late = Completer<http.Response>();
      onRead = (request) =>
          request.url.queryParameters['page'] == '2' ? late.future : null;
      await tap(tester, find.text('Next'));
      await tap(tester, find.text('All states'));
      await tap(tester, find.text('TEST- Bihar'));
      late.complete(
        http.Response(
          '{"data": [], "meta": {"page": 2, "pageSize": 20, "total": 41}}',
          200,
        ),
      );
      await wait(tester);
      expect(lastList()['page'], '1');
      expect(find.text('Showing 1–20 of 41'), findsOneWidget);
    });

    testWidgets('only Android back opens a list as it was left', (
      tester,
    ) async {
      const fresh = {'page': '1', 'pageSize': '20'};
      const kept = {...fresh, 'search': 'demo'};
      Future<void> viewMembers() async {
        await tap(tester, find.byTooltip('Actions for TEST- Team'));
        await tap(tester, find.text('View members'));
        expect(find.text('Rescue force'), findsOneWidget);
      }

      Future<void> goBack() async {
        await tester.binding.handlePopRoute();
        await wait(tester);
      }

      Future<void> search() async {
        await tester.ensureVisible(find.byType(TextField));
        await tester.enterText(find.byType(TextField), 'demo');
        await wait(tester);
        expect(lastList(), kept);
      }

      await open(tester, 'response-teams');
      await search();
      await tap(tester, find.text('TEST- Team'));
      await goBack();
      expect(lastList(), kept);
      await viewMembers();
      await goBack();
      expect(lastList(), kept);
      await tap(tester, find.text('Add Team'));
      await goBack();
      expect(lastList(), kept);

      await viewMembers();
      await tap(tester, find.widgetWithIcon(TextButton, LucideIcons.arrowLeft));
      expect(lastList(), fresh);

      await search();
      await viewMembers();
      final router = GoRouter.of(tester.element(find.text('Rescue force')));
      for (final tab in ['states', 'response-teams']) {
        router.go('$kMastersPath/$tab');
        await wait(tester);
      }
      expect(lastList(), fresh);
    });

    testWidgets('a form with its first values again closes at once', (
      tester,
    ) async {
      await open(tester, 'states');
      Future<void> edit() async {
        await tap(tester, find.byTooltip('Actions for TEST- Assam'));
        await tap(tester, find.text('Edit'));
      }

      await edit();
      final name = find.widgetWithText(TextField, 'TEST- Assam');
      await tester.enterText(name, 'TEST- Assam2');
      await tap(tester, find.text('Cancel'));
      expect(find.text('Discard changes?'), findsOneWidget);
      await tap(tester, find.text('Discard'));

      await edit();
      await tap(tester, find.text('Status').last);
      await tap(tester, find.text('Cancel'));
      expect(find.text('Discard changes?'), findsOneWidget);
      await tap(tester, find.text('Discard'));

      await edit();
      await tester.enterText(name, 'TEST- Assam2');
      await tester.enterText(
        find.widgetWithText(TextField, 'TEST- Assam2'),
        'TEST- Assam',
      );
      await tap(tester, find.text('Status').last);
      await tap(tester, find.text('Status').last);
      await tap(tester, find.text('Cancel'));
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('Edit state'), findsNothing);
      expect(writes(), isEmpty);
    });

    testWidgets('the loaded villages of a user are no change', (tester) async {
      await open(tester, 'users');
      await tap(tester, find.byTooltip('Actions for TEST- Person'));
      await tap(tester, find.text('Edit'));
      final name = find.widgetWithText(TextField, 'TEST- Person');
      await tester.enterText(name, 'TEST- P');
      await tester.enterText(
        find.widgetWithText(TextField, 'TEST- P'),
        'TEST- Person',
      );
      await tap(tester, find.text('Cancel'));
      expect(find.text('Edit user'), findsNothing);
      expect(find.text('Discard changes?'), findsNothing);
    });

    testWidgets('disabling asks first, enabling does not', (tester) async {
      await open(tester, 'states');
      await tap(tester, find.byTooltip('Actions for TEST- Assam'));
      await tap(tester, find.text('Disable'));
      expect(find.text('Disable TEST- Assam?'), findsOneWidget);
      expect(find.text(kDropdownDisableText), findsOneWidget);
      expect(writes(), isEmpty);
      await tap(tester, find.text('Disable'));
      expect(writes(), ['PATCH /api/states/s1/status {"isActive":false}']);
      expect(find.text('TEST- Assam disabled.'), findsOneWidget);
      await endToasts(tester);

      await open(tester, 'designations');
      await tap(tester, find.byTooltip('Actions for TEST- Designation'));
      await tap(tester, find.text('Enable'));
      expect(writes(), ['PATCH /api/designations/g1/status {"isActive":true}']);
      await endToasts(tester);
    });

    testWidgets('an edit saves the details, then the status', (tester) async {
      await open(tester, 'team-types');
      await tap(tester, find.byTooltip('Actions for TEST- NDRF'));
      await tap(tester, find.text('Edit'));
      await tester.enterText(find.byType(TextField).last, 'TEST- Full');
      await tap(tester, find.text('Status').last);
      await tap(tester, find.text('Save'));
      expect(writes(), isEmpty);
      await tap(tester, find.text('Disable'));
      expect(writes(), [
        'PATCH /api/team-types/y1 {"name":"TEST- NDRF","fullName":"TEST- Full"}',
        'PATCH /api/team-types/y1/status {"isActive":false}',
      ]);
      expect(find.text('Team type updated.'), findsOneWidget);
      expect(find.text('Edit team type'), findsNothing);
      await endToasts(tester);
    });

    testWidgets('a refused name is shown under the field', (tester) async {
      await open(tester, 'designations');
      onWrite = (_) => FakeServer.error(
        409,
        'Conflict',
        fields: {'name': 'This designation already exists.'},
      );
      await tap(tester, find.text('Add Designation'));
      await tester.enterText(find.byType(TextField).last, 'TEST- Twice');
      await tap(tester, find.text('Save'));
      expect(find.text('This designation already exists.'), findsOneWidget);
      expect(find.text('Add designation'), findsOneWidget);
    });

    testWidgets('a block needs a district of the chosen state', (tester) async {
      await open(tester, 'blocks');
      await tap(tester, find.text('Add Block'));
      await tap(tester, find.text('Select state'));
      await tap(tester, find.text('TEST- Assam').last);
      await tap(tester, find.text('Select district'));
      await tap(tester, find.text('TEST- Dhemaji').last);
      final fields = find.byType(TextField);
      await tester.enterText(
        fields.at(fields.evaluate().length - 2),
        'TEST- B',
      );
      await tap(tester, find.text('Save'));
      expect(writes(), [
        'POST /api/blocks {"districtId":"d1","name":"TEST- B","lgdCode":""}',
      ]);
      await endToasts(tester);
    });

    testWidgets('a department keeps its disabled state', (tester) async {
      await open(tester, 'departments');
      await tap(tester, find.byTooltip('Actions for TEST- Department'));
      await tap(tester, find.text('Edit'));
      expect(find.text('TEST- Old (disabled)'), findsOneWidget);
      await tap(tester, find.bySemanticsLabel('Remove TEST- Assam'));
      await tap(tester, find.text('Save'));
      expect(writes().single, contains('"stateIds":["s9","s3","s4"]'));
      expect(writes().single, contains('"nodalOfficerUserId":"u1"'));
      await endToasts(tester);
    });

    testWidgets('actions without permission are hidden', (tester) async {
      await open(tester, 'states', rights: const ['view']);
      expect(find.text('Export'), findsOneWidget);
      expect(find.text('Add State'), findsNothing);
      expect(find.byTooltip('Actions for TEST- Assam'), findsNothing);
    });

    testWidgets('villages are imported from a file', (tester) async {
      await open(tester, 'villages');
      final picker = _TestPicker();
      FilePickerPlatform.instance = picker;
      onWrite = (_) => FakeServer.json({
        'rows': 1200,
        'blocksCreated': 1,
        'blocksUpdated': 0,
        'villagesCreated': 1100,
        'villagesUpdated': 0,
        'unchanged': 98,
        'errorsTotal': 2,
        'errors': [
          {'row': 7, 'message': 'The district is not in SAHAYAK.'},
        ],
      });
      await tap(tester, find.text('Import LGD file'));
      picker.file = _TestFile('big.xlsx', 15 * 1024 * 1024 + 1);
      await tap(tester, find.text('No file chosen'));
      expect(find.text('The file can be up to 15 MB.'), findsOneWidget);
      await tap(tester, find.text('Import'));
      expect(writes(), isEmpty);

      picker.file = _TestFile('test.csv', 8);
      await tap(tester, find.text('big.xlsx'));
      await tap(tester, find.textContaining('Select state (for'));
      await tap(tester, find.text('TEST- Bihar').last);
      final lists = requests.length;
      await tap(tester, find.text('Import'));
      expect(requests[lists].url.path, '/api/villages/import');
      expect(requests[lists].url.queryParameters, {'stateId': 's2'});
      expect(requests[lists].body, contains('LGD rows'));
      expect(find.text('1,100'), findsOneWidget);
      expect(find.text('Rows not imported (first 1 of 2)'), findsOneWidget);
      expect(
        find.textContaining('The district is not in SAHAYAK.'),
        findsOneWidget,
      );
      final before = requests.length;
      await tap(tester, find.text('Close'));
      expect([
        for (final request in requests.skip(before)) request.url.path,
      ], contains('/api/villages'));
    });

    testWidgets('a new user', (tester) async {
      await open(tester, 'users');
      expect(find.text('+91 90••• ••234'), findsOneWidget);
      expect(find.text('Assamese'), findsOneWidget);
      await tap(tester, find.text('Add User'));
      final fields = find.byType(TextField);
      // The first one is the search of the list behind
      await tester.enterText(fields.at(1), 'TEST- New');
      await tester.enterText(fields.at(2), 'new@example.com');
      await tester.enterText(fields.at(3), '9000001235');
      for (final (box, option) in [
        ('Select role', 'Guest Observer'),
        ('Select department', 'TEST- Department'),
        ('Select designation', 'TEST- Designation'),
      ]) {
        await tap(tester, find.text(box));
        await tap(tester, find.text(option).last);
      }
      expect(find.text('Villages'), findsNothing); // only for village roles
      await tap(tester, find.text('Select states'));
      await tap(tester, find.text('TEST- Assam').last);
      await tester.tapAt(const Offset(100, 20)); // closes the picker
      await wait(tester);
      final count = fields.evaluate().length;
      await tester.enterText(fields.at(count - 2), 'Blue#River42');
      await tester.enterText(fields.at(count - 1), 'Blue#River43');
      await tap(tester, find.text('Save'));
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(writes(), isEmpty);
      await tester.enterText(fields.at(count - 1), 'Blue#River42');
      await tap(tester, find.text('Save'));
      expect(writes(), [
        'POST /api/users {"name":"TEST- New","email":"new@example.com",'
            '"mobile":"9000001235","roleId":"r3","departmentId":"p1",'
            '"designationId":"g1","stateIds":["s1"],"reportsToUserId":null,'
            '"districtId":null,"preferredLanguage":"en",'
            '"password":"Blue#River42"}',
      ]);
      await endToasts(tester);
    });

    testWidgets('the villages of a user', (tester) async {
      await open(tester, 'users');
      await tap(tester, find.byTooltip('Actions for TEST- Person'));
      await tap(tester, find.text('Edit'));
      expect(
        find.text('TEST- Old block (TEST- Dhemaji, disabled)'),
        findsOneWidget,
      );
      final search = find.widgetWithIcon(TextField, LucideIcons.search).last;
      await tester.ensureVisible(search);
      await tester.enterText(search, 'te');
      await wait(tester);
      expect(requests.last.url.queryParameters, {'q': 'te', 'stateIds': 's1'});
      expect(find.text('Added'), findsOneWidget);
      expect(find.text('More villages match; type more letters.'), findsOne);
      await tap(tester, find.text('TEST- Second'));
      await tap(tester, find.text('Save'));
      expect(writes().single, contains('"blockIds":["b9"]'));
      expect(writes().single, contains('"villageIds":["v1","v2"]'));
      expect(writes().single, isNot(contains('assword')));
      await endToasts(tester);
    });

    testWidgets('a refused new password opens its section', (tester) async {
      await open(tester, 'users');
      onWrite = (_) => FakeServer.error(
        400,
        'Invalid',
        fields: {'newPassword': 'This password was used before.'},
      );
      await tap(tester, find.byTooltip('Actions for TEST- Person'));
      await tap(tester, find.text('Edit'));
      await tap(tester, find.text('Save'));
      expect(find.text('This password was used before.'), findsOneWidget);
    });

    testWidgets('resetting the authenticator asks first', (tester) async {
      await open(tester, 'users');
      await tap(tester, find.byTooltip('Actions for TEST- Person'));
      await tap(tester, find.text('Edit'));
      await tap(tester, find.text('Reset authenticator app'));
      expect(writes(), isEmpty);
      await tap(tester, find.text('Reset'));
      expect(writes().single, startsWith('POST /api/users/u7/authenticator/'));
      expect(find.text('Authenticator app removed.'), findsOneWidget);
      await endToasts(tester);
    });

    testWidgets('a state gets its own IRS list', (tester) async {
      await open(tester, 'irs-posts');
      expect(find.text('Approves the plan'), findsOneWidget);
      await tap(tester, find.text('All states'));
      await tap(tester, find.widgetWithText(MenuItemButton, 'TEST- Assam'));
      expect(
        find.text('TEST- Assam uses the standard IRS list (19 posts).'),
        findsOneWidget,
      );
      onWrite = (_) => FakeServer.json({'created': 19});
      await tap(tester, find.text('Customise'));
      expect(
        writes().single,
        startsWith('POST /api/irs-post-templates/custom'),
      );
      expect(find.textContaining('19 posts copied'), findsOneWidget);
      await endToasts(tester);
    });

    testWidgets('an IRS post has one kind of holder', (tester) async {
      await open(tester, 'irs-posts');
      await tap(tester, find.byTooltip('Actions for TEST- Commander'));
      await tap(tester, find.text('Edit'));
      expect(find.text('Edit IRS post'), findsOneWidget);
      final holder = find.byType(TextField).last;
      await tester.ensureVisible(holder);
      await tester.enterText(holder, 'Chief');
      await tap(tester, find.text('Save'));
      expect(
        find.text('Choose a person or type a name, not both.'),
        findsOneWidget,
      );
      expect(writes(), isEmpty);
      await tester.enterText(holder, '');
      await tap(tester, find.text('Save'));
      expect(writes().single, startsWith('PATCH /api/irs-post-templates/i1 {'));
      expect(writes().single, contains('"fromLevel":2,"defaultUserId":"u1"'));
      expect(find.text('IRS post updated.'), findsOneWidget);
      await endToasts(tester);
    });

    testWidgets('a team changes its status', (tester) async {
      await open(tester, 'response-teams');
      expect(
        tester.getSize(find.byType(TeamStatusControl)).height,
        greaterThanOrEqualTo(kTeamTapHeight),
      );
      expect(
        find.text('Old flood, Level 2 and above · TEST- Dhemaji'),
        findsOneWidget,
      );
      await tap(tester, find.text('Standby'));
      await tap(tester, find.text('On the way to a job.'));
      expect(writes(), [
        'PATCH /api/response-teams/m1/op-status {"opStatus":"EN_ROUTE"}',
      ]);
      await endToasts(tester);
    });

    testWidgets('the page of a team', (tester) async {
      await open(tester, 'response-teams', subPath: '/m1');
      expect(find.text('26.5000, 92.2500'), findsOneWidget);
      expect(find.text('1 active of 2'), findsOneWidget);
      await tap(tester, find.byTooltip('Actions for Test Officer'));
      await tap(tester, find.text('Disable in team'));
      expect(find.text('Disable Test Officer in this team?'), findsOneWidget);
      await tap(tester, find.text('Disable'));
      expect(writes(), [
        'PATCH /api/response-teams/m1/members/u1/status {"isActive":false}',
      ]);
      expect(find.text('Test Officer disabled in TEST- Team.'), findsOneWidget);
      await endToasts(tester);
      // The only user is in the team already
      await tap(tester, find.text('Add members'));
      expect(
        find.text('Everyone eligible is already in the team.'),
        findsOneWidget,
      );
      await tap(tester, find.text('Add to team'));
      expect(find.text('Select at least one user.'), findsOneWidget);
    });

    testWidgets('a new team', (tester) async {
      await open(tester, 'response-teams', subPath: '/new');
      expect(find.text('Add team'), findsOneWidget);
      await tap(tester, find.text('Save'));
      expect(find.text('Add at least one team member.'), findsOneWidget);
      final fields = find.byType(TextField);
      await tester.ensureVisible(fields.first);
      await tester.enterText(fields.first, 'TEST- New team');
      await tap(tester, find.text('Select state'));
      await tap(tester, find.text('TEST- Assam').last);
      await tap(tester, find.text('Test Officer'));
      await tap(tester, find.text('Select the lead'));
      await tap(tester, find.text('Test Officer').last);
      await tap(tester, find.text('Go to district HQ'));
      await tap(tester, find.text('TEST- Dhemaji').last);
      expect(find.text('TEST- Dhemaji district HQ'), findsOneWidget);
      expect(find.text('27.4833'), findsOneWidget);
      await tap(tester, find.text('Add rule'));
      expect(find.text('Any, Level 2 and above'), findsOneWidget);
      await tap(tester, find.text('Save'));
      expect(writes(), [
        'POST /api/response-teams {"name":"TEST- New team","stateId":"s1",'
            '"teamTypeId":null,"agency":null,"leadUserId":"u1",'
            '"memberIds":["u1"],"rules":[{"disasterTypeId":null,"minLevel":2,'
            '"districtIds":[]}],"baseLat":"27.4833","baseLon":"94.5833",'
            '"baseName":"TEST- Dhemaji district HQ"}',
      ]);
      expect(find.text('Rescue force'), findsOneWidget); // the page of the team
      await endToasts(tester);
    });

    testWidgets('a refused save shows the first wrong field below the header', (
      tester,
    ) async {
      const header = 100.0;
      tester.view.padding = const FakeViewPadding(top: header);
      await open(tester, 'response-teams', subPath: '/new');
      await tap(tester, find.text('Save'));
      expect(
        tester.getTopLeft(find.textContaining('Team name').first).dy,
        greaterThan(header),
      );
      final name = find.byType(EditableText).first;
      expect(tester.widget<EditableText>(name).focusNode.hasFocus, isTrue);
    });

    testWidgets('an edited team keeps its disabled disaster', (tester) async {
      await open(tester, 'response-teams', subPath: '/m1/edit');
      expect(find.text('Old flood (disabled)'), findsOneWidget);
      // A lead who leaves the team is no lead
      await tap(tester, find.byTooltip('Remove Test Officer'));
      expect(find.text('Add members first'), findsOneWidget);
      await tap(tester, find.text('Test Officer'));
      await tap(tester, find.text('Select the lead'));
      await tap(tester, find.text('Test Officer').last);

      // Taps on the map put the pin there, a drag moves it
      final pin = find.byKey(const ValueKey('pin'));
      await tester.ensureVisible(find.byType(FlutterMap));
      await tester.pump();
      final before = tester.getCenter(pin);
      await tester.drag(pin, const Offset(40, 30));
      await wait(tester);
      final moved = tester.getCenter(pin) - before;
      expect(moved.dx, closeTo(40, 6));
      expect(moved.dy, closeTo(30, 6));
      expect(find.text('26.5'), findsNothing);
      await tap(tester, find.text('Clear pin'));
      expect(pin, findsNothing);
      await tester.tapAt(tester.getCenter(find.byType(FlutterMap)));
      await wait(tester);
      expect(pin, findsOneWidget);

      await tap(tester, find.text('Save'));
      expect(writes().single, startsWith('PATCH /api/response-teams/m1 {'));
      expect(writes().single, contains('"disasterTypeId":"t8"'));
      expect(writes().single, contains('"districtIds":["d1"]'));
      expect(writes().single, contains('"leadUserId":"u1"'));
      await endToasts(tester);
    });

    testWidgets('leaving a changed team form asks first', (tester) async {
      await open(tester, 'response-teams', subPath: '/m1/edit');
      await tester.enterText(find.byType(TextField).first, 'TEST- Other');
      await tap(tester, find.text('Cancel'));
      expect(find.text('Discard changes?'), findsOneWidget);
      await tap(tester, find.text('Cancel').last);
      await tester.enterText(find.byType(TextField).first, 'TEST- Team');
      await tap(tester, find.text('Cancel'));
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('Rescue force'), findsOneWidget);
      expect(writes(), isEmpty);
    });

    testWidgets('teams without the edit right are read only', (tester) async {
      await open(
        tester,
        'response-teams',
        subPath: '/m1',
        rights: const ['view', 'toggle'],
      );
      expect(find.text('Add members'), findsNothing);
      expect(find.text('Edit'), findsNothing);
      expect(find.byTooltip('Actions for Test Officer'), findsNothing);
      await tap(tester, find.text('Standby'));
      expect(find.text('On the way to a job.'), findsNothing);
    });
  });
}
