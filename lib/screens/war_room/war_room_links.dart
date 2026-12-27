import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/tasks/task_sheets.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

/// Follows a link of the website: a task and the app's own pages open here, the rest in the browser.
Future<void> openHref(BuildContext context, String href) async {
  final uri = Uri.parse(href);
  final taskId = uri.queryParameters['task'];
  if (uri.path == kTasksPath && taskId != null) {
    return openTask(context, taskId);
  }
  final isInApp = [
    kMeetingsPath,
    kTasksPath,
  ].any((path) => uri.path == path || uri.path.startsWith('$path/'));
  isInApp ? context.go(href) : await openWebsite(href);
}
