import 'package:material_ui/material_ui.dart';

/// 360HELM brand palette — the ONLY place colours are defined.
///
/// TODO(brand): replace primary / secondary (and background if needed) with
/// the official colours from https://360helm.com. Every screen, button, the
/// logo gradient and the theme read from here, so nothing else changes.
abstract final class AppColors {
  static const background = Color(0xFF07090D);
  static const surface = Color(0xFF10141B);
  static const surfaceHigh = Color(0xFF181D26);
  static const outline = Color(0xFF262C38);

  static const primary = Color(0xFF00D8FF); // electric cyan
  static const secondary = Color(0xFF7B5CFF); // violet
  static const live = Color(0xFFFF2D55); // LIVE red
  static const success = Color(0xFF2BD99F);

  static const textPrimary = Color(0xFFF4F6FA);
  static const textSecondary = Color(0xFF9AA3B2);
  static const textMuted = Color(0xFF5F6878);

  static const brandGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
