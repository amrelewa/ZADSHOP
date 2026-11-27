import 'package:material_ui/material_ui.dart';

/// 360HELM brand palette — the ONLY place colours are defined.
///
/// Official colours, taken from the 360HELM logo: "360" green, "HELM" red.
/// Every screen, button and the theme read from here.
abstract final class AppColors {
  static const background = Color(0xFF07090D);
  static const surface = Color(0xFF10141B);
  static const surfaceHigh = Color(0xFF181D26);
  static const outline = Color(0xFF262C38);

  static const primary = Color(0xFF41BA61); // logo "360" green
  static const primaryDark = Color(0xFF2E9E50);
  static const secondary = Color(0xFFEE373E); // logo "HELM" red
  static const live = secondary; // LIVE badge uses the brand red
  static const success = Color(0xFF2BD99F);

  static const textPrimary = Color(0xFFF4F6FA);
  static const textSecondary = Color(0xFF9AA3B2);
  static const textMuted = Color(0xFF5F6878);

  static const brandGradient = LinearGradient(
    colors: [primary, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
