import "package:material_ui/material_ui.dart";
import "package:flutter/services.dart";

/// The three OPPA themes (see OPPA_UI_UX_MASTER_DNA.md). Theme changes visual
/// tokens only — never functionality. Tokens are central so components stay
/// theme-agnostic.
enum OppaThemeId { pulse, sunrise, earth }

class OppaTokens {
  const OppaTokens({
    required this.id,
    required this.name,
    required this.tagline,
    required this.seed,
    required this.primary,
    required this.onPrimary,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceMuted,
    required this.border,
    required this.onSurface,
    required this.muted,
    required this.accent,
    required this.success,
    required this.warning,
    required this.danger,
    required this.gradient,
    required this.glow,
    required this.brightness,
  });

  final OppaThemeId id;
  final String name;
  final String tagline;
  final Color seed;
  final Color primary;
  final Color onPrimary;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceMuted;
  final Color border;
  final Color onSurface;
  final Color muted;
  final Color accent;
  final Color success;
  final Color warning;
  final Color danger;

  /// Primary brand gradient (buttons, balance hero, bubbles).
  final List<Color> gradient;

  /// Soft brand glow used behind the orb and on hero cards.
  final Color glow;
  final Brightness brightness;
}

const oppaTokens = <OppaThemeId, OppaTokens>{
  // Default. Deep near-black navy with violet glow — the OPPA Pulse look.
  OppaThemeId.pulse: OppaTokens(
    id: OppaThemeId.pulse,
    name: "OPPA Pulse",
    tagline: "Dark",
    seed: Color(0xFF7C3AED),
    primary: Color(0xFF7C46F5),
    onPrimary: Color(0xFFFFFFFF),
    background: Color(0xFF07060F),
    surface: Color(0xFF12101F),
    surfaceElevated: Color(0xFF1A1730),
    surfaceMuted: Color(0xFF211D3D),
    border: Color(0xFF2A2645),
    onSurface: Color(0xFFF4F2FF),
    muted: Color(0xFF9B97B8),
    accent: Color(0xFFC084FC),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    gradient: [Color(0xFFA06BFF), Color(0xFF6A3DF5)],
    glow: Color(0xFF7C3AED),
    brightness: Brightness.dark,
  ),
  // Light, warm sunrise tones.
  OppaThemeId.sunrise: OppaTokens(
    id: OppaThemeId.sunrise,
    name: "OPPA Sunrise",
    tagline: "Light",
    seed: Color(0xFFF04F86),
    primary: Color(0xFFE8487A),
    onPrimary: Color(0xFFFFFFFF),
    background: Color(0xFFFFF7F3),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFF0E8),
    surfaceMuted: Color(0xFFFBE6DD),
    border: Color(0xFFF0DDD5),
    onSurface: Color(0xFF241A2B),
    muted: Color(0xFF7A6E85),
    accent: Color(0xFFFF8A4C),
    success: Color(0xFF16A34A),
    warning: Color(0xFFD97706),
    danger: Color(0xFFDC2626),
    gradient: [Color(0xFFFF9A62), Color(0xFFF04F86)],
    glow: Color(0xFFFF7A8A),
    brightness: Brightness.light,
  ),
  // Earthy deep-green theme.
  OppaThemeId.earth: OppaTokens(
    id: OppaThemeId.earth,
    name: "OPPA Earth",
    tagline: "Green",
    seed: Color(0xFF0E9F6E),
    primary: Color(0xFF18A96F),
    onPrimary: Color(0xFFFFFFFF),
    background: Color(0xFF06140F),
    surface: Color(0xFF0C2119),
    surfaceElevated: Color(0xFF113024),
    surfaceMuted: Color(0xFF163D2E),
    border: Color(0xFF1E4434),
    onSurface: Color(0xFFEAFBF2),
    muted: Color(0xFF8FB5A2),
    accent: Color(0xFF6EE7B7),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFACC15),
    danger: Color(0xFFF87171),
    gradient: [Color(0xFF34D399), Color(0xFF0E9F6E)],
    glow: Color(0xFF10B981),
    brightness: Brightness.dark,
  ),
};

/// Theme tokens exposed to widgets (gradients, borders, muted text, glow).
class OppaThemeExt extends ThemeExtension<OppaThemeExt> {
  const OppaThemeExt({
    required this.id,
    required this.name,
    required this.tagline,
    required this.gradient,
    required this.glow,
    required this.elevated,
    required this.muted,
    required this.border,
    required this.success,
    required this.warning,
    required this.danger,
  });

  factory OppaThemeExt.fromTokens(OppaTokens t) => OppaThemeExt(
        id: t.id,
        name: t.name,
        tagline: t.tagline,
        gradient: t.gradient,
        glow: t.glow,
        elevated: t.surfaceElevated,
        muted: t.muted,
        border: t.border,
        success: t.success,
        warning: t.warning,
        danger: t.danger,
      );

  final OppaThemeId id;
  final String name;
  final String tagline;
  final List<Color> gradient;
  final Color glow;
  final Color elevated;
  final Color muted;
  final Color border;
  final Color success;
  final Color warning;
  final Color danger;

  LinearGradient get brandGradient => LinearGradient(
        colors: gradient,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  @override
  OppaThemeExt copyWith({
    List<Color>? gradient,
    Color? glow,
    Color? elevated,
    Color? muted,
    Color? border,
    Color? success,
    Color? warning,
    Color? danger,
  }) =>
      OppaThemeExt(
        id: id,
        name: name,
        tagline: tagline,
        gradient: gradient ?? this.gradient,
        glow: glow ?? this.glow,
        elevated: elevated ?? this.elevated,
        muted: muted ?? this.muted,
        border: border ?? this.border,
        success: success ?? this.success,
        warning: warning ?? this.warning,
        danger: danger ?? this.danger,
      );

  @override
  OppaThemeExt lerp(ThemeExtension<OppaThemeExt>? other, double t) {
    if (other is! OppaThemeExt) return this;
    return t < 0.5 ? this : other;
  }
}

/// Shorthand so widgets read brand tokens without repeating the lookup.
extension OppaContext on BuildContext {
  OppaThemeExt get oppa =>
      Theme.of(this).extension<OppaThemeExt>() ??
      OppaThemeExt.fromTokens(oppaTokens[OppaThemeId.pulse]!);
  OppaTokens get tokens =>
      oppaTokens[oppa.id] ?? oppaTokens[OppaThemeId.pulse]!;
}

/// Builds the Material theme from tokens (single source of truth).
ThemeData buildOppaTheme(OppaTokens t, {Brightness? brightness}) {
  final b = brightness ?? t.brightness;
  final isDark = b == Brightness.dark;
  final scheme = ColorScheme(
    brightness: b,
    primary: t.primary,
    onPrimary: t.onPrimary,
    secondary: t.accent,
    onSecondary: isDark ? const Color(0xFF0B0918) : Colors.white,
    tertiary: t.warning,
    onTertiary: const Color(0xFF1A1206),
    surface: t.surface,
    onSurface: t.onSurface,
    surfaceContainerHighest: t.surfaceMuted,
    surfaceContainerHigh: t.surfaceElevated,
    surfaceContainer: t.surface,
    error: t.danger,
    onError: isDark ? const Color(0xFF1A0A0A) : Colors.white,
    outline: t.border,
    outlineVariant: t.border,
    shadow: Colors.black,
  );

  final radius16 = BorderRadius.circular(16);
  final radius20 = BorderRadius.circular(20);

  final base = ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.background,
    splashFactory: InkSparkle.splashFactory,
    extensions: [OppaThemeExt.fromTokens(t)],
    visualDensity: VisualDensity.standard,
  );

  final text = base.textTheme.apply(
    bodyColor: t.onSurface,
    displayColor: t.onSurface,
  );

  return base.copyWith(
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(
          fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineMedium: text.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800, letterSpacing: -0.4),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.35),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.35),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: t.background,
      foregroundColor: t.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(
          color: t.onSurface, fontWeight: FontWeight.w800, fontSize: 22),
      systemOverlayStyle:
          isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      iconTheme: IconThemeData(color: t.onSurface),
      actionsIconTheme: IconThemeData(color: t.onSurface),
    ),
    cardTheme: CardThemeData(
      color: t.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius20,
        side: BorderSide(color: t.border, width: 1),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.primary,
        foregroundColor: t.onPrimary,
        disabledBackgroundColor: t.primary.withValues(alpha: 0.35),
        disabledForegroundColor: t.onPrimary.withValues(alpha: 0.7),
        minimumSize: const Size(64, 52), // 52 dp primary target
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: radius16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: t.onSurface,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        side: BorderSide(color: t.border, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: radius16),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: t.accent,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: t.onSurface,
        minimumSize: const Size(44, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: t.primary,
      foregroundColor: t.onPrimary,
      elevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surfaceElevated,
      hintStyle: TextStyle(color: t.muted),
      labelStyle: TextStyle(color: t.muted),
      floatingLabelStyle: TextStyle(color: t.accent),
      helperStyle: TextStyle(color: t.muted.withValues(alpha: 0.85)),
      errorStyle: TextStyle(color: t.danger),
      prefixIconColor: t.muted,
      suffixIconColor: t.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: radius16,
        borderSide: BorderSide(color: t.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius16,
        borderSide: BorderSide(color: t.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius16,
        borderSide: BorderSide(color: t.accent, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius16,
        borderSide: BorderSide(color: t.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius16,
        borderSide: BorderSide(color: t.danger, width: 1.6),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: t.surfaceElevated,
      selectedColor: t.primary.withValues(alpha: 0.28),
      disabledColor: t.surfaceMuted,
      labelStyle: TextStyle(
          color: t.onSurface, fontWeight: FontWeight.w600, fontSize: 13),
      secondaryLabelStyle: TextStyle(color: t.onSurface, fontSize: 13),
      side: BorderSide(color: t.border),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      showCheckmark: false,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? t.primary.withValues(alpha: 0.28)
                : t.surfaceElevated),
        foregroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? t.onSurface : t.muted),
        side: WidgetStatePropertyAll(BorderSide(color: t.border)),
        textStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        minimumSize: const WidgetStatePropertyAll(Size(64, 46)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : t.muted),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? t.primary : t.surfaceMuted),
      trackOutlineColor: WidgetStatePropertyAll(t.border),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? t.primary : t.muted),
    ),
    dividerTheme: DividerThemeData(color: t.border, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      iconColor: t.accent,
      textColor: t.onSurface,
      titleTextStyle: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      subtitleTextStyle: text.bodySmall?.copyWith(color: t.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: t.border),
      ),
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      contentTextStyle: text.bodyMedium?.copyWith(color: t.onSurface),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface,
      modalBackgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      showDragHandle: true,
      dragHandleColor: t.muted.withValues(alpha: 0.5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.surfaceMuted,
      contentTextStyle: TextStyle(color: t.onSurface, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: t.border),
      ),
      insetPadding: const EdgeInsets.all(16),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: t.accent,
      linearTrackColor: t.surfaceMuted,
      circularTrackColor: t.surfaceMuted,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: t.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: t.border),
      ),
      textStyle: TextStyle(color: t.onSurface, fontSize: 14),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: t.primary.withValues(alpha: 0.22),
      elevation: 0,
      height: 68,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? t.accent : t.muted, size: 24)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          color: s.contains(WidgetState.selected) ? t.accent : t.muted,
          fontSize: 11,
          fontWeight: FontWeight.w600)),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: t.accent,
      unselectedLabelColor: t.muted,
      indicatorColor: t.accent,
      dividerColor: Colors.transparent,
      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
      unselectedLabelStyle:
          const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
    ),
    badgeTheme: const BadgeThemeData(
      backgroundColor: Color(0xFFF0478F),
      textColor: Colors.white,
      smallSize: 8,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: t.surfaceElevated,
      surfaceTintColor: Colors.transparent,
    ),
  );
}
