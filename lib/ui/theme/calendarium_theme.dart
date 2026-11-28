import 'package:material_ui/material_ui.dart';

import '../../core/calendarium_core.dart';

abstract final class CalendariumSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class CalendariumRadii {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 9999;
}

abstract final class CalendariumMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration standard = Duration(milliseconds: 180);
  static const Duration sheet = Duration(milliseconds: 240);
  static const Duration reduced = Duration(milliseconds: 100);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve sheetCurve = Curves.easeOutQuart;

  static const SpringDescription checkboxSpring = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 28,
  );

  static Duration resolve(BuildContext context, Duration normal) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return reduced;
    }
    return normal;
  }
}

final class CategoryColorPair {
  const CategoryColorPair({
    required this.foreground,
    required this.background,
  });

  final Color foreground;
  final Color background;
}

@immutable
final class CalendariumColors extends ThemeExtension<CalendariumColors> {
  const CalendariumColors({
    required this.brightness,
    required this.primary,
    required this.primaryPressed,
    required this.onPrimary,
    required this.bg,
    required this.surface,
    required this.surfaceElevated,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.border,
    required this.holiday,
    required this.holidayBg,
    required this.optionalPoint,
    required this.optionalPointBg,
    required this.commemorative,
    required this.commemorativeBg,
    required this.tokenCoral,
    required this.tokenAmber,
    required this.tokenSage,
    required this.tokenSky,
    required this.tokenIndigo,
    required this.tokenPlum,
    required this.tokenSlate,
    required this.statusSuccess,
    required this.statusWarning,
    required this.statusError,
    required this.scrim,
    required this.fabShadow,
  });

  static const CalendariumColors light = CalendariumColors(
    brightness: Brightness.light,
    primary: Color(0xFF0B6E8A),
    primaryPressed: Color(0xFF08576E),
    onPrimary: Color(0xFFFFFFFF),
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFF3F5F8),
    surfaceElevated: Color(0xFFE8EDF3),
    ink: Color(0xFF14181F),
    muted: Color(0xFF596375),
    faint: Color(0xFF8B95A7),
    border: Color(0xFFE4E8EE),
    holiday: Color(0xFFD9383E),
    holidayBg: Color(0xFFFFF1F1),
    optionalPoint: Color(0xFFB4690E),
    optionalPointBg: Color(0xFFFFF8EB),
    commemorative: Color(0xFF1E7A56),
    commemorativeBg: Color(0xFFEDF8F3),
    tokenCoral: Color(0xFFE5484D),
    tokenAmber: Color(0xFFD98212),
    tokenSage: Color(0xFF238A5E),
    tokenSky: Color(0xFF0B6E8A),
    tokenIndigo: Color(0xFF4A56C8),
    tokenPlum: Color(0xFF8E44B8),
    tokenSlate: Color(0xFF596375),
    statusSuccess: Color(0xFF1E7A56),
    statusWarning: Color(0xFFB4690E),
    statusError: Color(0xFFC92A2A),
    scrim: Color(0x520E1116),
    fabShadow: Color(0x2E0B6E8A),
  );

  static const CalendariumColors dark = CalendariumColors(
    brightness: Brightness.dark,
    primary: Color(0xFF38A3C2),
    primaryPressed: Color(0xFF54B5D1),
    onPrimary: Color(0xFF081318),
    bg: Color(0xFF111317),
    surface: Color(0xFF1A1E24),
    surfaceElevated: Color(0xFF232931),
    ink: Color(0xFFF4F6F8),
    muted: Color(0xFF9AA6B8),
    faint: Color(0xFF667285),
    border: Color(0xFF262D37),
    holiday: Color(0xFFF87171),
    holidayBg: Color(0xFF2B1719),
    optionalPoint: Color(0xFFF5B041),
    optionalPointBg: Color(0xFF2B2214),
    commemorative: Color(0xFF4ADE80),
    commemorativeBg: Color(0xFF13291E),
    tokenCoral: Color(0xFFF87171),
    tokenAmber: Color(0xFFFBBF24),
    tokenSage: Color(0xFF34D399),
    tokenSky: Color(0xFF38BDF8),
    tokenIndigo: Color(0xFF818CF8),
    tokenPlum: Color(0xFFC084FC),
    tokenSlate: Color(0xFF94A3B8),
    statusSuccess: Color(0xFF34D399),
    statusWarning: Color(0xFFFBBF24),
    statusError: Color(0xFFF87171),
    scrim: Color(0x80000000),
    fabShadow: Color(0x66000000),
  );

  final Brightness brightness;
  final Color primary;
  final Color primaryPressed;
  final Color onPrimary;
  final Color bg;
  final Color surface;
  final Color surfaceElevated;
  final Color ink;
  final Color muted;
  final Color faint;
  final Color border;
  final Color holiday;
  final Color holidayBg;
  final Color optionalPoint;
  final Color optionalPointBg;
  final Color commemorative;
  final Color commemorativeBg;
  final Color tokenCoral;
  final Color tokenAmber;
  final Color tokenSage;
  final Color tokenSky;
  final Color tokenIndigo;
  final Color tokenPlum;
  final Color tokenSlate;
  final Color statusSuccess;
  final Color statusWarning;
  final Color statusError;
  final Color scrim;
  final Color fabShadow;

  Color colorForToken(ReminderColorToken token) {
    return switch (token) {
      ReminderColorToken.coral => tokenCoral,
      ReminderColorToken.amber => tokenAmber,
      ReminderColorToken.sage => tokenSage,
      ReminderColorToken.sky => tokenSky,
      ReminderColorToken.indigo => tokenIndigo,
      ReminderColorToken.plum => tokenPlum,
      ReminderColorToken.slate => tokenSlate,
    };
  }

  CategoryColorPair colorsForCategory(AutoDateCategory category) {
    return switch (category) {
      AutoDateCategory.nationalHoliday => CategoryColorPair(
          foreground: holiday,
          background: holidayBg,
        ),
      AutoDateCategory.optionalPoint => CategoryColorPair(
          foreground: optionalPoint,
          background: optionalPointBg,
        ),
      AutoDateCategory.commemorative => CategoryColorPair(
          foreground: commemorative,
          background: commemorativeBg,
        ),
    };
  }

  Color heatmapFill(int reminderCount) {
    if (reminderCount <= 0) return Colors.transparent;
    final isDark = brightness == Brightness.dark;
    final double opacity;
    if (reminderCount == 1) {
      opacity = isDark ? 0.11 : 0.06;
    } else if (reminderCount == 2) {
      opacity = isDark ? 0.18 : 0.11;
    } else {
      opacity = isDark ? 0.26 : 0.17;
    }
    return primary.withValues(alpha: opacity);
  }

  @override
  CalendariumColors copyWith({
    Brightness? brightness,
    Color? primary,
    Color? primaryPressed,
    Color? onPrimary,
    Color? bg,
    Color? surface,
    Color? surfaceElevated,
    Color? ink,
    Color? muted,
    Color? faint,
    Color? border,
    Color? holiday,
    Color? holidayBg,
    Color? optionalPoint,
    Color? optionalPointBg,
    Color? commemorative,
    Color? commemorativeBg,
    Color? tokenCoral,
    Color? tokenAmber,
    Color? tokenSage,
    Color? tokenSky,
    Color? tokenIndigo,
    Color? tokenPlum,
    Color? tokenSlate,
    Color? statusSuccess,
    Color? statusWarning,
    Color? statusError,
    Color? scrim,
    Color? fabShadow,
  }) {
    return CalendariumColors(
      brightness: brightness ?? this.brightness,
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      onPrimary: onPrimary ?? this.onPrimary,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      border: border ?? this.border,
      holiday: holiday ?? this.holiday,
      holidayBg: holidayBg ?? this.holidayBg,
      optionalPoint: optionalPoint ?? this.optionalPoint,
      optionalPointBg: optionalPointBg ?? this.optionalPointBg,
      commemorative: commemorative ?? this.commemorative,
      commemorativeBg: commemorativeBg ?? this.commemorativeBg,
      tokenCoral: tokenCoral ?? this.tokenCoral,
      tokenAmber: tokenAmber ?? this.tokenAmber,
      tokenSage: tokenSage ?? this.tokenSage,
      tokenSky: tokenSky ?? this.tokenSky,
      tokenIndigo: tokenIndigo ?? this.tokenIndigo,
      tokenPlum: tokenPlum ?? this.tokenPlum,
      tokenSlate: tokenSlate ?? this.tokenSlate,
      statusSuccess: statusSuccess ?? this.statusSuccess,
      statusWarning: statusWarning ?? this.statusWarning,
      statusError: statusError ?? this.statusError,
      scrim: scrim ?? this.scrim,
      fabShadow: fabShadow ?? this.fabShadow,
    );
  }

  @override
  CalendariumColors lerp(ThemeExtension<CalendariumColors>? other, double t) {
    if (other is! CalendariumColors) return this;
    return CalendariumColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryPressed:
          Color.lerp(primaryPressed, other.primaryPressed, t) ?? primaryPressed,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t) ?? onPrimary,
      bg: Color.lerp(bg, other.bg, t) ?? bg,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t) ??
          surfaceElevated,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      muted: Color.lerp(muted, other.muted, t) ?? muted,
      faint: Color.lerp(faint, other.faint, t) ?? faint,
      border: Color.lerp(border, other.border, t) ?? border,
      holiday: Color.lerp(holiday, other.holiday, t) ?? holiday,
      holidayBg: Color.lerp(holidayBg, other.holidayBg, t) ?? holidayBg,
      optionalPoint:
          Color.lerp(optionalPoint, other.optionalPoint, t) ?? optionalPoint,
      optionalPointBg: Color.lerp(optionalPointBg, other.optionalPointBg, t) ??
          optionalPointBg,
      commemorative:
          Color.lerp(commemorative, other.commemorative, t) ?? commemorative,
      commemorativeBg: Color.lerp(commemorativeBg, other.commemorativeBg, t) ??
          commemorativeBg,
      tokenCoral: Color.lerp(tokenCoral, other.tokenCoral, t) ?? tokenCoral,
      tokenAmber: Color.lerp(tokenAmber, other.tokenAmber, t) ?? tokenAmber,
      tokenSage: Color.lerp(tokenSage, other.tokenSage, t) ?? tokenSage,
      tokenSky: Color.lerp(tokenSky, other.tokenSky, t) ?? tokenSky,
      tokenIndigo: Color.lerp(tokenIndigo, other.tokenIndigo, t) ?? tokenIndigo,
      tokenPlum: Color.lerp(tokenPlum, other.tokenPlum, t) ?? tokenPlum,
      tokenSlate: Color.lerp(tokenSlate, other.tokenSlate, t) ?? tokenSlate,
      statusSuccess:
          Color.lerp(statusSuccess, other.statusSuccess, t) ?? statusSuccess,
      statusWarning:
          Color.lerp(statusWarning, other.statusWarning, t) ?? statusWarning,
      statusError: Color.lerp(statusError, other.statusError, t) ?? statusError,
      scrim: Color.lerp(scrim, other.scrim, t) ?? scrim,
      fabShadow: Color.lerp(fabShadow, other.fabShadow, t) ?? fabShadow,
    );
  }
}

extension CalendariumThemeContext on BuildContext {
  CalendariumColors get colors {
    return Theme.of(this).extension<CalendariumColors>() ??
        CalendariumColors.light;
  }
}

abstract final class CalendariumTypography {
  static const String fontFamily = 'AlbertSans';
  static const List<FontFeature> tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle display(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.7,
        color: color,
      );

  static TextStyle headline(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.44,
        color: color,
      );

  static TextStyle title(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: -0.16,
        color: color,
      );

  static TextStyle bodyMedium(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.4,
        letterSpacing: -0.08,
        color: color,
      );

  static TextStyle body(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: color,
      );

  static TextStyle label(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: color,
      );

  static TextStyle caption(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.35,
        letterSpacing: 0.06,
        color: color,
      );

  static TextStyle dayNumber(Color color,
          {FontWeight weight = FontWeight.w600}) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: weight,
        height: 1.0,
        color: color,
        fontFeatures: tabular,
      );
}

abstract final class CalendariumTheme {
  static ThemeData light() => _build(CalendariumColors.light);
  static ThemeData dark() => _build(CalendariumColors.dark);

  static ThemeData _build(CalendariumColors c) {
    final isDark = c.brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: c.brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.primary,
      onSecondary: c.onPrimary,
      error: c.statusError,
      onError: c.onPrimary,
      surface: c.bg,
      onSurface: c.ink,
      surfaceContainerHighest: c.surface,
      outline: c.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: c.brightness,
      fontFamily: CalendariumTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.bg,
      splashFactory: NoSplash.splashFactory,
      highlightColor: c.surfaceElevated.withValues(alpha: 0.55),
      dividerColor: c.border,
      extensions: <ThemeExtension<dynamic>>[c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: CalendariumTypography.headline(c.ink),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CalendariumRadii.lg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: CalendariumTypography.body(c.faint),
        errorStyle: CalendariumTypography.caption(c.statusError),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CalendariumRadii.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CalendariumRadii.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CalendariumRadii.md),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CalendariumRadii.md),
          borderSide: BorderSide(color: c.statusError, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CalendariumRadii.md),
          borderSide: BorderSide(color: c.statusError, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? c.surfaceElevated : c.ink,
        contentTextStyle: CalendariumTypography.body(
          isDark ? c.ink : c.bg,
        ),
        actionTextColor: c.primary,
        behavior: SnackBarBehavior.floating,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CalendariumRadii.md),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: c.scrim,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(CalendariumRadii.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CalendariumRadii.lg),
          side: BorderSide(color: c.border),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return c.onPrimary;
          return c.muted;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return c.primary;
          return c.surfaceElevated;
        }),
        trackOutlineColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
      ),
      textTheme: TextTheme(
        displaySmall: CalendariumTypography.display(c.ink),
        headlineSmall: CalendariumTypography.headline(c.ink),
        titleMedium: CalendariumTypography.title(c.ink),
        bodyLarge: CalendariumTypography.body(c.ink),
        bodyMedium: CalendariumTypography.bodyMedium(c.ink),
        labelLarge: CalendariumTypography.label(c.ink),
        bodySmall: CalendariumTypography.caption(c.muted),
      ),
    );
  }
}
