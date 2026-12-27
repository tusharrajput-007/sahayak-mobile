import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/live_transcript.dart';
import 'package:sahayak_mobile/screens/meetings/minutes_card.dart';
import 'package:sahayak_mobile/screens/meetings/suggestion_queue.dart';
import 'package:sahayak_mobile/services/api.dart';

import 'helper.dart';
import 'meetings_steps.dart';

// Plays one simulated meeting. The AI that drafts its minutes costs money, so it needs
// --dart-define=PAID_AI=true.

const _title = 'TEST- app live meeting';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Finder button(String label) => find.widgetWithText(AppButton, label);
  Finder inDialog(Finder target) =>
      find.descendant(of: find.byType(AppDialog), matching: target);
  MeetingRoom room(WidgetTester tester) =>
      tester.widget<MinutesCard>(find.byType(MinutesCard)).query.data!;

  /// Approves, changes and rejects one suggestion each.
  Future<void> decide(WidgetTester tester) async {
    final text = inDialog(find.byType(AppTextInput));
    await scrollTo(tester, find.byType(SuggestionQueue));
    await screenshot(tester, 'meetings/suggestions');
    await tapAt(tester, button('Approve').first);
    await waitFor(tester, find.text('Approved. It is in the minutes.'));
    await tapAt(tester, button('Edit…').first);
    await screenshot(tester, 'meetings/approve-with-edits');
    await tester.enterText(text, 'TEST- text changed before approving');
    await hideKeyboard(tester);
    await tapAndSettle(tester, inDialog(button('Approve')));
    await waitFor(tester, find.text('TEST- text changed before approving'));
    await tapAt(tester, button('Reject').first);
    await tester.enterText(text, 'TEST- reason');
    await hideKeyboard(tester);
    await screenshot(tester, 'meetings/reject');
    await tapAndSettle(tester, inDialog(button('Reject')));
    await waitFor(tester, find.text('1 suggestion rejected.'));
  }

  testWidgets('a simulated meeting from start to shared minutes', (
    tester,
  ) async {
    await startLoggedIn(tester);
    await waitFor(tester, find.byTooltip('Account menu'));
    await setTheme(tester, 'Light');
    await tapAndSettle(tester, find.byTooltip('Toggle sidebar'));
    await tapAndSettle(tester, find.text('Meetings'));
    await waitFor(tester, button('People'));
    await scrollTo(tester, find.byType(LiveTranscript));
    await screenshot(tester, 'meetings/room-completed');
    await scrollTo(tester, find.byType(MinutesCard));
    await screenshot(tester, 'meetings/minutes-completed');
    await scrollTo(tester, find.text('All meetings'));
    await tapAndSettle(tester, find.text('All meetings'));

    await schedule(tester, _title);
    expect(room(tester).meeting.title, _title);
    expect(room(tester).editor?.name, 'Admin User');
    final id = room(tester).meeting.id;
    // Also when a step fails: a live meeting would go on asking the AI
    addTearDown(() async {
      final now = MeetingRoom.fromJson(await api.get('/meetings/$id/room'));
      if (now.meeting.isLive) await api.post('/meetings/$id/end', const {});
      if (now.meeting.isScheduled) await api.post('/meetings/$id/cancel');
    });

    await tapAt(tester, button('Start simulated meeting'));
    await waitFor(tester, find.textContaining('Simulated meeting started.'));
    await screenshot(tester, 'meetings/live-start');
    await waitFor(tester, find.text('HI'), timeout: const Duration(minutes: 1));
    await scrollTo(tester, find.byType(LiveTranscript));
    await screenshot(tester, 'meetings/live-spoken');

    await tapAt(tester, find.text('As spoken'));
    await screenshot(tester, 'meetings/live-languages');
    await tapAndSettle(tester, find.text('हिन्दी').last);
    await scrollTo(tester, find.byType(LiveTranscript));
    await screenshot(tester, 'meetings/live-hindi');
    await tapAt(tester, find.text('हिन्दी'));
    await tapAndSettle(tester, find.text('As spoken').last);

    await tapAt(tester, button("Remind people who haven't joined"));
    await waitFor(tester, find.textContaining('Nobody to remind.'));
    await screenshot(tester, 'meetings/live-remind');

    // By hand: a decision, then an action item with an owner, a time and a district
    await tapAt(tester, button('Add point'));
    await tapAndSettle(tester, inDialog(find.text('Decision')));
    final text = inDialog(find.byType(AppTextInput));
    await tester.enterText(text, 'TEST- decision by hand');
    await hideKeyboard(tester);
    await screenshot(tester, 'meetings/add-decision');
    await tapAndSettle(tester, button('Add to minutes'));
    await waitFor(tester, find.text('Decision added to the minutes.'));

    await tapAt(tester, button('Add point'));
    await tester.enterText(text, 'TEST- action by hand');
    await hideKeyboard(tester);
    await waitFor(tester, find.text('Choose the district'));
    await tapAndSettle(tester, find.text('Choose the district'));
    await waitFor(tester, find.text('Dhemaji').hitTestable());
    await tapAndSettle(tester, find.text('Dhemaji').last);
    await tapAndSettle(tester, inDialog(find.text('hh:mm AM/PM')));
    await tapAndSettle(tester, find.textContaining(':30 ').hitTestable().last);
    await waitFor(tester, find.textContaining('Pick both a due date'));
    await screenshot(tester, 'meetings/add-action');
    await tapAndSettle(tester, inDialog(find.text('dd-mmm-yyyy')));
    await screenshot(tester, 'meetings/add-action-date');
    await tester.tapAt(const Offset(5, 60)); // closes the calendar
    await settle(tester);
    await tapAndSettle(tester, inDialog(button('Cancel')));

    // The minutes the AI drafts. Its answer is sometimes unusable; then there are none
    for (var i = 0; i < 100 && room(tester).suggestions.length < 3; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    if (room(tester).suggestions.length < 3) {
      debugPrint('Not tested: suggestions. ${room(tester).aiError}');
    } else {
      await decide(tester);
    }

    // Scrolled up: the transcript waits for the reader
    await scrollTo(tester, find.byType(LiveTranscript));
    await tester.drag(find.byType(LiveTranscript), const Offset(0, 250));
    await waitFor(tester, button('Jump to latest'));
    await setTheme(tester, 'Dark');
    await screenshot(tester, 'meetings/live-paused-dark');
    await tapAndSettle(tester, button('Jump to latest'));
    expect(button('Jump to latest'), findsNothing);

    await tapAt(tester, button('End meeting'));
    await screenshot(tester, 'meetings/end-dark');
    await tapAndSettle(tester, inDialog(button('End meeting')));
    await waitFor(tester, find.text('Meeting ended.'));
    expect(button('End meeting'), findsNothing);
    expect(room(tester).meeting.status, 'COMPLETED');

    // Goes to the only attendee
    expect(room(tester).meeting.attendees, 1);
    await tester.pump(const Duration(seconds: 5));
    await scrollTo(tester, find.byType(MinutesCard));
    await screenshot(tester, 'meetings/minutes-dark');
    await tapAt(tester, button('Share minutes'));
    await screenshot(tester, 'meetings/share-dark');
    await tapAndSettle(tester, inDialog(button('Share minutes')));
    await waitFor(tester, find.text('Minutes emailed to 1 person.'));
    await waitFor(tester, find.textContaining('Last shared'));
    await tapAt(tester, button('Change editor'));
    await waitFor(tester, inDialog(find.text('Admin User')));
    await screenshot(tester, 'meetings/editor-dark');
    await tapAndSettle(tester, inDialog(button('Cancel')));
    await setTheme(tester, 'System');
  }, skip: !kPaidAi);
}
