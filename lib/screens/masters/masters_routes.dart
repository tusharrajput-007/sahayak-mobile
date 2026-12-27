import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/router.dart';
import 'package:sahayak_mobile/screens/masters/pages/blocks_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/departments_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/designations_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/disaster_types_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/districts_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/states_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/irs_posts_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/response_teams_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/users_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/villages_page.dart';
import 'package:sahayak_mobile/screens/masters/teams/team_detail_page.dart';
import 'package:sahayak_mobile/screens/masters/teams/team_form_page.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/screens/masters/pages/team_types_page.dart';

final List<RouteBase> mastersRoutes = [
  for (final item in kMasterItems)
    pageRoute(
      path: item.path,
      permission: item.permission,
      builder: (_) => _pageOf(item),
    ),
  // Before ":id", or "new" would be the id of a team
  pageRoute(
    path: '$kTeamsPagePath/new',
    permission: '$kTeamsResource:create',
    builder: (_) => const TeamFormPage(),
  ),
  pageRoute(
    path: '$kTeamsPagePath/:id',
    permission: '$kTeamsResource:view',
    builder: (state) => TeamDetailPage(
      key: ValueKey(state.pathParameters['id']),
      item: kMasterItems.firstWhere((item) => item.path == kTeamsPagePath),
      teamId: state.pathParameters['id']!,
    ),
  ),
  pageRoute(
    path: '$kTeamsPagePath/:id/edit',
    permission: '$kTeamsResource:edit',
    builder: (state) => TeamFormPage(
      key: ValueKey(state.pathParameters['id']),
      teamId: state.pathParameters['id'],
    ),
  ),
];

Widget _pageOf(NavItem item) => switch (item.path) {
  '/masters/states' => StatesPage(item: item),
  '/masters/districts' => DistrictsPage(item: item),
  '/masters/blocks' => BlocksPage(item: item),
  '/masters/departments' => DepartmentsPage(item: item),
  '/masters/designations' => DesignationsPage(item: item),
  '/masters/disaster-types' => DisasterTypesPage(item: item),
  '/masters/team-types' => TeamTypesPage(item: item),
  '/masters/villages' => VillagesPage(item: item),
  '/masters/users' => UsersPage(item: item),
  '/masters/irs-posts' => IrsPostsPage(item: item),
  kTeamsPagePath => ResponseTeamsPage(item: item),
  _ => throw StateError('No page for ${item.path}'),
};
