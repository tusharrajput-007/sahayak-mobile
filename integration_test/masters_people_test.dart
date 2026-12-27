import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/screens/masters/teams/team_status.dart';
import 'package:sahayak_mobile/screens/masters/widgets/fieldset.dart';
import 'package:sahayak_mobile/screens/masters/widgets/record_card.dart';

import 'helper.dart';
import 'masters_helper.dart';

// Changes TEST- records, so it needs --dart-define=CREATE=true. Run it after masters_test.dart.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('people and teams', (tester) async {
    await startLoggedIn(tester);
    await setTheme(tester, 'Light');
    for (final tab in ['villages', 'users', 'response-teams', 'irs-posts']) {
      await goTo(tester, tab);
      await waitFor(tester, find.byType(RecordCard));
      await resetFilters(tester);
      await shot(tester, tab);
    }

    Future<void> missing() async =>
        fail('Run masters_test.dart before this one');
    for (final (tab, name) in [
      ('states', kState),
      ('districts', kDistrict),
      ('blocks', kBlock),
      ('departments', kDepartment),
      ('designations', kDesignation),
    ]) {
      await ensure(tester, tab, name, missing);
    }

    await ensure(tester, 'villages', kVillage, () async {
      await pick(tester, 'Select state', kState);
      await pick(tester, 'Select district', kDistrict);
      await pick(tester, 'Select block', kBlock);
      await type(tester, 'e.g. Demo Village', kVillage);
      await shot(tester, 'village-form');
    });
    await tap(tester, find.text('Import LGD file'));
    await shot(tester, 'village-import');
    await tapAndSettle(tester, find.text('Cancel'));

    await ensure(tester, 'users', kUser, () async {
      await tapAndSettle(tester, find.text('Save'));
      await shot(tester, 'user-errors');
      await type(tester, 'Full name', kUser);
      await type(tester, 'name@example.com', 'test-mobile-user@example.com');
      await type(tester, '10-digit mobile number', '9000009137');
      await pick(tester, 'Select role', 'Field User');
      await pickMany(tester, 'Select states', kState);
      await pick(tester, 'Select department', kDepartment);
      await pick(tester, 'Select designation', kDesignation);
      await pickMany(tester, 'No whole blocks', '$kBlock ($kDistrict)');
      final search = find.widgetWithText(
        TextField,
        'Type 2 or more letters of a village name or its LGD code',
      );
      await show(tester, search);
      await tester.enterText(search, 'TEST');
      await waitFor(tester, find.text('Whole block mapped'));
      await shot(tester, 'user-villages', find.text('Whole block mapped'));
      // Nobody needs it again
      final random = Random.secure();
      final password =
          'Aq#7${[for (var i = 0; i < 20; i++) random.nextInt(10)].join()}';
      final fields = find.byType(TextField);
      final count = fields.evaluate().length;
      for (final index in [count - 2, count - 1]) {
        await show(tester, fields.at(index));
        await tester.enterText(fields.at(index), password);
      }
      await settle(tester);
      await shot(tester, 'user-password', find.text('Password rules'));
    });
    await shot(tester, 'user-card', find.byType(RecordCard));
    await action(tester, kUser, 'Edit');
    await waitFor(tester, find.text('$kBlock ($kDistrict)'));
    await shot(tester, 'user-edit');
    await shot(tester, 'user-edit-mapping', find.byType(Fieldset).first);
    await tap(tester, find.text('Set a new password'));
    await shot(tester, 'user-edit-end', find.text('Password rules'));
    await tapAndSettle(tester, find.text('Save'));
    await waitFor(tester, find.text('User updated.'));

    await ensure(tester, 'irs-posts', kIrsPost, () async {
      await pick(tester, 'Select state', kState);
      await type(tester, 'e.g. Safety Officer', kIrsPost);
      await type(tester, 'e.g. SO', 'tmp');
      await shot(tester, 'irs-form');
      await pick(tester, 'None', '$kUser ($kDesignation)');
      await shot(tester, 'irs-form-end', find.text('Qualified officers').last);
    });
    await tap(tester, find.text('All states'));
    await tap(tester, find.widgetWithText(MenuItemButton, kState));
    await waitFor(tester, find.textContaining('uses its own IRS list'));
    await shot(tester, 'irs-own-list');
    await setActive(tester, kIrsPost, false);
    await waitFor(tester, find.textContaining('IRS list: 0 active posts'));
    await tap(tester, find.text(kState).first); // the filter
    await tap(tester, find.widgetWithText(MenuItemButton, 'Bihar'));
    await waitFor(tester, find.textContaining('uses the standard IRS list'));
    await shot(tester, 'irs-standard-list');
    await resetFilters(tester);

    await open(tester, 'response-teams');
    if (await search(tester, kTeam)) {
      if (find.text('Disabled').evaluate().isNotEmpty) {
        await setActive(tester, kTeam, true);
      }
      await tap(tester, find.text(kTeam).last);
    } else {
      await tap(tester, find.text('Add Team').first);
      await waitFor(tester, find.text('e.g. Assam Flood Core'));
      await shot(tester, 'team-form');
      await type(tester, 'e.g. Assam Flood Core', kTeam);
      await pick(tester, 'Select state', kState);
      await waitFor(tester, find.text(kUser));
      await tap(tester, find.text(kUser));
      await shot(tester, 'team-members', find.text('Search users…'));
      await pick(tester, 'Select the lead', kUser);
      final map = find.byType(FlutterMap);
      await show(tester, map);
      await tapAndSettle(tester, map);
      await waitFor(tester, find.text('Clear pin'));
      final pin = find.byKey(const ValueKey('pin'));
      final before = tester.getCenter(pin);
      await tester.drag(pin, const Offset(50, 30));
      await settle(tester);
      final moved = tester.getCenter(pin) - before;
      expect(moved.dx, closeTo(50, 6));
      expect(moved.dy, closeTo(30, 6));
      await tester.pump(const Duration(seconds: 3)); // the tiles
      await shot(tester, 'team-map', find.text('Clear pin'));
      await type(tester, 'e.g. SDRF post, Dhemaji', 'TEST- Base');
      // A rule could call the team for a real incident, so it does not stay
      await tap(tester, find.text('Add rule'));
      await shot(tester, 'team-rules', find.text('Any, Level 2 and above'));
      await tap(tester, find.byTooltip('Remove rule 1'));
      await tap(tester, find.text('Save'));
    }
    await waitFor(tester, find.textContaining('Notified automatically when:'));
    await waitFor(tester, find.byType(RecordCard));
    await shot(tester, 'team-detail');
    await tap(tester, find.text('Add members').first);
    await shot(tester, 'team-add-members');
    await tapAndSettle(tester, find.text('Cancel'));
    await tap(tester, find.byTooltip(RegExp('Actions for $kUser')));
    await tapAndSettle(tester, find.text('Disable in team'));
    await shot(tester, 'member-disable');
    await tapAndSettle(tester, find.text('Cancel'));
    await tap(tester, find.byType(TeamStatusControl).first);
    await shot(tester, 'team-status-menu');
    if (find.text('Standby').evaluate().length == 2) {
      await tapAndSettle(tester, find.text('Off duty'));
      await waitFor(tester, find.text('$kTeam: Off duty'));
    } else {
      await tester.tapAt(const Offset(5, 300)); // it is off duty already
      await settle(tester);
    }

    await setTheme(tester, 'Dark');
    await tap(tester, find.text('Edit').first);
    await waitFor(tester, find.text('Clear pin'));
    await shot(tester, 'team-form-dark');
    await tester.pump(const Duration(seconds: 3));
    await shot(tester, 'team-map-dark', find.text('Clear pin'));
    // Android's back leaves the form, then the team
    await tester.binding.handlePopRoute();
    await waitFor(tester, find.textContaining('Notified automatically when:'));
    await shot(tester, 'team-detail-dark');
    await tester.binding.handlePopRoute();
    await waitFor(tester, find.byTooltip('Actions for $kTeam'));
    await setActive(tester, kTeam, false);
    await resetFilters(tester);
    await shot(tester, 'response-teams-dark');

    // The team first, then what it needs
    for (final (tab, name) in [
      ('users', kUser),
      ('villages', kVillage),
      ('departments', kDepartment),
      ('designations', kDesignation),
      ('blocks', kBlock),
      ('districts', kDistrict),
      ('states', kState),
    ]) {
      await open(tester, tab);
      if (!await search(tester, name)) fail('$name is missing');
      await setActive(tester, name, false);
      await resetFilters(tester);
      if (tab == 'users' || tab == 'villages') await shot(tester, '$tab-dark');
    }
    await open(tester, 'irs-posts');
    await shot(tester, 'irs-posts-dark');
    await open(tester, 'users');
    await tap(tester, find.text('Add User'));
    await shot(tester, 'user-form-dark');
    await tapAndSettle(tester, find.text('Cancel'));
    await setTheme(tester, 'System');
  }, skip: !kCreates);
}
