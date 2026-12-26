import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/models/incident.dart';

// Placeholder: the Tasks page fills these in. The War Room calls them too, so their
// parameters stay as they are.

/// Opens the panel of one task.
Future<void> openTask(BuildContext context, String taskId) =>
    showAppSheet(context, (_) => const AppSheet(title: 'Task', children: []));

/// Opens "New task" for [incident] and returns the id of the created task, or null.
Future<String?> openNewTask(
  BuildContext context, {
  required Incident incident,
  String? districtId,
  String source = 'MANUAL',
}) => showAppSheet(
  context,
  (_) => const AppSheet(title: 'New task', children: []),
);
