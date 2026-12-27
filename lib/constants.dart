// App-wide settings and texts. Texts, intervals and sizes of one page live in that page's folder.

import 'package:latlong2/latlong.dart';

const kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://sahayak-tushar.internal.veldev.com/api',
);

// Maps
const kMapCenter = LatLng(22.5, 82.5); // India
const kMapZoom = 5.0;
const kMapMinZoom = 4.0;
const kTileUrl = String.fromEnvironment(
  'MAP_TILE_URL',
  defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
);
const kMapCreditUrl = 'https://www.openstreetmap.org/copyright';

const kAppName = 'SAHAYAK';
const kAppFullName = 'Emergency Operations Console';
const kPackageName = 'com.velsof.sahayak_mobile';

const kCompanyName = 'Velocity Software Solutions Private Limited';
const kCompanyUrl = 'https://www.velsof.com';
const kMaintainedBy = 'Developed and maintained by ';
const kTechnicalSupport = 'Technical Support by Velocity.';

// Session
const kRefreshCookieName = 'eeoc_refresh';

// Keys of values saved on the phone
const kRefreshCookieKey = 'refreshCookie';
const kThemeKey = 'eeoc-theme';
const kIncidentKey = 'sahayak-incident';

// Network
const kRequestTimeout = Duration(seconds: 60);
const kFileTimeout = Duration(minutes: 5);

/// The server closes a connection after 5 idle seconds. A request sent at that moment is lost,
/// so the app must drop the connection first.
const kIdleConnectionTimeout = Duration(seconds: 3);
const kRetryDelays = [Duration(seconds: 1), Duration(seconds: 2)];
const kSomethingWentWrong = 'Something went wrong. Please try again.';
const kCannotReachServer =
    'Cannot reach the server. Check your connection and try again.';

// Refreshing
const kConsoleFramePoll = Duration(seconds: 30);
const kConsoleFrameEventGap = Duration(seconds: 5);
const kLiveEventGather = Duration(milliseconds: 150);
const kClockTick = Duration(seconds: 15);
const kLookupCache = Duration(seconds: 60);
const kSearchDebounce = Duration(milliseconds: 300);

// Live event stream
const kStreamReadyTimeout = Duration(seconds: 10);
const kStreamIdleTimeout = Duration(seconds: 70);
const kStreamMaxBackoff = Duration(seconds: 30);

// Lists: the only page sizes the server accepts
const kPageSizes = [10, 20, 50, 100];
const kDefaultPageSize = 20;

/// A mobile number without the country code.
const kMobileLength = 10;

const kToastDuration = Duration(seconds: 4);
const kMaxToasts = 3;
