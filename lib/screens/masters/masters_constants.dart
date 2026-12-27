import 'package:flutter/services.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_filter.dart';

/// One record of a master, as the server sends it.
typedef MasterRecord = Map<String, dynamic>;

const kActiveOptions = [
  Option('active', 'Enabled'),
  Option('inactive', 'Disabled'),
];

const kStatusFilter = ListFilter(
  key: 'status',
  label: 'Status',
  allLabel: 'All statuses',
  options: kActiveOptions,
);

const kStateFilter = ListFilter(
  key: 'stateId',
  label: 'State',
  allLabel: 'All states',
  lookup: 'states',
);

const kDistrictFilter = ListFilter(
  key: 'districtId',
  label: 'District',
  allLabel: 'All districts',
  lookup: 'districts',
  parent: 'stateId',
  noParentLabel: 'Pick a state first',
);

const kBlockFilter = ListFilter(
  key: 'blockId',
  label: 'Block',
  allLabel: 'All blocks',
  lookup: 'blocks',
  parent: 'districtId',
  noParentLabel: 'Pick a district first',
);

const kDepartmentFilter = ListFilter(
  key: 'departmentId',
  label: 'Department',
  allLabel: 'All departments',
  lookup: 'departments',
);

const kDropdownDisableText =
    'It will stay in past records but will not appear in dropdowns for new meetings and teams.';

const kCoordinateKeyboard = TextInputType.numberWithOptions(
  decimal: true,
  signed: true,
);

const kRowMenuWidth = 160.0;
const kSortMenuWidth = 200.0;

/// The longest search text the server accepts.
const kSearchMaxLength = 100;

// The longest texts the server accepts
const kMasterNameLength = 100;
const kLgdCodeLength = 10;
const kStateCodeLength = 3;
const kDistrictCodeLength = 5;
const kDisasterCodeLength = 5;
const kDepartmentNameLength = 150;
const kTeamTypeNameLength = 50;
const kTeamTypeFullNameLength = 150;

/// States shown on a department before "+N more".
const kMaxBadges = 3;

// Village import; the server has the same limit
const kImportMaxMb = 15;
const kImportExtensions = ['xlsx', 'csv'];

/// Lists inside a form or dialog scroll above this height.
const kInnerListHeight = 192.0;

/// The `extra` of a route when Android's back opens a list: it is as the user left it.
const kBackToList = 'backToList';
