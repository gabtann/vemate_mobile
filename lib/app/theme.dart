import 'package:flutter/material.dart';

/// ============================================================
/// VEMATE COLORS
/// ============================================================

class VemateColors {
  VemateColors._();

  // Brand colors
  static const Color deepPurple = Color(0xFF321C5E);
  static const Color mediumPurple = Color(0xFF9C80D4);
  static const Color lightPurple = Color(0xFFCFC6E4);
  static const Color paleLavender = Color(0xFFEBE5F1);
  static const Color warmOffWhite = Color(0xFFFFFFEE);
  static const Color brandOrange = Color(0xFFFFA003);

  // Additional text color
  static const Color mutedPurple = Color(0xFF503A7D);

  // Semantic colors
  static const Color success = Color(0xFF2E6B46);
  static const Color successBackground = Color(0xFFE3F2E8);

  static const Color error = Color(0xFF9B2C2C);
  static const Color errorBackground = Color(0xFFF8E5E5);
}

/// ============================================================
/// VEMATE TYPOGRAPHY
/// ============================================================

class VemateFonts {
  VemateFonts._();

  static const String logo = 'MuseoModerno';
  static const String heading = 'ClashDisplay';
  static const String tagline = 'ReenieBeanie';
  static const String body = 'Poppins';
}

class VemateTextStyles {
  VemateTextStyles._();

  /// Logo wordmark: vemate
  static const TextStyle logoWordmark = TextStyle(
    fontFamily: VemateFonts.logo,
    fontSize: 24,
    fontWeight: FontWeight.w400,
    height: 1.1667,
    letterSpacing: -0.5,
    color: VemateColors.deepPurple,
  );

  /// Main display heading
  static const TextStyle displayLarge = TextStyle(
    fontFamily: VemateFonts.heading,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.1765,
    letterSpacing: -0.5,
    color: VemateColors.deepPurple,
  );

  /// Mobile display heading
  static const TextStyle displayLargeMobile = TextStyle(
    fontFamily: VemateFonts.heading,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2143,
    letterSpacing: -0.4,
    color: VemateColors.deepPurple,
  );

  /// Section heading
  static const TextStyle headlineMedium = TextStyle(
    fontFamily: VemateFonts.heading,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.2727,
    letterSpacing: -0.25,
    color: VemateColors.deepPurple,
  );

  /// Handwritten tagline
  static const TextStyle taglineScript = TextStyle(
    fontFamily: VemateFonts.tagline,
    fontSize: 22,
    fontWeight: FontWeight.w400,
    height: 1.0909,
    color: VemateColors.mediumPurple,
  );

  /// Card title and section title
  static const TextStyle titleMedium = TextStyle(
    fontFamily: VemateFonts.body,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.375,
    color: VemateColors.deepPurple,
  );

  static const TextStyle titleSmall = TextStyle(
    fontFamily: VemateFonts.body,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4286,
    color: VemateColors.deepPurple,
  );

  /// Main paragraph
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: VemateFonts.body,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: VemateColors.deepPurple,
  );

  /// Supporting text
  static const TextStyle bodySmall = TextStyle(
    fontFamily: VemateFonts.body,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: VemateColors.mutedPurple,
  );

  /// Primary button label
  static const TextStyle labelLarge = TextStyle(
    fontFamily: VemateFonts.body,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.3333,
    color: VemateColors.deepPurple,
  );

  /// Small labels and badges
  static const TextStyle labelSmall = TextStyle(
    fontFamily: VemateFonts.body,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.3333,
    letterSpacing: 0.1,
    color: VemateColors.deepPurple,
  );
}

/// ============================================================
/// VEMATE SPACING
/// ============================================================

class VemateSpacing {
  VemateSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  static const double pageHorizontal = 20;
}

/// ============================================================
/// VEMATE BORDER RADIUS
/// ============================================================

class VemateRadius {
  VemateRadius._();

  static const double sm = 8;
  static const double input = 14;
  static const double card = 20;
  static const double xl = 28;
  static const double full = 9999;
}

/// ============================================================
/// VEMATE SHADOWS
/// ============================================================

class VemateShadows {
  VemateShadows._();

  static const BoxShadow card = BoxShadow(
    color: Color(0x14321C5E),
    blurRadius: 24,
    spreadRadius: -4,
    offset: Offset(0, 8),
  );

  static const BoxShadow prominentCard = BoxShadow(
    color: Color(0x24321C5E),
    blurRadius: 32,
    spreadRadius: -6,
    offset: Offset(0, 12),
  );
}

/// ============================================================
/// VEMATE THEME
/// ============================================================

ThemeData buildAppTheme() {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: VemateColors.deepPurple,
        brightness: Brightness.light,
      ).copyWith(
        primary: VemateColors.deepPurple,
        onPrimary: VemateColors.warmOffWhite,
        secondary: VemateColors.brandOrange,
        onSecondary: VemateColors.deepPurple,
        surface: VemateColors.paleLavender,
        onSurface: VemateColors.deepPurple,
        error: VemateColors.error,
        onError: VemateColors.warmOffWhite,
        outline: VemateColors.lightPurple,
      );

  const cardRadius = BorderRadius.all(Radius.circular(VemateRadius.card));

  const inputRadius = BorderRadius.all(Radius.circular(VemateRadius.input));

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,

    // Global typography
    fontFamily: VemateFonts.body,

    // Color scheme
    colorScheme: colorScheme,

    primaryColor: VemateColors.deepPurple,
    scaffoldBackgroundColor: VemateColors.paleLavender,
    cardColor: VemateColors.warmOffWhite,
    dividerColor: VemateColors.lightPurple,

    // Text theme
    textTheme: const TextTheme(
      displayLarge: VemateTextStyles.displayLarge,
      displayMedium: VemateTextStyles.displayLargeMobile,
      displaySmall: VemateTextStyles.displayLargeMobile,

      headlineLarge: VemateTextStyles.displayLargeMobile,
      headlineMedium: VemateTextStyles.headlineMedium,
      headlineSmall: VemateTextStyles.headlineMedium,

      titleLarge: VemateTextStyles.titleMedium,
      titleMedium: VemateTextStyles.titleMedium,
      titleSmall: VemateTextStyles.titleSmall,

      bodyLarge: VemateTextStyles.bodyMedium,
      bodyMedium: VemateTextStyles.bodyMedium,
      bodySmall: VemateTextStyles.bodySmall,

      labelLarge: VemateTextStyles.labelLarge,
      labelMedium: VemateTextStyles.labelSmall,
      labelSmall: VemateTextStyles.labelSmall,
    ),

    // App bar
    appBarTheme: AppBarTheme(
      backgroundColor: VemateColors.deepPurple,
      foregroundColor: VemateColors.warmOffWhite,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: VemateTextStyles.headlineMedium.copyWith(
        color: VemateColors.warmOffWhite,
      ),
      iconTheme: const IconThemeData(
        color: VemateColors.warmOffWhite,
        size: 24,
      ),
    ),

    // Cards
    cardTheme: const CardThemeData(
      color: VemateColors.warmOffWhite,
      surfaceTintColor: Colors.transparent,
      shadowColor: Color(0x14321C5E),
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: cardRadius),
    ),

    // Input fields
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VemateColors.warmOffWhite,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      hintStyle: VemateTextStyles.bodyMedium.copyWith(
        color: VemateColors.mutedPurple,
      ),
      labelStyle: VemateTextStyles.titleSmall,
      helperStyle: VemateTextStyles.bodySmall,
      errorStyle: VemateTextStyles.bodySmall.copyWith(
        color: VemateColors.error,
      ),
      border: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: VemateColors.lightPurple),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: VemateColors.lightPurple),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: VemateColors.mediumPurple, width: 1.5),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: VemateColors.error),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: VemateColors.error, width: 1.5),
      ),
    ),

    // Elevated button
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: VemateColors.brandOrange,
        foregroundColor: VemateColors.deepPurple,
        disabledBackgroundColor: VemateColors.lightPurple,
        disabledForegroundColor: VemateColors.mutedPurple,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        elevation: 0,
        textStyle: VemateTextStyles.labelLarge,
        shape: const StadiumBorder(),
        animationDuration: const Duration(milliseconds: 120),
      ),
    ),

    // Filled button
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: VemateColors.brandOrange,
        foregroundColor: VemateColors.deepPurple,
        disabledBackgroundColor: VemateColors.lightPurple,
        disabledForegroundColor: VemateColors.mutedPurple,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        textStyle: VemateTextStyles.labelLarge,
        shape: const StadiumBorder(),
        animationDuration: const Duration(milliseconds: 120),
      ),
    ),

    // Outlined button
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: VemateColors.deepPurple,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        textStyle: VemateTextStyles.labelLarge,
        side: const BorderSide(color: VemateColors.lightPurple),
        shape: const StadiumBorder(),
      ),
    ),

    // Text button
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: VemateColors.deepPurple,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: VemateTextStyles.labelLarge,
        shape: const StadiumBorder(),
      ),
    ),

    // Icon button
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: VemateColors.deepPurple),
    ),

    // Chips and badges
    chipTheme: ChipThemeData(
      backgroundColor: VemateColors.paleLavender,
      selectedColor: VemateColors.brandOrange,
      disabledColor: VemateColors.lightPurple,
      labelStyle: VemateTextStyles.labelSmall,
      secondaryLabelStyle: VemateTextStyles.labelSmall,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      side: const BorderSide(color: VemateColors.lightPurple),
      shape: const StadiumBorder(),
    ),

    // Divider
    dividerTheme: const DividerThemeData(
      color: VemateColors.lightPurple,
      thickness: 1,
      space: 1,
    ),

    // Bottom navigation
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: VemateColors.warmOffWhite,
      selectedItemColor: VemateColors.deepPurple,
      unselectedItemColor: VemateColors.mediumPurple,
      selectedLabelStyle: VemateTextStyles.labelSmall,
      unselectedLabelStyle: VemateTextStyles.labelSmall,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),

    // Floating action button
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: VemateColors.brandOrange,
      foregroundColor: VemateColors.deepPurple,
      elevation: 1,
      shape: CircleBorder(),
    ),

    // Dialog
    dialogTheme: DialogThemeData(
      backgroundColor: VemateColors.warmOffWhite,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shape: const RoundedRectangleBorder(borderRadius: cardRadius),
      titleTextStyle: VemateTextStyles.headlineMedium,
      contentTextStyle: VemateTextStyles.bodyMedium,
    ),

    // Bottom sheet
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: VemateColors.warmOffWhite,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(VemateRadius.card),
        ),
      ),
    ),

    // Progress indicator
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: VemateColors.brandOrange,
    ),

    // Snack bar
    snackBarTheme: SnackBarThemeData(
      backgroundColor: VemateColors.deepPurple,
      contentTextStyle: VemateTextStyles.bodyMedium.copyWith(
        color: VemateColors.warmOffWhite,
      ),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(),
    ),

    // Text cursor and selection
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: VemateColors.mediumPurple,
      selectionColor: Color(0x339C80D4),
      selectionHandleColor: VemateColors.deepPurple,
    ),

    visualDensity: VisualDensity.standard,
  );
}
