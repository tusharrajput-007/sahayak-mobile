import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/layout/masters_tabs.dart';
import 'package:sahayak_mobile/components/paged_card.dart';
import 'package:sahayak_mobile/screens/masters/widgets/record_card.dart';

import 'helper.dart';
import 'masters_helper.dart';

// Changes TEST- records, so it needs --dart-define=CREATE=true.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('masters', (tester) async {
    await startLoggedIn(tester);
    await setTheme(tester, 'Light');
    await tapAndSettle(tester, find.byTooltip('Toggle sidebar'));
    await tapAndSettle(tester, find.text('Masters'));
    await waitFor(tester, find.byType(MastersTabs));
    await waitFor(tester, find.byType(RecordCard));

    for (final tab in [
      'states',
      'districts',
      'blocks',
      'departments',
      'designations',
      'disaster-types',
      'team-types',
    ]) {
      await open(tester, tab);
      await tester.pump(const Duration(seconds: 1));
      await screenshot(tester, 'masters/$tab');
    }

    // Looks of the list
    await open(tester, 'districts');
    await tapAndSettle(tester, find.text('Sort'));
    await screenshot(tester, 'masters/sort-menu');
    await tapAndSettle(tester, find.widgetWithText(MenuItemButton, 'District'));
    await tester.pump(const Duration(seconds: 2));
    await tapAndSettle(tester, find.text('All states'));
    await screenshot(tester, 'masters/filter-menu');
    await tapAndSettle(tester, find.text('All states').last);
    await tapAndSettle(
      tester,
      find.byTooltip(RegExp('^Actions for')).hitTestable().first,
    );
    await screenshot(tester, 'masters/row-menu');
    await tapAndSettle(tester, find.widgetWithText(MenuItemButton, 'Edit'));
    await tester.pump(const Duration(seconds: 2));
    await screenshot(tester, 'masters/district-edit');
    await tapAndSettle(tester, find.text('Cancel'));
    await tester.scrollUntilVisible(
      find.text('Next'),
      800,
      scrollable: find
          .descendant(
            of: find.byType(AppPage),
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axis == Axis.vertical,
            ),
          )
          .first,
    );
    await settle(tester);
    await screenshot(tester, 'masters/paging');
    await tap(tester, find.text('Next'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Showing 21–'), findsOneWidget);
    expect(find.byType(PagedCard), findsOneWidget);

    await open(tester, 'team-types');
    await search(tester, 'zzzz');
    await screenshot(tester, 'masters/no-matches');
    await tapAndSettle(tester, find.text('Reset filters').first);
    await waitFor(tester, find.byType(RecordCard));

    // Writes, on TEST- records only
    await ensure(tester, 'states', kState, () async {
      await tapAndSettle(tester, find.text('Save'));
      await screenshot(tester, 'masters/state-errors');
      await type(tester, 'e.g. Gujarat', kState);
      await type(tester, 'e.g. GJ', 'zz');
    });
    await ensure(tester, 'districts', kDistrict, () async {
      await pick(tester, 'Select state', kState);
      await type(tester, 'e.g. Dhemaji', kDistrict);
      await type(tester, 'e.g. DMJ', 'tmd');
    });
    await ensure(tester, 'blocks', kBlock, () async {
      await pick(tester, 'Select state', kState);
      await pick(tester, 'Select district', kDistrict);
      await screenshot(tester, 'masters/block-form');
      await type(tester, 'e.g. Demo Block', kBlock);
    });
    await ensure(tester, 'departments', kDepartment, () async {
      await type(tester, 'e.g. Revenue Department', kDepartment);
      await tapAndSettle(tester, find.text('Select states'));
      await tester.enterText(find.byType(TextField).last, kState);
      await settle(tester);
      await tapAndSettle(tester, find.text(kState).last);
      await screenshot(tester, 'masters/multi-select');
      await tester.tapAt(const Offset(200, 60)); // close the picker
      await settle(tester);
      await screenshot(tester, 'masters/department-form');
    });
    await ensure(tester, 'designations', kDesignation, () async {
      await type(tester, 'e.g. Deputy Secretary', kDesignation);
    });

    // Edit with the status switch, the way that needs two calls
    await action(tester, kDesignation, 'Edit');
    await tapAndSettle(tester, find.text('Status').last);
    await screenshot(tester, 'masters/designation-edit');
    await tapAndSettle(tester, find.text('Save'));
    await screenshot(tester, 'masters/disable-confirm');
    await tapAndSettle(tester, find.text('Disable'));
    await waitFor(tester, find.text('Designation updated.'));
    await waitFor(tester, find.text('Disabled'));
    await screenshot(tester, 'masters/designation-disabled');

    // Leave nothing in the dropdowns
    for (final (tab, name) in [
      ('departments', kDepartment),
      ('blocks', kBlock),
      ('districts', kDistrict),
      ('states', kState),
    ]) {
      await open(tester, tab);
      if (!await search(tester, name)) fail('$name is missing');
      await setActive(tester, name, false);
    }

    await setTheme(tester, 'Dark');
    await tapAndSettle(tester, find.text('Reset filters').first);
    for (final tab in ['states', 'districts', 'blocks', 'departments']) {
      await open(tester, tab);
      if (find.text('Reset filters').evaluate().isNotEmpty) {
        await tapAndSettle(tester, find.text('Reset filters').first);
      }
      await tester.pump(const Duration(seconds: 2));
      await screenshot(tester, 'masters/$tab-dark');
    }
    await tapAndSettle(tester, find.text('Add Department'));
    await tester.pump(const Duration(seconds: 1));
    await screenshot(tester, 'masters/department-form-dark');
    await tapAndSettle(tester, find.text('Cancel'));
    await setTheme(tester, 'System');
  }, skip: !kCreates);
}
