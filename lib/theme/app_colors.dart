import 'package:material_ui/material_ui.dart';

/// The colours of the website (apps/web/src/index.css), under the same names.
/// Use them as `context.colors.mutedForeground`.
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color foreground;
  final Color card; // also popovers and menus
  final Color primary; // also the focus ring
  final Color primaryForeground;
  final Color muted; // also "secondary" and "accent"
  final Color mutedForeground;
  final Color accentForeground;
  final Color destructive;
  final Color destructiveForeground;
  final Color destructiveSoft;
  final Color destructiveSoftForeground;
  final Color success;
  final Color successForeground;
  final Color successSoft;
  final Color successSoftForeground;
  final Color warning;
  final Color warningForeground;
  final Color warningSoft;
  final Color warningSoftForeground;
  final Color border;
  final Color input;
  final Color sidebar;
  final Color sidebarForeground;
  final Color sidebarAccent;
  final Color infoSoft;

  const AppColors({
    required this.background,
    required this.foreground,
    required this.card,
    required this.primary,
    required this.primaryForeground,
    required this.muted,
    required this.mutedForeground,
    required this.accentForeground,
    required this.destructive,
    required this.destructiveForeground,
    required this.destructiveSoft,
    required this.destructiveSoftForeground,
    required this.success,
    required this.successForeground,
    required this.successSoft,
    required this.successSoftForeground,
    required this.warning,
    required this.warningForeground,
    required this.warningSoft,
    required this.warningSoftForeground,
    required this.border,
    required this.input,
    required this.sidebar,
    required this.sidebarForeground,
    required this.sidebarAccent,
    required this.infoSoft,
  });

  static const light = AppColors(
    background: Color(0xFFFFFFFF),
    foreground: Color(0xFF020817),
    card: Color(0xFFFFFFFF),
    primary: Color(0xFF2563EB),
    primaryForeground: Color(0xFFF8FAFC),
    muted: Color(0xFFF1F5F9),
    mutedForeground: Color(0xFF5E6D82),
    accentForeground: Color(0xFF0F172A),
    destructive: Color(0xFFDC2626),
    destructiveForeground: Color(0xFFFFFFFF),
    destructiveSoft: Color(0xFFFEF1F1),
    destructiveSoftForeground: Color(0xFFBA1C1C),
    success: Color(0xFF157F3C),
    successForeground: Color(0xFFFFFFFF),
    successSoft: Color(0xFFF2FDF5),
    successSoftForeground: Color(0xFF137638),
    warning: Color(0xFFF59F0A),
    warningForeground: Color(0xFF412006),
    warningSoft: Color(0xFFFFFBEB),
    warningSoftForeground: Color(0xFFAA4F09),
    border: Color(0xFFE2E8F0),
    input: Color(0xFFD7DFEA),
    sidebar: Color(0xFFF8FAFC),
    sidebarForeground: Color(0xFF0F172A),
    sidebarAccent: Color(0xFFE7ECF3),
    infoSoft: Color(0x1A2563EB), // primary at 10%
  );

  static const dark = AppColors(
    background: Color(0xFF020817),
    foreground: Color(0xFFF8FAFC),
    card: Color(0xFF050D1E),
    primary: Color(0xFF3B82F6),
    primaryForeground: Color(0xFF0F172A),
    muted: Color(0xFF1E293B),
    mutedForeground: Color(0xFF9DABBE),
    accentForeground: Color(0xFFF8FAFC),
    destructive: Color(0xFFEF4444),
    destructiveForeground: Color(0xFF0F172A),
    destructiveSoft: Color(0xFF3E0E0E),
    destructiveSoftForeground: Color(0xFFF98585),
    success: Color(0xFF4ADE80),
    successForeground: Color(0xFF0A2916),
    successSoft: Color(0xFF0B321A),
    successSoftForeground: Color(0xFF5BE18C),
    warning: Color(0xFFFBBD23),
    warningForeground: Color(0xFF412006),
    warningSoft: Color(0xFF35220D),
    warningSoftForeground: Color(0xFFFBC641),
    border: Color(0xFF1E293B),
    input: Color(0xFF26344A),
    sidebar: Color(0xFF050D1E),
    sidebarForeground: Color(0xFFF1F5F9),
    sidebarAccent: Color(0xFF1E293B),
    infoSoft: Color(0x263B82F6), // primary at 15%
  );

  @override
  AppColors copyWith() => this;

  // The website switches theme at once, so there is nothing to blend
  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : other ?? this;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
