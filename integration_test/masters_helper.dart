import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/record_card.dart';

import 'helper.dart';

// Masters cannot be deleted, so the records are made once, reused by later runs and left
// disabled.
const kState = 'TEST- Mobile State';
const kDistrict = 'TEST- Mobile District';
const kBlock = 'TEST- Mobile Block';
const kDepartment = 'TEST- Mobile Department';
const kDesignation = 'TEST- Mobile Designation';
const kVillage = 'TEST- Mobile Village';
const kUser = 'TEST- Mobile User';
const kTeam = 'TEST- Mobile Team';
const kIrsPost = 'TEST- Mobile Post';

Future<void> theme(WidgetTester tester, String name) async {
  await tapAndSettle(tester, find.byTooltip('Theme'));
  await tapAndSettle(tester, find.text(name));
}

Future<void> open(WidgetTester tester, String tab) async {
  GoRouter.of(tester.element(find.byType(AppPage))).go('/masters/$tab');
  await tester.pump(const Duration(milliseconds: 500));
  await waitFor(tester, find.byType(RecordCard));
}

/// Not tester.ensureVisible: that can leave the widget under the bar at the top.
Future<void> show(WidgetTester tester, Finder target) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await settle(tester);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.3);
  await settle(tester);
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await show(tester, target);
  await tapAndSettle(tester, target);
}

Future<void> type(WidgetTester tester, String hint, String text) async {
  await tester.enterText(find.widgetWithText(TextField, hint), text);
  await settle(tester);
}

Future<void> pick(WidgetTester tester, String box, String option) async {
  await tap(tester, find.text(box).last);
  await waitFor(tester, find.text(option));
  await tap(tester, find.text(option).last);
}

/// Searches the record; false when it does not exist.
Future<bool> search(WidgetTester tester, String name) async {
  await tester.enterText(find.byType(TextField).first, name);
  await tester.pump(const Duration(seconds: 3));
  FocusManager.instance.primaryFocus?.unfocus(); // the keyboard hides the rows
  await settle(tester);
  return find.widgetWithText(RecordCard, name).evaluate().isNotEmpty;
}

Future<void> action(WidgetTester tester, String name, String label) async {
  await tap(tester, find.byTooltip('Actions for $name'));
  await tapAndSettle(tester, find.widgetWithText(MenuItemButton, label));
}

Future<void> setActive(WidgetTester tester, String name, bool on) async {
  await action(tester, name, on ? 'Enable' : 'Disable');
  if (!on) {
    await waitFor(tester, find.text('Disable $name?'));
    await tapAndSettle(tester, find.text('Disable').last);
  }
  await waitFor(tester, find.text('$name ${on ? 'enabled' : 'disabled'}.'));
}

/// Opens the tab with the record [name] enabled, after [fill] when it must be added first.
Future<void> ensure(
  WidgetTester tester,
  String tab,
  String name,
  Future<void> Function() fill,
) async {
  await open(tester, tab);
  if (!await search(tester, name)) {
    await tap(tester, find.widgetWithIcon(TextButton, LucideIcons.plus).first);
    await fill();
    await tapAndSettle(tester, find.text('Save'));
    await waitFor(tester, find.textContaining(' added.'));
    await waitFor(tester, find.widgetWithText(RecordCard, name));
  } else if (find.text('Disabled').evaluate().isNotEmpty) {
    await setActive(tester, name, true);
  }
}

Future<void> pickMany(WidgetTester tester, String box, String option) async {
  await tap(tester, find.text(box));
  await tester.enterText(find.byType(TextField).last, option);
  await settle(tester);
  await tapAndSettle(tester, find.text(option).last);
  await tester.tapAt(const Offset(200, 60)); // close the picker
  await settle(tester);
}

/// A picture of the page with [target] in view.
Future<void> shot(WidgetTester tester, String name, [Finder? target]) async {
  if (target != null) await show(tester, target);
  await tester.pump(const Duration(seconds: 1));
  await settle(tester);
  await screenshot(tester, 'masters/$name');
}

Future<void> goTo(WidgetTester tester, String path) async {
  GoRouter.of(tester.element(find.byType(AppPage).first)).go('/masters/$path');
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> resetFilters(WidgetTester tester) async {
  if (find.text('Reset filters').evaluate().isEmpty) return;
  await tapAndSettle(tester, find.text('Reset filters').first);
  await waitFor(tester, find.byType(RecordCard));
}
