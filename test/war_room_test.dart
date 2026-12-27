import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/scroll_box.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/layout/app_shell.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/main.dart';
import 'package:sahayak_mobile/screens/war_room/district_map.dart';
import 'package:sahayak_mobile/screens/war_room/district_panel.dart';
import 'package:sahayak_mobile/screens/war_room/key_numbers.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_events.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_map_screen.dart';
import 'package:sahayak_mobile/screens/tasks/task_card_view.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_test.dart';
import 'war_room_server.dart';

void main() {
  late WarRoomServer server;

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openApp(
    WidgetTester tester, {
    double textScale = 1,
    double width = 360,
    double height = 4000,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, height);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    FlutterSecureStorage.setMockInitialValues({kRefreshCookieKey: 'saved'});
    // No tiles: tests have no network
    SharedPreferences.setMockInitialValues({kLightMapKey: true});
    api
      ..accessToken = null
      ..client = MockClient(server.handle);
    await tester.pumpWidget(
      SahayakApp(preferences: await SharedPreferences.getInstance()),
    );
    await wait(tester);
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await wait(tester);
  }

  /// Ends every timer: polls, toasts and the wait of the live stream.
  Future<void> closeApp(WidgetTester tester) async {
    liveEvents.stop();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(kStreamMaxBackoff * 2);
  }

  Finder button(String label) => find.widgetWithText(AppButton, label);

  setUp(() => server = WarRoomServer());

  test('circles grow with the open tasks, up to a limit', () {
    expect(districtRadius(50, affected: false), 5);
    expect(districtRadius(0, affected: true), 9);
    expect(districtRadius(4, affected: true), 17);
    expect(districtRadius(100, affected: true), 30);
    expect(rippleScale(9), closeTo(2.67, 0.01));
  });

  test('numbers are grouped the Indian way', () {
    expect(figureText(162400), '1,62,400');
    expect(figureText(0), '0');
    expect(figureText(null), '—');
  });

  test('the colour of an item follows its kind', () {
    expect(attentionTone('OVERDUE_TASK', 'Overdue task'), Tone.danger);
    expect(attentionTone('HELP_REQUEST', 'Help request'), Tone.warning);
    expect(attentionTone('HELP_REQUEST', 'Critical help request'), Tone.danger);
    expect(attentionTone('SUGGESTIONS', 'Minutes'), Tone.info);
  });

  test('only events about the War Room fetch it again', () {
    expect(changesWarRoom({'type': 'incident'}), true);
    expect(changesWarRoom({'type': 'irs', 'attention': false}), false);
    expect(
      changesWarRoom({
        'type': 'resource',
        'parts': ['requisitions'],
      }),
      true,
    );
    expect(changesWarRoom({'type': 'resource', 'parts': []}), false);
  });

  testWidgets('shows the operation center on a small phone with large text', (
    tester,
  ) async {
    await openApp(tester, textScale: 1.5);
    expect(find.text('LEVEL 2 · ACTIVE'), findsOneWidget);
    expect(
      find.text('Opened by Test Officer · approved by Test Approver'),
      findsOneWidget,
    );
    expect(find.text('1,62,400'), findsOneWidget);
    expect(find.text('No reports yet'), findsOneWidget); // lives lost
    expect(find.text('1 of 4 joined'), findsOneWidget);
    expect(
      find.text('Not on the map (no position in Masters): '),
      findsOneWidget,
    );
    await closeApp(tester);
  });

  testWidgets('the map zooms out once at the start', (tester) async {
    await openApp(tester);
    double scale() => tester
        .widget<ScaleTransition>(
          find.descendant(
            of: find.byType(DistrictMap),
            matching: find.byType(ScaleTransition),
          ),
        )
        .scale
        .value;
    expect(scale(), allOf(greaterThan(1), lessThan(kMapIntroScale)));
    await tester.pump(kMapIntroDuration);
    expect(scale(), 1);
    await closeApp(tester);
  });

  testWidgets('at the end of a list in a card the page scrolls on', (
    tester,
  ) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: SingleChildScrollView(
          controller: page,
          child: Column(
            children: [
              ScrollBox.child(
                maxHeight: 200,
                child: const SizedBox(height: 260, width: 300),
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    );
    await tester.dragFrom(const Offset(400, 180), const Offset(0, -50));
    await tester.pump();
    expect(page.offset, 0); // the list itself moved
    await tester.dragFrom(const Offset(400, 180), const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(page.offset, greaterThan(50));
  });

  testWidgets('a tap on the map opens the district, and closes it again', (
    tester,
  ) async {
    await openApp(tester);
    final map = find.byType(DistrictMap);
    final camera = MapCamera.of(tester.element(find.byType(MarkerLayer)));
    // The whole state is in view
    for (final point in const [
      (27.48, 94.58),
      (24.83, 92.78),
      (26.02, 89.98),
    ]) {
      final at = camera.latLngToScreenOffset(LatLng(point.$1, point.$2));
      expect(tester.getSize(map).contains(at), true);
    }
    final dhemaji =
        tester.getTopLeft(find.byType(FlutterMap)) +
        camera.latLngToScreenOffset(const LatLng(27.48, 94.58));

    await tester.tapAt(dhemaji);
    await wait(tester);
    expect(find.byType(DistrictPanel), findsOneWidget);
    expect(find.text('Open tasks 1 · 1 past deadline'), findsOneWidget);
    expect(find.text('Villages affected'), findsOneWidget);
    expect(server.requests.last.url.queryParameters['incidentId'], 'i1');

    await tester.tapAt(dhemaji);
    await wait(tester);
    expect(find.byType(DistrictPanel), findsNothing);
    await closeApp(tester);
  });

  testWidgets('a district without a position can be picked from the list', (
    tester,
  ) async {
    await openApp(tester);
    await tap(tester, find.text('Majuli').first);
    expect(find.byType(DistrictPanel), findsOneWidget);
    await tap(tester, find.byTooltip('Close district'));
    expect(find.byType(DistrictPanel), findsNothing);
    await closeApp(tester);
  });

  testWidgets('renames the operation center', (tester) async {
    await openApp(tester);
    await tap(tester, find.byTooltip('Change the incident name'));
    AppButton save() => tester.widget(button('Save name'));
    expect(save().onPressed, null); // not changed yet
    await tester.enterText(find.byType(TextField), ' ab ');
    await wait(tester);
    expect(save().onPressed, null);

    server.failures['/incidents/i1'] = FakeServer.error(
      400,
      'Check the form.',
      fields: {'name': 'This name is used.'},
    );
    await tester.enterText(find.byType(TextField), ' TEST- New name ');
    await wait(tester);
    await tap(tester, button('Save name'));
    expect(find.text('This name is used.'), findsOneWidget);

    final fetched = server.callsOf('/war-room');
    await tap(tester, button('Save name'));
    expect(server.bodyOf('/incidents/i1'), {'name': 'TEST- New name'});
    expect(find.text('Incident name changed.'), findsOneWidget);
    expect(button('Save name'), findsNothing);
    expect(server.callsOf('/war-room'), greaterThan(fetched));
    await closeApp(tester);
  });

  testWidgets('closes with a reason and a one-time code', (tester) async {
    await openApp(tester);
    await tap(tester, button('Close operation center'));
    expect(find.textContaining('1 meeting is still going on.'), findsOneWidget);
    expect(find.textContaining('4 tasks are not done yet.'), findsOneWidget);
    AppButton next() => tester.widget(button('Close anyway'));
    expect(next().onPressed, null);

    await tester.enterText(find.byType(TextField), 'Water receded');
    await wait(tester);
    await tap(tester, button('Close anyway'));
    expect(server.callsOf('/incidents/i1/close-otp'), 1);
    expect(find.textContaining('Send a new code in'), findsOneWidget);
    expect(find.textContaining('Sent to u•••@example.com'), findsOneWidget);

    // Going back does not send another code
    await tap(tester, button('Back'));
    await tap(tester, button('Close anyway'));
    expect(server.callsOf('/incidents/i1/close-otp'), 1);

    await tester.enterText(find.byType(TextField), '12a3456789');
    await wait(tester);
    server.failures['/incidents/i1/close'] = FakeServer.error(
      400,
      'Check the form.',
      fields: {'otp': 'The code is not right. 4 tries left.'},
    );
    await tap(tester, button('Close with this code'));
    expect(find.text('The code is not right. 4 tries left.'), findsOneWidget);

    server.failures['/incidents/i1/close'] = FakeServer.error(
      400,
      'Check the form.',
      fields: {'reason': 'Write a reason.'},
    );
    await tap(tester, button('Close with this code'));
    expect(find.text('Write a reason.'), findsOneWidget);
    expect(button('Close anyway'), findsOneWidget); // back on the first step

    await tap(tester, button('Close anyway'));
    await tap(tester, button('Close with this code'));
    expect(server.bodyOf('/incidents/i1/close'), {
      'reason': 'Water receded',
      'otp': '123456',
      'otpMethod': 'sent',
    });
    expect(
      find.text(
        'Operation center AS-FLD-26-01 is closed. 1 live meeting was ended.',
      ),
      findsOneWidget,
    );
    await closeApp(tester);
  });

  testWidgets('without open work the note is optional', (tester) async {
    server.closeCheck = {
      'liveMeetings': 0,
      'scheduledMeetings': 0,
      'openTasks': 0,
    };
    await openApp(tester);
    await tap(tester, button('Close operation center'));
    expect(
      find.text('All meetings and tasks are finished. It is safe to close.'),
      findsOneWidget,
    );
    await tap(tester, button('Close operation center').last);
    await tap(tester, find.text('Code not arriving? Try another way'));
    expect(
      find.textContaining('You have not set up an authenticator app yet.'),
      findsOneWidget,
    );
    await tap(tester, button('Set up now'));
    expect(find.text('Set up an authenticator app'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('cancelled while it saves, the setup leaves the dialog below', (
    tester,
  ) async {
    await openApp(tester);
    final confirming = Completer<void>();
    api.client = MockClient((request) async {
      if (request.url.path.endsWith('/confirm')) await confirming.future;
      return server.handle(request);
    });
    await tap(tester, button('Close operation center'));
    await tester.enterText(find.byType(TextField), 'Water receded');
    await wait(tester);
    await tap(tester, button('Close anyway'));
    await tap(tester, find.text('Code not arriving? Try another way'));
    await tap(tester, button('Set up now'));
    await tester.enterText(find.byType(TextField).last, 'invented');
    await wait(tester);
    await tap(tester, button('Continue'));
    await tester.enterText(find.byType(TextField).last, '123456');
    await wait(tester);
    await tap(tester, button('Turn on'));

    await tester.tap(find.text('Cancel').last);
    await tester.pump(const Duration(milliseconds: 20));
    confirming.complete(); // while the dialog still fades out
    await wait(tester);
    expect(find.text('Set up an authenticator app'), findsNothing);
    expect(button('Close with this code'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a reminder says what went out and hides the item', (
    tester,
  ) async {
    await openApp(tester);
    expect(find.text('Send two boats is 2 h late'), findsOneWidget);
    // The first one belongs to the emergency call line
    await tap(tester, button('Send reminder').at(1));
    expect(
      find.text(
        'Reminder sent to Test Owner by SAHAYAK Notifications + Email '
        '(SMS not sent: test number).',
      ),
      findsOneWidget,
    );
    expect(find.text('Send two boats is 2 h late'), findsNothing);

    await tap(tester, button('Remind all'));
    expect(find.textContaining('2 districts reminded'), findsOneWidget);
    await tap(tester, button('Send reminder').first);
    expect(find.text('Reminder sent to 3 people.'), findsOneWidget);
    expect(server.writes.map((r) => r.url.path), [
      '/api/tasks/t1/remind',
      '/api/sitreps/cycles/c1/remind',
      '/api/incidents/i1/recall',
    ]);
    await closeApp(tester);
  });

  testWidgets('a failed reminder keeps the item', (tester) async {
    await openApp(tester);
    server.failures['/tasks/t1/remind'] = FakeServer.error(409, 'Too soon.');
    await tap(tester, button('Send reminder').at(1));
    expect(find.text('Too soon.'), findsOneWidget);
    expect(find.text('Send two boats is 2 h late'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('without an operation center it shows the past ones', (
    tester,
  ) async {
    server.hasIncident = false;
    await openApp(tester);
    expect(find.text('No active incident'), findsNWidgets(2)); // and header
    expect(find.text('No code · Flood · Level 1 · Assam'), findsOneWidget);
    expect(find.text('CANCELLED'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a closed one is read-only', (tester) async {
    server.isClosed = true;
    await openApp(tester);
    expect(
      find.textContaining(
        'Closed on 22-Jun-2026, 09:30 AM by Test Officer. Read-only.',
      ),
      findsOneWidget,
    );
    expect(button('Close operation center'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('someone else sees that it is not theirs', (tester) async {
    server.refusal = 403;
    await openApp(tester);
    expect(find.text('Not your War Room'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('another operation center starts without the old refusal', (
    tester,
  ) async {
    server
      ..hasSecond = true
      ..refusal = 403;
    await openApp(tester);
    expect(find.text('Not your War Room'), findsOneWidget);

    final hold = server.hold = Completer();
    server.refusal = null;
    tester.element(find.byType(AppShell)).read<Console>().select('i2');
    await wait(tester);
    expect(find.text('Not your War Room'), findsNothing);
    expect(find.byType(DistrictMap), findsNothing); // still loading

    hold.complete();
    await wait(tester);
    expect(find.byType(DistrictMap), findsOneWidget);
    expect(server.requests.last.url.queryParameters['incidentId'], 'i2');
    await closeApp(tester);
  });

  testWidgets('a wide screen has the buttons beside "Opened by"', (
    tester,
  ) async {
    await openApp(tester, width: 700, textScale: 0.5); // the test font is wide
    final people = tester.getRect(find.textContaining('Opened by'));
    final start = tester.getRect(button('Start emergency call'));
    final close = tester.getRect(button('Close operation center'));
    expect(start.center.dy, close.center.dy);
    expect(people.center.dy, closeTo(start.center.dy, 1));
    expect(people.right, lessThan(start.left));
    final title = tester.getRect(find.text('Map'));
    expect(
      title.center.dy,
      closeTo(tester.getCenter(button('Full page')).dy, 1),
    );

    await tap(tester, find.text('Majuli').first);
    // Two columns of tasks
    expect(tester.getSize(find.byType(TaskCardView)).width, lessThan(700 / 2));

    await tap(tester, button('Full page'));
    expect(find.text('AS-FLD-26-01 · Assam'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('the full page map only highlights a district', (tester) async {
    await openApp(tester);
    await tap(tester, button('Full page'));
    expect(find.text('TEST- Flood · Map'), findsOneWidget);
    final map = find.descendant(
      of: find.byType(WarRoomMapScreen),
      matching: find.byType(FlutterMap),
    );
    MapCamera camera() => MapCamera.of(
      tester.element(
        find.descendant(of: map, matching: find.byType(MarkerLayer)),
      ),
    );
    await tap(tester, find.byTooltip('Zoom in').last);
    final zoomed = camera();
    await tester.tapAt(
      tester.getTopLeft(map) +
          zoomed.latLngToScreenOffset(const LatLng(24.83, 92.78)),
    );
    await wait(tester);
    // Showing the line under the legend does not reset the view
    expect(camera().zoom, zoomed.zoom);
    expect(camera().center, zoomed.center);
    expect(find.text('Cachar · 0 open tasks'), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(WarRoomMapScreen), findsNothing);
    await closeApp(tester);
  });

  testWidgets('on its side a small phone scrolls to what is under the map', (
    tester,
  ) async {
    await openApp(tester, width: 800, height: 360);
    await tester.ensureVisible(button('Full page'));
    await tap(tester, button('Full page'));
    final map = find.descendant(
      of: find.byType(WarRoomMapScreen),
      matching: find.byType(FlutterMap),
    );
    expect(tester.getSize(map).height, kMapMinHeight);
    final legend = find.text('Not affected').last;
    await tester.dragFrom(const Offset(400, 30), const Offset(0, -300));
    await wait(tester);
    expect(tester.getRect(legend).bottom, lessThan(360));
    await tap(tester, find.text('Majuli').last);
    final line = find.text('Majuli · Affected · 0 open tasks');
    expect(tester.getRect(line).bottom, lessThan(360));
    expect(tester.getSize(map).height, kMapMinHeight);
    await closeApp(tester);
  });
}
