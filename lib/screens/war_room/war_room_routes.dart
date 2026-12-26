import 'package:go_router/go_router.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/router.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_screen.dart';

final List<RouteBase> warRoomRoutes = [
  pageRoute(
    path: kWarRoomPath,
    permission: kWarRoomItem.permission,
    builder: (_) => const WarRoomScreen(),
  ),
];
