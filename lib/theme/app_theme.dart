import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';

// Corner radii (Tailwind names)
const kRadiusSm = 6.0;
const kRadiusMd = 8.0;
const kRadiusLg = 10.0;
const kRadiusXl = 12.0;

// Control heights
const kControlHeight = 36.0;
const kControlHeightSm = 32.0;
const kTapSize = 48.0;

// Page frame
const kHeaderHeight = 56.0;
const kSidebarWidth = 288.0;

/// From this screen width on, side panels leave the page visible, and buttons, filters and short
/// form fields stand beside each other.
const kWideWidth = 640.0;

/// From here on the columns of a page stand side by side.
const kColumnsWidth = 768.0;
const kFormSheetWidth = 560.0;

/// A panel with less height, at normal text size, scrolls as a whole.
const kShortSheetHeight = 320.0;
const kPagePadding = EdgeInsets.symmetric(horizontal: 16, vertical: 24);

// Text sizes (Tailwind names). They carry no colour, so they take the colour around them.
// Letter spacing is set because Material would add its own.
const kText3xs = TextStyle(fontSize: 10, height: 1.25, letterSpacing: 0);
const kText2xs = TextStyle(fontSize: 11, height: 1.5, letterSpacing: 0);
const kTextXs = TextStyle(fontSize: 12, height: 16 / 12, letterSpacing: 0);
const kTextHelp = TextStyle(fontSize: 12.8, height: 1.5, letterSpacing: 0);
const kTextSm = TextStyle(fontSize: 14, height: 20 / 14, letterSpacing: 0);
const kTextBase = TextStyle(fontSize: 16, height: 24 / 16, letterSpacing: 0);
const kTextLg = TextStyle(fontSize: 18, height: 28 / 18, letterSpacing: 0);
const kText2xl = TextStyle(fontSize: 24, height: 32 / 24, letterSpacing: -0.6);

extension AppTextStyle on TextStyle {
  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);
  TextStyle get semibold => copyWith(fontWeight: FontWeight.w600);

  /// Digits of equal width: clocks, counts, dates.
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  TextStyle colored(Color color) => copyWith(color: color);
}

// Shadows. The small ones are drawn only outside the box, as in CSS: a text box has no fill.
const kShadowSm = [
  BoxShadow(
    offset: Offset(0, 1),
    blurRadius: 2,
    color: Color(0x0D000000),
    blurStyle: BlurStyle.outer,
  ),
];
const kShadow = [
  BoxShadow(
    offset: Offset(0, 1),
    blurRadius: 3,
    color: Color(0x1A000000),
    blurStyle: BlurStyle.outer,
  ),
  BoxShadow(
    offset: Offset(0, 1),
    blurRadius: 2,
    spreadRadius: -1,
    color: Color(0x1A000000),
    blurStyle: BlurStyle.outer,
  ),
];
const kShadowMd = [
  BoxShadow(
    offset: Offset(0, 4),
    blurRadius: 6,
    spreadRadius: -1,
    color: Color(0x1A000000),
  ),
  BoxShadow(
    offset: Offset(0, 2),
    blurRadius: 4,
    spreadRadius: -2,
    color: Color(0x1A000000),
  ),
];
const kShadowLg = [
  BoxShadow(
    offset: Offset(0, 10),
    blurRadius: 15,
    spreadRadius: -3,
    color: Color(0x1A000000),
  ),
  BoxShadow(
    offset: Offset(0, 4),
    blurRadius: 6,
    spreadRadius: -4,
    color: Color(0x1A000000),
  ),
];
const kShadowCard = [
  BoxShadow(offset: Offset(0, 1), blurRadius: 2, color: Color(0x0A0F172A)),
  BoxShadow(
    offset: Offset(0, 4),
    blurRadius: 12,
    spreadRadius: -2,
    color: Color(0x0F0F172A),
  ),
];

// Motion
const kSheetIn = Duration(milliseconds: 500);
const kSheetOut = Duration(milliseconds: 300);
const kDialogDuration = Duration(milliseconds: 200);
const kFast = Duration(milliseconds: 150);
const kPulse = Duration(seconds: 2);
const kSpin = Duration(seconds: 1);
const kEaseInOut = Cubic(0.4, 0, 0.2, 1);
const kOverlayColor = Color(0xCC000000);

// Maps: the same in light and dark theme, as on the website
const kMapCreditColor = Color(0xFF333333);
const kMapCreditLinkColor = Color(0xFF0078A8);
const kShadowPin = [
  BoxShadow(offset: Offset(0, 1), blurRadius: 4, color: Color(0x59000000)),
];

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
  final menuShape = RoundedRectangleBorder(
    side: BorderSide(color: c.border),
    borderRadius: BorderRadius.circular(kRadiusMd),
  );

  return ThemeData(
    brightness: brightness,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: c.background,
    splashFactory: NoSplash.splashFactory,
    highlightColor: c.muted,
    extensions: [c],
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.primary,
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.primaryForeground,
      surface: c.background,
      onSurface: c.foreground,
      error: c.destructive,
      onError: c.destructiveForeground,
      outline: c.border,
    ),
    textTheme: TextTheme(
      bodyMedium: kTextSm.colored(c.foreground),
      bodyLarge: kTextBase.colored(c.foreground),
    ),
    iconTheme: IconThemeData(size: 16, color: c.foreground),
    dividerTheme: DividerThemeData(color: c.border, space: 1, thickness: 1),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.foreground,
      selectionColor: c.primary.withValues(alpha: 0.3),
      selectionHandleColor: c.primary,
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.card),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(4),
        shape: WidgetStatePropertyAll(menuShape),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      textStyle: kTextXs.copyWith(
        color: c.primaryForeground,
        fontFamily: 'Inter',
      ),
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
    ),
  );
}
