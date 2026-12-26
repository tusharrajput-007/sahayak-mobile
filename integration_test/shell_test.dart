import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sahayak_mobile/components/layout/incident_switcher.dart';

import 'helper.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('logs in and shows the shell', (tester) async {
    await startLoggedIn(tester);
    final menu = find.byTooltip('Toggle sidebar');
    await waitFor(tester, find.byTooltip('Account menu'));
    await tester.pump(const Duration(seconds: 3)); // the header's data
    await screenshot(tester, 'shell/war-room');
    await tapAndSettle(tester, find.byType(IncidentSwitcher));
    await screenshot(tester, 'shell/operation-centers');
    await tester.tapAt(const Offset(200, 600)); // close the menu
    await settle(tester);

    await tapAndSettle(tester, menu);
    await screenshot(tester, 'shell/menu');

    await tapAndSettle(tester, find.text('Masters'));
    expect(find.text('Disaster Types'), findsOneWidget);
    await screenshot(tester, 'shell/masters');

    await tapAndSettle(tester, find.byTooltip('Theme'));
    await tapAndSettle(tester, find.text('Dark'));
    await screenshot(tester, 'shell/masters-dark');
    await tapAndSettle(tester, menu);
    await screenshot(tester, 'shell/menu-dark');
    await tapAndSettle(tester, find.text('Tasks'));

    await tapAndSettle(tester, find.byTooltip('Account menu'));
    await screenshot(tester, 'shell/user-menu-dark');
    await tapAndSettle(tester, find.text('Log out'));
    await screenshot(tester, 'shell/logout-dark');
    await tapAndSettle(tester, find.text('Cancel'));

    await tapAndSettle(tester, find.byTooltip('Theme'));
    await tapAndSettle(tester, find.text('System'));
  });
}
