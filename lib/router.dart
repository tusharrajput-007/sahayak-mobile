import 'package:go_router/go_router.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/layout/app_shell.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/login/login_screen.dart';
import 'package:sahayak_mobile/screens/masters/masters_routes.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_routes.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_routes.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_routes.dart';
import 'package:sahayak_mobile/services/session.dart';

/// Each page keeps its own routes in its folder, e.g. screens/tasks/tasks_routes.dart.
GoRouter createRouter(Session session) => GoRouter(
  refreshListenable: session,
  redirect: (context, state) => _guard(session, state),
  routes: [
    GoRoute(
      path: kLoginPath,
      pageBuilder: (_, _) => const NoTransitionPage(child: LoginScreen()),
    ),
    ShellRoute(
      builder: (_, state, child) =>
          AppShell(location: state.matchedLocation, child: child),
      routes: [
        ...warRoomRoutes,
        ...meetingsRoutes,
        ...tasksRoutes,
        ...mastersRoutes,
      ],
    ),
  ],
);

/// Without a login every page leads to the login page, which then returns to that page.
String? _guard(Session session, GoRouterState state) {
  final atLogin = state.matchedLocation == kLoginPath;
  if (session.user != null) {
    return atLogin ? state.uri.queryParameters['from'] ?? kWarRoomPath : null;
  }
  if (atLogin) return null;
  return Uri(
    path: kLoginPath,
    queryParameters: {'from': '${state.uri}'},
  ).toString();
}

/// A page inside the shell. Without [permission] the user sees the 403 page instead.
/// Pages change at once, without an animation, as on the website.
/// Routes with the same [pageKey] share one page, which keeps its state between them.
GoRoute pageRoute({
  required String path,
  required String permission,
  required Widget Function(GoRouterState state) builder,
  LocalKey? pageKey,
}) => GoRoute(
  path: path,
  pageBuilder: (context, state) => NoTransitionPage(
    key: pageKey ?? state.pageKey,
    child: context.watch<Session>().can(permission)
        ? builder(state)
        : const AppPage(children: [ForbiddenView()]),
  ),
);
