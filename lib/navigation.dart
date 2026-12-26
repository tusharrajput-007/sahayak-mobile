import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/models/console_frame.dart';

/// Paths of the pages, the same as on the website.
const kLoginPath = '/login';
const kWarRoomPath = '/';
const kMeetingsPath = '/meetings';
const kTasksPath = '/tasks';
const kMastersPath = '/masters';

/// A page in the menu.
class NavItem {
  final String title;
  final IconData icon;
  final String path;
  final String permission;

  const NavItem(this.title, this.icon, this.path, this.permission);

  bool isOpen(String location) =>
      path == kWarRoomPath ? location == path : location.startsWith(path);
}

const kWarRoomItem = NavItem(
  'War Room',
  LucideIcons.layoutDashboard,
  kWarRoomPath,
  'war-room:view',
);
const kMeetingsItem = NavItem(
  'Meetings',
  LucideIcons.calendarClock,
  kMeetingsPath,
  'meetings:view',
);
const kTasksItem = NavItem(
  'Tasks',
  LucideIcons.clipboardList,
  kTasksPath,
  'tasks:view',
);

/// The menu's groups. "Administration" with Masters comes after them.
const kNavGroups = {
  'Command': [kWarRoomItem, kMeetingsItem],
  'Operations': [kTasksItem],
};

/// The red count next to a menu item; null when there is nothing to show.
String? navBadge(NavItem item, ConsoleFrame? frame) {
  if (frame == null) return null;
  if (item == kMeetingsItem && frame.meetingsLive > 0) {
    return '${frame.meetingsLive} live';
  }
  if (item == kTasksItem && frame.tasksOverdue > 0) {
    return '${frame.tasksOverdue}';
  }
  return null;
}

/// The tabs of the Masters page.
const kMasterItems = [
  NavItem('States', LucideIcons.map, '/masters/states', 'states:view'),
  NavItem(
    'Districts',
    LucideIcons.mapPin,
    '/masters/districts',
    'districts:view',
  ),
  NavItem('Blocks', LucideIcons.landPlot, '/masters/blocks', 'blocks:view'),
  NavItem('Villages', LucideIcons.trees, '/masters/villages', 'villages:view'),
  NavItem(
    'Departments',
    LucideIcons.building2,
    '/masters/departments',
    'departments:view',
  ),
  NavItem(
    'Designations',
    LucideIcons.idCard,
    '/masters/designations',
    'designations:view',
  ),
  NavItem(
    'Disaster Types',
    LucideIcons.waves,
    '/masters/disaster-types',
    'disaster-types:view',
  ),
  NavItem(
    'Team Types',
    LucideIcons.briefcase,
    '/masters/team-types',
    'team-types:view',
  ),
  NavItem('Users', LucideIcons.users, '/masters/users', 'users:view'),
  NavItem(
    'Response Teams',
    LucideIcons.usersRound,
    '/masters/response-teams',
    'response-teams:view',
  ),
  NavItem(
    'IRS posts',
    LucideIcons.network,
    '/masters/irs-posts',
    'irs-posts:view',
  ),
];
