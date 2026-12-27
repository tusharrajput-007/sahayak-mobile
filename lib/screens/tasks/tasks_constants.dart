import 'package:sahayak_mobile/components/badges.dart';

const kTaskPoll = Duration(seconds: 10);

/// The columns of the board, in order.
const kTaskStatusLabels = {
  'NEW': 'New',
  'ACKNOWLEDGED': 'Acknowledged',
  'IN_PROGRESS': 'In progress',
  'BLOCKED': 'Blocked',
  'DONE': 'Done',
};

const kTaskStatusTones = {
  'NEW': Tone.neutral,
  'ACKNOWLEDGED': Tone.info,
  'IN_PROGRESS': Tone.warning,
  'BLOCKED': Tone.danger,
  'DONE': Tone.success,
};

/// Where a card may be dragged to.
const kTaskMoves = {
  'NEW': ['ACKNOWLEDGED'],
  'ACKNOWLEDGED': ['IN_PROGRESS', 'BLOCKED'],
  'IN_PROGRESS': ['DONE', 'BLOCKED'],
  'BLOCKED': ['IN_PROGRESS'],
  'DONE': <String>[],
};

/// One step back, for users who may reopen tasks.
const kTaskBackMoves = {
  'IN_PROGRESS': ['ACKNOWLEDGED'],
  'DONE': ['IN_PROGRESS'],
};

const kTaskSourceLabels = {
  'MANUAL': 'Manual',
  'WAR_ROOM': 'War Room',
  'MEETING': 'Meeting',
  'CHAT': 'Chat message',
  'FIELD_REPORT': 'Field report',
  'SITREP': 'SitRep',
};

/// The sources a person can pick on the New task form.
const kTaskFormSources = ['MANUAL', 'WAR_ROOM'];

const kTaskChannelLabels = {
  'IN_APP': 'SAHAYAK Notifications',
  'EMAIL': 'Email',
  'SMS': 'SMS',
  'WHATSAPP': 'WhatsApp',
  'LINK': 'Owner link',
  'CONSOLE': 'SAHAYAK app',
};

const kTaskTitleMin = 3;
const kTaskTitleMax = 200;
const kTaskDescriptionMax = 1000;
const kTaskNoteMax = 500; // notes, reasons and comments
const kTaskReasonMin = 3;

// Files
const kUploadExtensions = [
  'pdf', 'png', 'jpg', 'jpeg', 'webp', 'doc', 'docx', //
  'xls', 'xlsx', 'ppt', 'pptx', 'txt',
];
const kUploadTypesText =
    'PDF, PNG, JPG, WEBP, DOC, DOCX, XLS, XLSX, PPT, PPTX and TXT';
const kUploadMaxMb = 10;
const kFileTooLarge = 'The file is larger than $kUploadMaxMb MB.';
const kTaskFormMaxFiles = 10;

// Layout of the board
const kColumnsInRowWidth = 768.0;
const kTaskSheetWidth = 600.0;
const kColumnGap = 12.0;

/// Columns side by side are never narrower; the board scrolls sideways instead.
const kColumnMinWidth = 208.0;
const kCardGap = 8.0;

// Dragging a card
const kDragPress = Duration(milliseconds: 200);
const kCardLift = Duration(milliseconds: 160);
const kCardReturn = Duration(milliseconds: 250);
const kCardSettle = Duration(milliseconds: 360);
const kCountPop = Duration(milliseconds: 320);
const kCardNudge = Duration(milliseconds: 600);
const kCardNudgeDelay = Duration(milliseconds: 200);

/// How long the landed card counts as just moved.
const kLandedFor = Duration(milliseconds: 600);

/// Near this distance from the top and bottom the page scrolls under a dragged card.
const kDragScrollEdge = 96.0;
const kDragScrollSpeed = 40.0;
