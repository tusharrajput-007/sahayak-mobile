import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

const kLoginTagline = 'Disaster response, coordinated';
const kMapCredit = 'Map © OpenStreetMap contributors';
const kMapCreditUrl = 'https://www.openstreetmap.org/copyright';

const kLoginContentWidth = 384.0;
const kLoginSidePadding = 16.0;
const kLoginCardPadding = 20.0;
const kMapCreditRadius = 4.0;

// Map motion, as in the website's LoginPage.tsx and tailwind.config.ts
const kLoginMapImage = AssetImage('assets/images/login-map-assam.webp');
const kMapIntro = Duration(milliseconds: 2200);
const kMapIntroCurve = Cubic(0.33, 1, 0.68, 1);
const kMapIntroScale = 1.4;
const kMapDrift = Duration(seconds: 28); // one way
const kMapDriftStart = 6 / 28; // it opens 6 seconds into the first way
const kMapDriftOffset = Offset(-240, -100);
const kMapDriftScale = 1.08;

/// How far the map reaches past each edge, so that the drift never uncovers one.
const kMapOverhang = EdgeInsets.fromLTRB(40, 40, 280, 140);

// Colours of the map panel (Tailwind names)
const kBlue50 = Color(0xFFEFF6FF);
const kBlue100 = Color(0xFFDBEAFE);
const kBlue800 = Color(0xFF1E40AF);
const kBlue950 = Color(0xFF172554);
const kPanelText = Color(0xFFFFFFFF);
const kPanelBrandFill = Color(0x26FFFFFF); // white at 15%
const kPanelBrandRing = Color(0x4DFFFFFF); // white at 30%
const kPanelTextShadow = [
  Shadow(offset: Offset(0, 1), blurRadius: 12, color: Color(0x80020617)),
];

// Texts on the map panel
final kPanelBrandStyle = kTextLg.semibold
    .colored(kPanelText)
    .copyWith(letterSpacing: -0.45);
const kPanelTitleStyle = TextStyle(
  fontSize: 30, // the website's 36 would break into three lines
  height: 1.25,
  letterSpacing: -0.75,
  fontWeight: FontWeight.w600,
  color: kPanelText,
  shadows: kPanelTextShadow,
);

// Washes over the map, from the bottom one to the top one
const _tintLight = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color(0x661D4ED8), // blue-700 at 40%
    Color(0x731E40AF), // blue-800 at 45%
    Color(0x8C1E1B4B), // indigo-950 at 55%
  ],
);
const _tintDark = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color(0x801E3A8A), // blue-900 at 50%
    Color(0x8C0F172A), // slate-900 at 55%
    Color(0xA61E1B4B), // indigo-950 at 65%
  ],
);
const _washLeft = LinearGradient(
  stops: [0, 0.55, 1],
  colors: [
    Color(0xD9172554), // blue-950 at 85%
    Color(0xA6172554), // blue-950 at 65%
    Color(0x00172554),
  ],
);
const _washBottom = LinearGradient(
  begin: Alignment.bottomCenter,
  end: Alignment.topCenter,
  stops: [0, 0.25],
  colors: [Color(0x99172554), Color(0x00172554)], // blue-950 from 60% to 0%
);
const kMapWashesLight = [_tintLight, _washLeft, _washBottom];
const kMapWashesDark = [_tintDark, _washLeft, _washBottom];
