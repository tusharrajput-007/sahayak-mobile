import 'package:go_router/go_router.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/router.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_screen.dart';

final List<RouteBase> meetingsRoutes = [
  pageRoute(
    path: kMeetingsPath,
    permission: kMeetingsItem.permission,
    builder: (_) => const MeetingsScreen(),
  ),
  pageRoute(
    path: '$kMeetingsPath/:id',
    permission: kMeetingsItem.permission,
    builder: (state) => MeetingsScreen(meetingId: state.pathParameters['id']),
  ),
];
