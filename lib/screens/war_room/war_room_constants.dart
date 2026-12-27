import 'dart:math';

import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/badges.dart';

const kWarRoomPoll = Duration(seconds: 10);

/// An item acted on is hidden for this long: a poll already on its way may still bring it.
const kAttentionHide = Duration(seconds: 60);

/// Lists that scroll inside their card, and the row of district buttons.
const kPanelListHeight = 448.0;
const kDistrictButtonsHeight = 80.0;

/// Below this width the page is laid out for a phone.
const kWideScreen = 640.0;
const kTwoColumns = 768.0;

/// The two buttons of the top card fit side by side in this width.
const kButtonsSideBySide = 400.0;

/// The most they take of a wide screen; the rest is for "Opened by".
const kButtonsShare = 0.6;

/// Below the theme's sizes: notes and tags inside the cards.
const kText3xs = TextStyle(fontSize: 10, height: 1.25, letterSpacing: 0);

// Map
const kTileUrl = String.fromEnvironment(
  'MAP_TILE_URL',
  defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
);
const kMapCreditUrl = 'https://www.openstreetmap.org/copyright';
const kMapCenter = LatLng(22.5, 82.5); // India
const kMapZoom = 5.0;
const kMapMinZoom = 4.0;
const kMapMaxZoom = 12.0;
const kMapFitMaxZoom = 9.0;
const kMapFitPadding = 24.0;
const kMapHeight = 320.0;
const kMapHeightWide = 420.0;
const kMapMinHeight = 200.0;
const kMapButtonSize = 40.0;
const kLightMapKey = 'sahayak-light-map';

/// A tap this far outside a circle still selects it: the small ones are only 10 px wide.
const kDistrictTapSlop = 16.0;

const kMapZoomDuration = Duration(milliseconds: 250);
const kMapResetDuration = Duration(milliseconds: 800);
const kMapIntroDuration = Duration(milliseconds: 1500);
const kMapIntroScale = 1.18;
const kMapIntroCurve = Cubic(0.22, 1, 0.36, 1);
const kRippleDuration = Duration(milliseconds: 2700);
const kRippleCurve = Cubic(0.2, 0.6, 0.4, 1);
const kRippleRings = 3;

// The same in light and dark theme, as on the website
const kLevelColors = {
  1: Color(0xFFD97706),
  2: Color(0xFFEA580C),
  3: Color(0xFFDC2626),
};
const kUnaffectedColor = Color(0xFF94A3B8);
const kSelectedColor = Color(0xFF0F172A);
const kMapBackground = Color(0xFFDDDDDD);
const kMapCreditColor = Color(0xFF333333);
const kMapCreditLinkColor = Color(0xFF0078A8);

/// Bigger with more open tasks, in pixels at every zoom.
double districtRadius(int openTasks, {required bool affected}) =>
    affected ? min(30, 9 + (4 * sqrt(openTasks)).round()).toDouble() : 5;

/// How far a ripple of a circle with this [radius] grows.
double rippleScale(double radius) => (radius + 12 + radius / 3) / radius;

// Needs your attention
const _dangerKinds = {
  'OVERDUE_TASK',
  'SITREP_LATE',
  'HANDOVER_LATE',
  'HELP_JOB',
};
const _warningKinds = {
  'APPROVAL',
  'BROADCAST_APPROVAL',
  'SITREP_APPROVAL',
  'HELP_REQUEST',
};

Tone attentionTone(String kind, String typeLabel) {
  if (_dangerKinds.contains(kind) || typeLabel == 'Critical help request') {
    return Tone.danger;
  }
  return _warningKinds.contains(kind) ? Tone.warning : Tone.info;
}

/// The second link of an item; any other kind says "See who".
const kAttentionLinks = {
  'OVERDUE_TASK': 'Open task',
  'SITREP_LATE': 'Open SitReps',
};

const kFeedTones = {
  'Activation': Tone.danger,
  'Alert': Tone.danger,
  'Approval': Tone.warning,
  'Help request': Tone.warning,
  'People': Tone.success,
  'Meeting': Tone.info,
  'SitRep': Tone.info,
  'IRS': Tone.info,
};

const _channelLabels = {
  'IN_APP': 'SAHAYAK Notifications',
  'EMAIL': 'Email',
  'SMS': 'SMS',
  'WHATSAPP': 'WhatsApp',
  'LINK': 'Owner link',
  'CONSOLE': 'SAHAYAK app',
};

/// "IN_APP+EMAIL" as "SAHAYAK Notifications + Email".
String channelText(String channels) =>
    channels.split('+').map((c) => _channelLabels[c] ?? c).join(' + ');

// One-time codes
const kCodeLength = 6;
const kCodeMinutes = 5;
const kAuthenticatorAndroidUrl =
    'https://play.google.com/store/apps/details?id=com.google.android.apps.authenticator2';
const kAuthenticatorIosUrl =
    'https://apps.apple.com/app/google-authenticator/id388497605';

/// Pages of the website that this app does not have.
const kHelpRequestsPath = '/help-requests';
const kReportsPath = '/reports';
