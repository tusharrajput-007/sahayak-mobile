import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:sahayak_mobile/utils/format.dart';

const kTeamsResource = 'response-teams';
const kTeamsPagePath = '/masters/$kTeamsResource';
const kTeamsTitle = 'Response Teams';

const kTeamDisableText =
    'It will stay in past meetings but will not appear in the team list for new meetings.';
const kMemberDisableText =
    'They stay in the team history and in past meetings, but new meetings from this team will not include them.';

/// What a team is doing, with a line for the menu.
const kTeamStatuses = [
  Option('STANDBY', 'Standby', description: 'Free: can be assigned a job.'),
  Option('ASSIGNED', 'Assigned', description: 'Has a job, not moving yet.'),
  Option('EN_ROUTE', 'En route', description: 'On the way to a job.'),
  Option('ACTIVE', 'Active', description: 'At work on site (deployed).'),
  Option(
    'OFF_DUTY',
    'Off duty',
    description: 'Resting or out of service: not assigned.',
  ),
];

const kTeamStatusTones = {
  'STANDBY': Tone.success,
  'ASSIGNED': Tone.info,
  'EN_ROUTE': Tone.warning,
  'ACTIVE': Tone.danger,
  'OFF_DUTY': Tone.neutral,
};

const kTeamStatusMenuWidth = 288.0;

/// Height of the touch areas around single lines of text.
const kTeamTapHeight = 40.0;

const kTeamAgencies = [
  Option('NDRF', 'NDRF'),
  Option('SDRF', 'SDRF'),
  Option('FIRE', 'Fire & Emergency'),
  Option('POLICE', 'Police'),
  Option('CIVIL_DEFENCE', 'Civil Defence'),
  Option('OTHER', 'Other'),
];

const kTeamNameLength = 150;
const kBaseNameLength = 200;

// Auto-notify rules
const kMaxRules = 20;
const kMaxLevel = 3;
const kDefaultRuleLevel = 2;

/// Districts named in a rule before "+N more".
const kMaxRuleDistricts = 3;

/// The lists of the member picker scroll above this height.
const kMemberPanelHeight = 288.0;

/// Live events after which a team may look different.
bool isTeamEvent(LiveEvent event) =>
    const {'team-status', 'ready', 'resync'}.contains(event['type']);

/// "Since 17-Nov-2026, 02:05 PM · by N. Bora"
String teamStatusSince(MasterRecord team) {
  final by = team['opStatusBy'];
  final since = formatDateTime(DateTime.parse(team['opStatusAt']));
  return 'Since $since${by == null ? '' : ' · by ${by['name']}'}';
}

/// "Level 2 and above"; the top level has nothing above it.
String levelText(int level) =>
    level >= kMaxLevel ? 'Level $level' : 'Level $level and above';

/// "Flood, Level 2 and above · Dhemaji, Lakhimpur"; without a [disaster] "Any".
String ruleText(String? disaster, int minLevel, List<String> districts) {
  final more = districts.length - kMaxRuleDistricts;
  final names = districts.take(kMaxRuleDistricts).join(', ');
  final where = districts.isEmpty
      ? ''
      : ' · $names${more > 0 ? ' +$more more' : ''}';
  return '${disaster ?? 'Any'}, ${levelText(minLevel)}$where';
}

/// The national definitions of the levels.
final kRuleLevels = [
  Option(
    '1',
    levelText(1),
    description: 'Managed by the district with its own resources.',
  ),
  Option(
    '2',
    levelText(2),
    description: 'Needs the state to step in with its resources.',
  ),
  Option(
    '3',
    levelText(3),
    description: 'Near catastrophic: the state needs central (national) help.',
  ),
];
