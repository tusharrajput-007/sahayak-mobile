import 'package:sahayak_mobile/models/option.dart';

const kIrsSections = [
  Option('COMMAND', 'Command'),
  Option('OPERATIONS', 'Operations'),
  Option('PLANNING', 'Planning'),
  Option('LOGISTICS', 'Logistics'),
];

const kIrsPostStatuses = [
  Option('ON_DUTY', 'On duty'),
  Option('ON_CALL', 'On call'),
  Option('STANDBY', 'Standby'),
];

const kIrsFromLevels = [
  Option('1', 'Every level'),
  Option('2', 'Level 2 and 3'),
  Option('3', 'Level 3 only'),
];

const kIrsDefaultOrder = 100;
const kIrsMaxOfficers = 50;
const kIrsOrderLength = 3;
const kIrsTitleLength = 100;
const kIrsCodeLength = 10;
const kIrsHolderLength = 150;

/// Officers shown in the form before "+N more".
const kIrsMaxBadges = 4;

/// The posts of a state without a list of its own, as the server has them.
const kStandardIrsPosts = [
  'Responsible Officer',
  'Incident Commander',
  'Deputy Incident Commander',
  'Information & Media Officer',
  'Liaison Officer',
  'Safety Officer',
  'Operations Section Chief',
  'Response Branch Director',
  'Transportation Branch Director',
  'Staging Area Manager',
  'Planning Section Chief',
  'Situation Unit',
  'Resource Unit',
  'Documentation Unit',
  'Demobilisation Unit',
  'Logistics Section Chief',
  'Service Branch',
  'Support Branch',
  'Finance Branch',
];

/// The permissions and the API use different names.
const kIrsResource = 'irs-posts';
const kIrsPath = 'irs-post-templates';
const kIrsDisableText =
    'Operation centers opened from now on will not get this post. Running ones keep theirs.';
