import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/forms/user_picker.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_draft.dart';
import 'package:sahayak_mobile/screens/meetings/video_field.dart';
import 'package:sahayak_mobile/services/session.dart';

import 'helper.dart';

/// The only person a test may invite: the test login itself, whose messages go nowhere.
String _attendee(WidgetTester tester) =>
    tester.element(find.byType(AppPage)).read<Session>().user!.email;

Future<void> scrollTo(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await settle(tester);
}

Future<void> tapAt(WidgetTester tester, Finder target) async {
  await scrollTo(tester, target);
  await tapAndSettle(tester, target);
}

Future<void> setTheme(WidgetTester tester, String name) async {
  await tapAndSettle(tester, find.byTooltip('Theme'));
  await tapAndSettle(tester, find.text(name));
}

Future<void> hideKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await settle(tester);
}

/// What the form would send, checked before every save that reaches real people.
MeetingDraft draftOf(WidgetTester tester) =>
    tester.widget<VideoField>(find.byType(VideoField)).draft;

Future<void> switchOff(WidgetTester tester, String label) =>
    tapAt(tester, find.widgetWithText(SwitchRow, label));

void expectSafe(MeetingDraft draft) {
  expect(draft.title, startsWith('TEST-'));
  expect(draft.incidentId, null);
  expect(draft.teamId, null);
  expect(draft.memberIds, hasLength(1));
  expect(draft.guests, isEmpty);
  expect(draft.startNow, false);
  expect(
    (draft.notifyEmail, draft.notifySms, draft.notifyWhatsapp),
    (false, false, false),
  );
}

/// Fills a new meeting for the test login alone and saves it. Without a [provider] it has no link.
Future<void> schedule(
  WidgetTester tester,
  String title, {
  String? provider,
}) async {
  await tapAt(tester, find.widgetWithText(AppButton, 'Schedule'));
  await waitFor(tester, find.text('Flood').hitTestable());
  if (provider == 'Zoom') await screenshot(tester, 'meetings/form-top');
  await tester.enterText(
    find.widgetWithText(AppTextInput, 'e.g. Cyclone preparedness review'),
    title,
  );
  await hideKeyboard(tester);
  // Without an operation center, so that no existing one is changed
  await tapAt(tester, find.bySemanticsLabel('Clear selection').first);

  await tapAt(tester, find.text('Show users from all states'));
  final picker = find.byType(UserPicker);
  await tester.enterText(
    find.descendant(of: picker, matching: find.byType(TextField)),
    _attendee(tester),
  );
  await tester.pump(const Duration(seconds: 2));
  await hideKeyboard(tester);
  final row = find.descendant(of: picker, matching: find.byType(CheckMark));
  await waitFor(tester, row);
  expect(row, findsOneWidget);
  await tapAt(tester, row);
  if (provider == 'Zoom') await screenshot(tester, 'meetings/form-members');

  await switchOff(tester, 'Email');
  await switchOff(tester, 'SMS');
  if (provider != null) {
    await tapAt(tester, find.text('No video link'));
    if (provider == 'Zoom') await screenshot(tester, 'meetings/form-provider');
    await tapAndSettle(tester, find.text(provider).last);
    await waitFor(tester, find.textContaining('will be created automatically'));
    await scrollTo(tester, find.byType(VideoField));
    await screenshot(tester, 'meetings/form-bottom-$provider');
  }

  expectSafe(draftOf(tester));
  await tapAndSettle(tester, find.text('Schedule for later'));
  await waitFor(tester, find.textContaining('Meeting scheduled.'));
  expect(find.textContaining('1 person notified'), findsOneWidget);
  await waitFor(tester, find.textContaining('0 of 1 joined'));
  await screenshot(tester, 'meetings/scheduled-${provider ?? 'no-link'}');
}
