import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/router.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_screen.dart';

// One page for both routes: choosing a meeting keeps the scope tab and the list
const _pageKey = ValueKey(kMeetingsPath);

final List<RouteBase> meetingsRoutes = [
  pageRoute(
    path: kMeetingsPath,
    pageKey: _pageKey,
    permission: kMeetingsItem.permission,
    builder: (_) => const MeetingsScreen(),
  ),
  pageRoute(
    path: '$kMeetingsPath/:id',
    pageKey: _pageKey,
    permission: kMeetingsItem.permission,
    builder: (state) => MeetingsScreen(meetingId: state.pathParameters['id']),
  ),
];
