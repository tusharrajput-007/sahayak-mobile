const kLiveMeetingPoll = Duration(seconds: 1);
const kMeetingPoll = Duration(seconds: 10);

const kVideoWarningDuration = Duration(seconds: 10);
const kLeftoverWarningDuration = Duration(seconds: 20);

const kMeetingStatusLabels = {
  'SCHEDULED': 'Scheduled',
  'LIVE': 'Live',
  'COMPLETED': 'Completed',
  'CANCELLED': 'Cancelled',
  'NOT_HELD': 'Not held',
};

const kDefaultMeetingMinutes = 60;
const kMeetingTitleLength = 255;

/// How a video provider and its link are named in the form and its messages.
class VideoProvider {
  final String label;

  /// The provider's key in GET /meta/integrations.
  final String integrationKey;
  final String link;
  final String linkShort;
  final String event;
  final String place;
  final String accountLabel;
  final String syncedFields;
  final String createButton;

  const VideoProvider({
    required this.label,
    required this.integrationKey,
    required this.link,
    required this.linkShort,
    required this.event,
    required this.place,
    required this.accountLabel,
    required this.syncedFields,
    required this.createButton,
  });
}

/// By the server's name of the provider.
const kVideoProviders = {
  'GOOGLE_MEET': VideoProvider(
    label: 'Google Meet',
    integrationKey: 'googleMeet',
    link: 'Google Meet link',
    linkShort: 'Meet link',
    event: 'Google Calendar event',
    place: 'that Google calendar',
    accountLabel: 'account',
    syncedFields: 'the title, time or attendees change',
    createButton: 'Create Meet link',
  ),
  'ZOOM': VideoProvider(
    label: 'Zoom',
    integrationKey: 'zoom',
    link: 'Zoom meeting',
    linkShort: 'Zoom link',
    event: 'Zoom meeting',
    place: 'that Zoom account',
    accountLabel: 'host',
    syncedFields: 'the title or time changes',
    createButton: 'Create Zoom meeting',
  ),
};

const kNoteTakerName = 'SAHAYAK Note-taker';

const kBotStatusLabels = {
  'NONE': 'No note-taker',
  'JOINING': 'Note-taker joining',
  'WAITING': 'Waiting to be let in',
  'IN_CALL': 'Note-taker in the call',
  'ENDED': 'Note-taker left',
  'FAILED': 'Note-taker could not join',
};

/// The note-taker is in the call or on its way.
const kBotActiveStatuses = {'JOINING', 'WAITING', 'IN_CALL'};

const kBotStatusHelp = {
  'JOINING':
      'The note-taker is opening the call. It shows up as “$kNoteTakerName”.',
  'WAITING': 'Waiting to be let in — admit “$kNoteTakerName” in the call.',
  'IN_CALL':
      'The note-taker is listening. Lines appear a few seconds after they are '
      'spoken.',
};

const kSimulator = 'SIMULATOR';
const kTranscriptSourceLabels = {
  'VEXA': 'Vexa note-taker',
  'RECALL': 'Recall note-taker',
  kSimulator: 'Simulated meeting',
};

const kNoteTakerSent =
    'Note-taker sent. Admit “$kNoteTakerName” when it asks to join the call.';
const kCallLinkHint =
    'Paste a Google Meet link (https://meet.google.com/abc-defg-hij) or a '
    'Zoom link (https://…zoom.us/j/…).';

// Transcript
const kTranscriptViewKey = 'sahayak.transcriptView'; // saved on the phone
const kSpokenView = 'spoken';
const kTranscriptMinHeight = 160.0;

/// Tallest a list inside the page gets before it scrolls by itself.
const kInnerListMaxHeight = 448.0;

/// This close to the end counts as reading the newest line.
const kFollowDistance = 40.0;

const kUnknownLanguage = 'und';
const kLanguageTags = {
  'en': 'EN',
  'hi': 'HI',
  'as': 'AS',
  'bn': 'BN',
  'gu': 'GU',
  'or': 'OR',
  'ta': 'TA',
  'ur': 'UR',
  kUnknownLanguage: '?',
};
const kLanguageNames = {
  'en': 'English',
  'hi': 'हिन्दी',
  'as': 'অসমীয়া',
  'bn': 'বাংলা',
  'gu': 'ગુજરાતી',
  'or': 'ଓଡ଼ିଆ',
  'ta': 'தமிழ்',
  'ur': 'اردو',
  kUnknownLanguage: 'Language not detected',
};

// Minutes
const kSuggestionKindLabels = {'ACTION': 'Action item', 'DECISION': 'Decision'};
const kSuggestionOriginLabels = {
  'AI': 'AI suggestion',
  'DEMO': 'Demo suggestion',
  'MANUAL': 'Added by the editor',
};
const kDrafterLabels = {'AI': 'AI draft', 'DEMO': 'Demo suggestions'};
const kSuggestionTextLength = 1000;
const kRejectReasonLength = 500;

// Side panels on a wide screen
const kMeetingSheetWidth = 760.0;
const kPeopleSheetWidth = 448.0;
