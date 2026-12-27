import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// [page] under a router like in the app: menus listen to Android's back button through it.
Widget routedApp(Widget page, {TransitionBuilder? builder}) =>
    MaterialApp.router(
      theme: buildTheme(Brightness.light),
      builder: builder,
      routerConfig: GoRouter(
        routes: [GoRoute(path: '/', builder: (_, _) => page)],
      ),
    );
