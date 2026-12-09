import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// =============================================================================
// SIAM Mobile - Design System
//
// Palette biru akademik dengan token tetap (bukan turunan default), tipografi
// berjenjang, dan theming komponen yang konsisten. Layar cukup memakai
// Theme.of(context).colorScheme + konstanta di kelas [SIAM].
// =============================================================================

/// Token inti - pakai ini, jangan hardcode angka warna di layar.
class SIAM {
  SIAM._();

  static const navy = Color(0xFF14325E); // panel header & login
  static const navySoft = Color(0xFF1D4377);
  static const ink = Color(0xFF182437); // teks utama
  static const inkSub = Color(0xFF5D6B80); // teks sekunder
  static const inkFaint = Color(0xFF93A0B4); // teks thirds / placeholder
  static const bg = Color(0xFFF4F6FA); // latar scaffold
  static const tile = Color(0xFFF1F4F9); // latar tile / ikon netral
  static const line = Color(0xFFE4E9F1); // border & divider lembut

  static const success = Color(0xFF17795A);
  static const successSoft = Color(0xFFE0F1E9);
  static const warning = Color(0xFF946200);
  static const warningSoft = Color(0xFFFAF0D8);
  static const danger = Color(0xFFBC3B2E);
  static const dangerSoft = Color(0xFFFAE7E3);
  static const info = Color(0xFF2C6BB2);
  static const infoSoft = Color(0xFFE3EDFA);
  static const violet = Color(0xFF6D4FC2); // aksen mode dosen
  static const violetSoft = Color(0xFFEEE9FA);

  /// Bar progres netral (track).
  static const track = Color(0xFFE9EEF5);
}

/// Tema SIAM Mobile - Material 3,birik akademik, tampilan "app produksi".
ThemeData buildAppTheme() {
  final base = ColorScheme.fromSeed(seedColor: const Color(0xFF1D4E9E));
  final scheme = base.copyWith(
    primary: const Color(0xFF1D4E9E),
    onPrimary: Colors.white,
    primaryContainer: SIAM.infoSoft,
    onPrimaryContainer: const Color(0xFF12325F),
    secondary: SIAM.success,
    onSecondary: Colors.white,
    secondaryContainer: SIAM.successSoft,
    onSecondaryContainer: const Color(0xFF0C4A36),
    tertiary: SIAM.warning,
    onTertiary: Colors.white,
    tertiaryContainer: SIAM.warningSoft,
    onTertiaryContainer: const Color(0xFF57400A),
    error: SIAM.danger,
    onError: Colors.white,
    errorContainer: SIAM.dangerSoft,
    onErrorContainer: const Color(0xFF77281E),
    surface: Colors.white,
    onSurface: SIAM.ink,
    surfaceContainerHighest: const Color(0xFFEDF1F7),
    outline: const Color(0xFF8B99AE),
    outlineVariant: SIAM.line,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: SIAM.bg,

    // ---- Tipografi berjenjang ------------------------------------------
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: SIAM.ink,
          height: 1.2),
      headlineSmall: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: SIAM.ink,
          height: 1.25),
      titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: SIAM.ink),
      titleMedium: TextStyle(
          fontSize: 15.5, fontWeight: FontWeight.w700, color: SIAM.ink),
      titleSmall: TextStyle(
          fontSize: 13.5, fontWeight: FontWeight.w600, color: SIAM.inkSub),
      bodyLarge: TextStyle(fontSize: 15, color: SIAM.ink, height: 1.45),
      bodyMedium: TextStyle(fontSize: 14, color: SIAM.ink, height: 1.45),
      bodySmall: TextStyle(fontSize: 12.5, color: SIAM.inkSub, height: 1.4),
      labelLarge: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w600, color: SIAM.ink),
      labelMedium: TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, color: SIAM.inkSub),
      labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
          color: SIAM.inkSub),
    ),

    // ---- AppBar menyatu dengan latar (seamless) -------------------------
    appBarTheme: AppBarTheme(
      backgroundColor: SIAM.bg,
      foregroundColor: SIAM.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: const TextStyle(
          fontSize: 16.5, fontWeight: FontWeight.w800, color: SIAM.ink),
      iconTheme: const IconThemeData(color: SIAM.ink, size: 22),
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),

    // ---- Kartu: datar, border halus, radius 16 --------------------------
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SIAM.line),
      ),
    ),

    // ---- Input terisi (filled), fokus baru terlihat border --------------
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SIAM.tile,
      hintStyle: const TextStyle(color: SIAM.inkFaint, fontSize: 13.5),
      labelStyle: const TextStyle(color: SIAM.inkSub, fontSize: 13.5),
      errorStyle: const TextStyle(fontSize: 11.5, color: SIAM.danger),
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SIAM.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SIAM.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SIAM.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SIAM.danger, width: 1.5),
      ),
    ),

    // ---- Tombol ----------------------------------------------------------
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFB9C6DA),
        disabledForegroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        textStyle: const TextStyle(
            fontWeight: FontWeight.w700, fontSize: 14.5, letterSpacing: 0.1),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(46),
        foregroundColor: scheme.primary,
        side: const BorderSide(color: Color(0xFFC9D4E4)),
        textStyle:
        const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
    ),

    // ---- Navigasi bawah ---------------------------------------------------
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      indicatorColor: SIAM.infoSoft,
      elevation: 0,
      height: 66,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
          fontSize: 11,
          fontWeight:
          states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? const Color(0xFF12325F)
              : SIAM.inkSub,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
          size: 23,
          color: states.contains(WidgetState.selected)
              ? const Color(0xFF12325F)
              : SIAM.inkSub,
        ),
      ),
    ),

    // ---- Tab ----------------------------------------------------------------
    tabBarTheme: TabBarThemeData(
      labelColor: SIAM.ink,
      unselectedLabelColor: SIAM.inkFaint,
      indicatorColor: scheme.primary,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerHeight: 0,
      labelStyle:
      const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
      unselectedLabelStyle:
      const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
      overlayColor: WidgetStateProperty.all(Colors.transparent),
    ),

    // ---- Chip / Dialog / Bottom sheet / SnackBar ---------------------------
    chipTheme: ChipThemeData(
      side: BorderSide.none,
      backgroundColor: SIAM.tile,
      labelStyle: const TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, color: SIAM.ink),
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: const TextStyle(
          fontSize: 17, fontWeight: FontWeight.w800, color: SIAM.ink),
      contentTextStyle: const TextStyle(
          fontSize: 13.5, color: SIAM.inkSub, height: 1.45),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      showDragHandle: true,
      dragHandleColor: SIAM.line,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1D2A3D),
      contentTextStyle: const TextStyle(
          fontSize: 13.5, fontWeight: FontWeight.w500, color: Colors.white),
      actionTextColor: const Color(0xFF9CC0F4),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),

    // ---- Detail kecil -------------------------------------------------------
    dividerTheme:
    const DividerThemeData(color: SIAM.line, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: SIAM.track,
      linearMinHeight: 6,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: SIAM.inkSub,
      titleTextStyle: const TextStyle(
          fontSize: 14, fontWeight: FontWeight.w600, color: SIAM.ink),
      subtitleTextStyle:
      const TextStyle(fontSize: 12.5, color: SIAM.inkSub, height: 1.35),
      horizontalTitleGap: 12,
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      backgroundColor: Colors.white,
      collapsedBackgroundColor: Colors.white,
      iconColor: SIAM.ink,
      collapsedIconColor: SIAM.inkSub,
      tilePadding: EdgeInsets.symmetric(horizontal: 16),
      shape: Border(),
      collapsedShape: Border(),
    ),
  );
}

/// Warna avatar dari hue (stabil per pengguna) - nada diredam agar tidak
/// norak di samping palet utama.
Color avatarColor(int hue) =>
    HSLColor.fromAHSL(1, hue.toDouble(), 0.42, 0.38).toColor();
Color avatarBg(int hue) =>
    HSLColor.fromAHSL(1, hue.toDouble(), 0.45, 0.93).toColor();

/// Warna chip status kartu real-time / status umum.
Color chipColorFor(String status) => switch (status) {
  'Berlangsung' => SIAM.success,
  'Hari ini' => const Color(0xFF1D4E9E),
  'Hari ini.' => const Color(0xFF1D4E9E),
  _ => const Color(0xFF64748B),
};
