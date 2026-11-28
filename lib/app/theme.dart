import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Cozy pastel storybook palette shared across UI and custom painting.
abstract final class AppColors {
  static const Color bgCenter = Color(0xFFFFFDF9);
  static const Color bgCream = Color(0xFFFDF8F2);
  static const Color bgOuter = Color(0xFFF6ECDF);

  static const Color cocoa = Color(0xFF4A352A);
  static const Color cocoaSoft = Color(0xFF7A5C4D);
  static const Color cocoaHint = Color(0xFF5D4337);

  static const Color meterTrack = Color(0xFFEFE4D7);
  static const Color energyStart = Color(0xFFF5B895);
  static const Color energyEnd = Color(0xFFF08A7B);
  static const Color energyHighStart = Color(0xFFF6CA65);
  static const Color energyHighEnd = Color(0xFFF27B6D);

  static const Color pillBackground = Color(0xDEFFFDF9);
  static const Color pillBorder = Color(0x1F4A352A);
  static const Color pillShadow = Color(0x144A352A);
}

TextStyle cozyTextStyle({
  double? fontSize,
  FontWeight fontWeight = FontWeight.w700,
  Color color = AppColors.cocoa,
  double? letterSpacing,
  List<FontFeature>? fontFeatures,
}) {
  if (!GoogleFonts.config.allowRuntimeFetching) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: fontFeatures,
    );
  }
  return GoogleFonts.nunito(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    fontFeatures: fontFeatures,
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bgCream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.cocoa,
      surface: AppColors.bgCream,
    ),
    textTheme: TextTheme(
      bodyLarge: cozyTextStyle(fontWeight: FontWeight.w700),
      bodyMedium: cozyTextStyle(fontWeight: FontWeight.w700),
      bodySmall: cozyTextStyle(fontWeight: FontWeight.w700),
      labelLarge: cozyTextStyle(fontWeight: FontWeight.w800),
      labelMedium: cozyTextStyle(fontWeight: FontWeight.w800),
      titleMedium: cozyTextStyle(fontWeight: FontWeight.w800),
      titleLarge: cozyTextStyle(fontWeight: FontWeight.w900),
    ),
  );
}
