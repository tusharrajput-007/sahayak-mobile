import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/spinner.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/router.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/services/theme_controller.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SahayakApp(preferences: await SharedPreferences.getInstance()));
}

class SahayakApp extends StatefulWidget {
  final SharedPreferences preferences;

  const SahayakApp({super.key, required this.preferences});

  @override
  State<SahayakApp> createState() => _SahayakAppState();
}

class _SahayakAppState extends State<SahayakApp> {
  final _session = Session();
  late final _console = Console(_session, widget.preferences);
  late final _theme = ThemeController(widget.preferences);
  late final GoRouter _router = createRouter(_session);

  @override
  void initState() {
    super.initState();
    _session.restore();
  }

  @override
  void dispose() {
    _router.dispose();
    _console.dispose();
    _theme.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: _session),
      ChangeNotifierProvider.value(value: _console),
      ChangeNotifierProvider.value(value: _theme),
    ],
    child: Consumer<ThemeController>(
      builder: (context, theme, _) => MaterialApp.router(
        title: kAppName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: theme.mode,
        themeAnimationDuration: Duration.zero, // the website switches at once
        routerConfig: _router,
        builder: (context, page) => AnnotatedRegion(
          value: context.isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: context.select((Session s) => s.isRestoring)
              ? const FullScreenLoader()
              : ToastHost(child: page!),
        ),
      ),
    ),
  );
}
