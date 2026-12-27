import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/screens/tasks/new_task_sheet.dart';
import 'package:sahayak_mobile/screens/tasks/task_sheet.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';

// The two panels of tasks. The War Room and Meetings open them too.

/// Opens the panel of one task.
Future<void> openTask(BuildContext context, String taskId) =>
    showAppSheet(context, (_) => TaskSheet(taskId), wideWidth: kTaskSheetWidth);

/// Opens "New task" for [incident] and returns the id of the created task, or null.
Future<String?> openNewTask(
  BuildContext context, {
  required Incident incident,
  String? districtId,
  String source = 'MANUAL',
}) => showAppSheet(
  context,
  (_) =>
      NewTaskSheet(incident: incident, districtId: districtId, source: source),
);
