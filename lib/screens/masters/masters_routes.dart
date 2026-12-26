import 'package:go_router/go_router.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/router.dart';
import 'package:sahayak_mobile/screens/masters/masters_screen.dart';

final List<RouteBase> mastersRoutes = [
  for (final item in kMasterItems)
    pageRoute(
      path: item.path,
      permission: item.permission,
      builder: (_) => MastersScreen(item: item),
    ),
];
