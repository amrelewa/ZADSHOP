import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// TODO(brand): to use the official 360HELM logo instead of the drawn mark,
/// save it as assets/branding/logo.png (square, transparent, ≥1024px), list it
/// under `flutter: assets:` in pubspec.yaml and set this to its path.
const String? brandLogoAsset = null;

/// The 360HELM mark: a ship's helm (steering wheel) drawn as a 360° ring.
/// Pure vector (CustomPainter) so it is crisp at any size and needs no asset.
class HelmMark extends StatelessWidget {
  const HelmMark({super.key, this.size = 96, this.rotation = 0});

  final double size;

  /// Rotation in radians (used by the splash animation).
  final double rotation;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Transform.rotate(
        angle: rotation,
        child: brandLogoAsset != null
            ? Image.asset(brandLogoAsset!, fit: BoxFit.contain)
            : CustomPaint(painter: _HelmPainter()),
      ),
    );
  }
}

class _HelmPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final shader = AppColors.brandGradient.createShader(Offset.zero & size);

    final stroke = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..shader = shader;

    final rimR = r * 0.68;
    // Spokes + handles (8 of them, like a ship's wheel).
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * (r * 0.16), c + dir * (r * 0.86), stroke..strokeWidth = r * 0.075);
      canvas.drawCircle(c + dir * (r * 0.9), r * 0.085, fill);
    }
    // Rim.
    canvas.drawCircle(c, rimR, stroke..strokeWidth = r * 0.12);
    // Inner "360" orbit ring.
    canvas.drawCircle(
      c,
      r * 0.42,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.03,
    );
    // Hub.
    canvas.drawCircle(c, r * 0.16, fill);
    canvas.drawCircle(c, r * 0.07, Paint()..color = AppColors.background);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mark + "360HELM" wordmark. Always laid out LTR (it is a brand name).
class HelmLogo extends StatelessWidget {
  const HelmLogo({super.key, this.markSize = 88, this.showWordmark = true, this.vertical = true});

  final double markSize;
  final bool showWordmark;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final word = HelmWordmark(size: markSize);
    final children = [
      HelmMark(size: markSize),
      if (showWordmark) SizedBox(width: markSize * 0.18, height: markSize * 0.18),
      if (showWordmark) word,
    ];
    return vertical
        ? Column(mainAxisSize: MainAxisSize.min, children: children)
        : Row(mainAxisSize: MainAxisSize.min, children: children);
  }
}

/// The "360HELM" text in the brand gradient. Always LTR (it is a brand name).
class HelmWordmark extends StatelessWidget {
  const HelmWordmark({super.key, this.size = 88});

  /// Scales with the mark it accompanies; font size is `size * 0.36`.
  final double size;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: ShaderMask(
          shaderCallback: (b) => AppColors.brandGradient.createShader(b),
          child: Text.rich(
            const TextSpan(children: [
              TextSpan(text: '360', style: TextStyle(fontWeight: FontWeight.w300)),
              TextSpan(text: 'HELM', style: TextStyle(fontWeight: FontWeight.w900)),
            ]),
            style: TextStyle(color: Colors.white, fontSize: size * 0.36, letterSpacing: size * 0.03),
          ),
        ),
      );
}
