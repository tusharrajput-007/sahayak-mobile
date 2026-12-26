import 'package:go_router/go_router.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/router.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_screen.dart';

final List<RouteBase> tasksRoutes = [
  pageRoute(
    path: kTasksPath,
    permission: kTasksItem.permission,
    builder: (_) => const TasksScreen(),
  ),
];
