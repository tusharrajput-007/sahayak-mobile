import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/layout/app_shell.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/war_room/district_map.dart';
import 'package:sahayak_mobile/screens/war_room/district_panel.dart';
import 'package:sahayak_mobile/screens/war_room/light_map.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/console.dart';

import '../test/api_test.dart' show FakeServer;
import '../test/war_room_server.dart';
import 'helper.dart';

/// Lets only reads and the login through to the real server.
class _ReadOnlyClient extends http.BaseClient {
  final http.Client _inner;
  final blocked = <String>[];

  _ReadOnlyClient(this._inner);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final path = request.url.path;
    if (request.method != 'GET' &&
        !path.endsWith('/auth/login') &&
        !path.endsWith('/auth/refresh')) {
      blocked.add('${request.method} $path');
      throw http.ClientException('Blocked by the test');
    }
    return _inner.send(request);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final page = find.byType(CustomScrollView);
  final problems = <String>[];

  /// Goes on after a layout error and reports them all at the end.
  void check(WidgetTester tester, String where) {
    for (Object? e; (e = tester.takeException()) != null;) {
      problems.add('$where: ${'$e'.split('\n').first}');
      debugPrint('PROBLEM $where: $e');
    }
  }

  void verify(bool isOk, String what) {
    if (isOk) return;
    problems.add(what);
    debugPrint('PROBLEM $what');
  }

  /// A phone of 360 dp with large text and a tablet save their pictures under other names.
  Future<void> shoot(WidgetTester tester, String name) async {
    final size = switch (tester.view.physicalSize.shortestSide /
        tester.view.devicePixelRatio) {
      < 400 => 'small-',
      > 600 => 'wide-',
      _ => '',
    };
    await screenshot(tester, 'war-room/t-$size$name');
    check(tester, name);
  }

  ScrollPosition position(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(of: page, matching: find.byType(Scrollable)).first,
      )
      .position;

  Future<void> top(WidgetTester tester) async {
    position(tester).jumpTo(0);
    await settle(tester);
  }

  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await settle(tester);
  }

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> setTheme(WidgetTester tester, String theme) async {
    await tapAndSettle(tester, find.byTooltip('Theme'));
    await tapAndSettle(tester, find.text(theme));
  }

  Finder button(String label) => find.widgetWithText(AppButton, label);

  /// The whole page, one screen after another.
  Future<void> shootPage(WidgetTester tester, String name) async {
    await top(tester);
    for (var i = 1; i <= 14; i++) {
      await shoot(tester, '$name-$i');
      final p = position(tester);
      if (p.pixels >= p.maxScrollExtent) break;
      p.jumpTo(
        (p.pixels + p.viewportDimension * 0.85).clamp(0, p.maxScrollExtent),
      );
      await settle(tester);
    }
    await top(tester);
  }

  testWidgets('War Room', (tester) async {
    await startLoggedIn(tester);
    final realClient = api.client;
    final readOnly = _ReadOnlyClient(realClient);
    api.client = readOnly;
    addTearDown(() => api.client = realClient);

    // ------------------------------------------------------------ Real data, only reads
    await waitFor(tester, find.byType(DistrictMap));
    await setTheme(tester, 'Light');
    await wait(tester, 5); // map tiles
    await shootPage(tester, 'real-light');

    // The page stays where it is while the 10 second poll brings new data
    position(tester).jumpTo(600);
    await wait(tester, 12);
    verify(
      (position(tester).pixels - 600).abs() < 1,
      'The poll moved the page',
    );
    await top(tester);

    final map = find.byType(DistrictMap);
    final before = tester.getTopLeft(map);
    await tester.drag(map, const Offset(0, -100));
    await wait(tester, 1);
    verify(
      tester.getTopLeft(map) == before,
      'A drag on the map moved the page',
    );
    MapCamera camera() =>
        MapCamera.of(tester.element(find.byType(MarkerLayer).last));
    final zoom = camera().zoom;
    await tapAndSettle(tester, find.byTooltip('Zoom in'));
    verify(camera().zoom == zoom + 1, 'Zoom in: $zoom to ${camera().zoom}');
    await wait(tester, 3);
    await shoot(tester, 'map-moved');
    await tapAndSettle(tester, find.byTooltip('Zoom out'));
    await tapAndSettle(
      tester,
      find.byTooltip('Reset view: show all districts'),
    );
    await wait(tester, 1);
    verify(camera().zoom == zoom, 'Reset view: ${camera().zoom}, not $zoom');

    await scrollTo(tester, find.byType(LightMapSwitch));
    await tapAndSettle(tester, find.byType(AppSwitch));
    await wait(tester, 1);
    verify(find.byType(TileLayer).evaluate().isEmpty, 'Tiles still shown');
    await shoot(tester, 'no-background');
    await tapAndSettle(tester, find.byType(AppSwitch));
    await top(tester);

    await tapAndSettle(tester, button('Full page'));
    await wait(tester, 4);
    await shoot(tester, 'full-light');
    // Zoomed in, a tap shows the district's line and keeps the view
    await tapAndSettle(tester, find.byTooltip('Zoom in'));
    final zoomed = camera();
    double fromCenter(WarRoomDistrict d) => const Distance().as(
      LengthUnit.Meter,
      zoomed.center,
      LatLng(d.lat!, d.lon!),
    );
    final near = tester
        .widget<DistrictMap>(map)
        .districts
        .where((d) => d.hasPosition)
        .reduce((a, b) => fromCenter(a) < fromCenter(b) ? a : b);
    await tester.tapAt(
      tester.getTopLeft(find.byType(FlutterMap)) +
          zoomed.latLngToScreenOffset(LatLng(near.lat!, near.lon!)),
    );
    await wait(tester, 11); // over a poll
    verify(
      find
          .textContaining('${near.name} · ')
          .hitTestable()
          .evaluate()
          .isNotEmpty,
      'Full page: no line for ${near.name}',
    );
    verify(
      camera().zoom == zoomed.zoom && camera().center == zoomed.center,
      'Full page: a tap moved the map',
    );
    await shoot(tester, 'full-selected');
    await tapAndSettle(tester, find.byTooltip('Back'));

    // A district of the list that is not affected, then an affected one
    final select = find.text('All districts');
    await scrollTo(tester, select);
    await tapAndSettle(tester, select);
    await shoot(tester, 'district-list');
    await tapAndSettle(tester, find.textContaining('(not affected)').first);
    await waitFor(tester, find.textContaining('Open tasks '));
    await scrollTo(tester, find.text('Selected district'));
    await shoot(tester, 'district-unaffected');
    await tapAndSettle(tester, find.byTooltip('Close district'));
    verify(select.evaluate().isNotEmpty, 'Closing did not reset the list');

    final chip = find.widgetWithText(TextButton, 'Dhemaji');
    await scrollTo(tester, chip);
    await tapAndSettle(tester, chip);
    await waitFor(tester, find.textContaining('Open tasks '));
    await scrollTo(tester, find.text('Selected district'));
    await shoot(tester, 'district');
    await tapAndSettle(tester, find.byTooltip('Close district'));

    // The forms are only opened and cancelled
    await top(tester);
    await tapAndSettle(tester, find.byTooltip('Change the incident name'));
    await wait(tester, 1);
    await shoot(tester, 'rename');
    await tapAndSettle(tester, find.text('Cancel'));
    await tapAndSettle(tester, button('Close operation center'));
    await waitFor(tester, find.byType(TextField));
    await wait(tester, 1);
    await shoot(tester, 'close');
    await tester.ensureVisible(find.text('Cancel'));
    await settle(tester);
    await tapAndSettle(tester, find.text('Cancel'));
    await tapAndSettle(tester, button('Start emergency call'));
    await shoot(tester, 'call-form');
    await tapAndSettle(tester, find.byTooltip('Close').last);

    final console = tester.element(find.byType(AppShell)).read<Console>();
    final [first, second, ...] = console.incidents;
    console.select(second.id);
    await waitFor(tester, find.textContaining('${second.code} · '));
    await wait(tester, 3);
    await shoot(tester, 'other');
    console.select(first.id);
    await waitFor(tester, find.textContaining('${first.code} · '));

    await setTheme(tester, 'Dark');
    await wait(tester, 2);
    await shootPage(tester, 'real-dark');
    await tapAndSettle(tester, button('Full page'));
    await wait(tester, 3);
    await shoot(tester, 'full-dark');
    await tapAndSettle(tester, find.byTooltip('Back'));
    verify(readOnly.blocked.isEmpty, 'Writes: ${readOnly.blocked}');

    // ------------------------------------------------------------ From here on a mock server
    final server = WarRoomServer();
    var isBroken = false;
    Completer<void>? hold;
    api.client = MockClient((request) async {
      if (request.url.path == '/api/war-room') {
        await hold?.future;
        if (isBroken) return FakeServer.error(500, 'Broken.');
      }
      return server.handle(request);
    });
    await console.refresh();
    await waitFor(tester, find.text('LEVEL 2 · ACTIVE'));
    await wait(tester, 2);
    await shootPage(tester, 'mock-dark');
    Offset dhemaji() =>
        tester.getTopLeft(find.byType(FlutterMap)) +
        camera().latLngToScreenOffset(const LatLng(27.48, 94.58));
    await tapAndSettle(tester, find.byType(AppSwitch));
    await tester.tapAt(dhemaji());
    await wait(tester, 1);
    await shoot(tester, 'mock-no-background-dark');
    await tester.tapAt(dhemaji());
    await tapAndSettle(tester, find.byType(AppSwitch));

    Future<void> openClose() async {
      await top(tester);
      await tapAndSettle(tester, button('Close operation center').first);
      await wait(tester, 1);
    }

    Future<void> press(String label) async {
      await tester.ensureVisible(button(label).last);
      await settle(tester);
      await tapAndSettle(tester, button(label).last);
    }

    await openClose();
    await shoot(tester, 'mock-close-dark');
    await tester.ensureVisible(find.byTooltip('Close').last);
    await settle(tester);
    await tapAndSettle(tester, find.byTooltip('Close').last);
    verify(find.byType(TextField).evaluate().isEmpty, 'The X closed nothing');
    await setTheme(tester, 'Light');
    await shootPage(tester, 'mock-light');

    // Reminders
    await scrollTo(tester, button('Send reminder').at(1));
    await tapAndSettle(tester, button('Send reminder').at(1));
    await shoot(tester, 'mock-reminded');
    verify(
      find.text('Send two boats is 2 h late').evaluate().isEmpty,
      'The reminded item is still shown',
    );
    await scrollTo(tester, button('Remind all'));
    server.failures['/sitreps/cycles/c1/remind'] = FakeServer.error(
      409,
      'Too soon.',
    );
    await tapAndSettle(tester, button('Remind all'));
    await shoot(tester, 'mock-remind-failed');
    await tapAndSettle(tester, button('Remind all'));
    await scrollTo(tester, button('Send reminder').first);
    await tapAndSettle(tester, button('Send reminder').first);

    // Rename: refused, then saved
    await top(tester);
    await tapAndSettle(tester, find.byTooltip('Change the incident name'));
    await tester.enterText(find.byType(TextField), 'TEST- New name');
    await settle(tester);
    server.failures['/incidents/i1'] = FakeServer.error(
      400,
      'Check the form.',
      fields: {'name': 'This name is used.'},
    );
    await press('Save name');
    await shoot(tester, 'mock-rename-error');
    await press('Save name');
    await shoot(tester, 'mock-renamed');
    verify(
      server.bodyOf('/incidents/i1')['name'] == 'TEST- New name',
      'Rename sent ${server.bodyOf('/incidents/i1')}',
    );

    // Close: reason, code, wrong code, closed
    await openClose();
    await tester.enterText(find.byType(TextField), 'Water receded');
    await settle(tester);
    await shoot(tester, 'mock-close-typed');
    await press('Close anyway');
    await shoot(tester, 'mock-code');
    await tapAndSettle(tester, find.text('Code not arriving? Try another way'));
    await shoot(tester, 'mock-code-app');
    await press('Set up now');
    await wait(tester, 1);
    await shoot(tester, 'mock-authenticator');
    // It scrolls with the dialog
    await tester.ensureVisible(find.byTooltip('Close').last);
    await settle(tester);
    await tapAndSettle(tester, find.byTooltip('Close').last);
    await press('Use a code sent to me instead');
    await tester.enterText(find.byType(TextField), '123456');
    await settle(tester);
    server.failures['/incidents/i1/close'] = FakeServer.error(
      400,
      'Check the form.',
      fields: {'otp': 'The code is not right. 4 tries left.'},
    );
    await press('Close with this code');
    await shoot(tester, 'mock-code-wrong');
    server.isClosed = true;
    await press('Close with this code');
    await wait(tester, 1);
    await shoot(tester, 'mock-closed');
    final body = server.bodyOf('/incidents/i1/close');
    verify(
      body['reason'] == 'Water receded' &&
          body['otp'] == '123456' &&
          body['otpMethod'] == 'sent',
      'Close sent $body',
    );
    server.isClosed = false;

    // Nothing open: the note is optional
    server.closeCheck = {
      'liveMeetings': 0,
      'scheduledMeetings': 0,
      'openTasks': 0,
    };
    await console.refresh();
    await wait(tester, 11);
    await openClose();
    await shoot(tester, 'mock-close-nothing-open');
    await press('Cancel');

    // A tap on a circle of the map opens its district, a second tap closes it
    await wait(tester, 5); // toasts
    await tester.tapAt(dhemaji());
    await wait(tester, 1);
    verify(
      find.byType(DistrictPanel).evaluate().isNotEmpty,
      'A tap on the circle opened nothing',
    );
    await shoot(tester, 'mock-selected');
    await scrollTo(tester, find.text('Selected district'));
    await shoot(tester, 'mock-district');
    await tapAndSettle(tester, button('Assign task'));
    await shoot(tester, 'mock-assign');
    await tapAndSettle(tester, find.byTooltip('Close').last);
    await top(tester);
    await tester.tapAt(dhemaji());
    await wait(tester, 1);
    verify(
      find.byType(DistrictPanel).evaluate().isEmpty,
      'A second tap on the circle did not close the district',
    );

    // Error, loading, refused, none
    isBroken = true;
    await wait(tester, 16);
    await shoot(tester, 'mock-error');
    isBroken = false;
    await tapAndSettle(tester, find.text('Try again'));
    verify(find.byType(DistrictMap).evaluate().isNotEmpty, 'Try again failed');
    server.refusal = 403;
    await wait(tester, 11);
    await shoot(tester, 'mock-refused');

    // Another operation center does not show the refusal of the old one
    server
      ..refusal = null
      ..hasSecond = true;
    hold = Completer();
    await console.refresh();
    console.select('i2');
    await wait(tester, 1);
    verify(
      find.text('Not your War Room').evaluate().isEmpty,
      'The old refusal is shown for the new operation center',
    );
    await shoot(tester, 'mock-switching');
    hold.complete();
    await wait(tester, 1);
    verify(find.byType(DistrictMap).evaluate().isNotEmpty, 'i2 did not load');

    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
    ]);
    await wait(tester, 4);
    await shootPage(tester, 'mock-landscape');
    await openClose();
    await shoot(tester, 'mock-landscape-close');
    await press('Cancel');
    await scrollTo(tester, button('Full page')); // clear of the header
    await tapAndSettle(tester, button('Full page'));
    await wait(tester, 2);
    await shoot(tester, 'mock-landscape-full');
    await tapAndSettle(tester, find.byTooltip('Back'));
    await SystemChrome.setPreferredOrientations([]);
    await wait(tester, 4);

    server
      ..hasSecond = false
      ..hasIncident = false;
    await console.refresh();
    await waitFor(tester, find.text('Past incidents'));
    await shootPage(tester, 'mock-none');
    await setTheme(tester, 'Dark');
    await shoot(tester, 'mock-none-dark');

    hold = Completer();
    await tapAndSettle(tester, find.byTooltip('Toggle sidebar'));
    await tapAndSettle(tester, find.text('Tasks').last);
    await tapAndSettle(tester, find.byTooltip('Toggle sidebar'));
    await tapAndSettle(tester, find.text('War Room').last);
    await shoot(tester, 'mock-loading');
    hold.complete();
    await wait(tester, 1);

    expect(server.writes.map((r) => '${r.method} ${r.url.path}'), [
      'POST /api/tasks/t1/remind',
      'POST /api/sitreps/cycles/c1/remind',
      'POST /api/sitreps/cycles/c1/remind',
      'POST /api/incidents/i1/recall',
      'PATCH /api/incidents/i1',
      'PATCH /api/incidents/i1',
      'POST /api/incidents/i1/close-otp',
      'POST /api/incidents/i1/close',
      'POST /api/incidents/i1/close',
    ]);
    await setTheme(tester, 'System');
    expect(problems, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 13)));
}
