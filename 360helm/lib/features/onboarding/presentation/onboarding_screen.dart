import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/helm_logo.dart';
import '../data/onboarding_repository.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish() => ref.read(onboardingSeenProvider.notifier).markSeen(); // router redirects to /login

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final slides = [
      (Icons.threesixty_rounded, l.onboarding1Title, l.onboarding1Body),
      (Icons.sensors_rounded, l.onboarding2Title, l.onboarding2Body),
      (Icons.vrpano_rounded, l.onboarding3Title, l.onboarding3Body),
    ];
    final last = _index == slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  const HelmLogo(markSize: 34, vertical: false),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: last ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: TextButton(onPressed: last ? null : _finish, child: Text(l.skip)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final (icon, title, body) = slides[i];
                  return AnimatedBuilder(
                    animation: _page,
                    builder: (context, child) {
                      final page = _page.hasClients && _page.position.haveDimensions ? _page.page! : 0.0;
                      final delta = (page - i).clamp(-1.0, 1.0);
                      return Opacity(
                        opacity: 1 - delta.abs() * 0.6,
                        child: Transform.translate(offset: Offset(delta * -40, 0), child: child),
                      );
                    },
                    child: _Slide(icon: icon, title: title, body: body, seed: i),
                  );
                },
              ),
            ),
            _Dots(count: slides.length, index: _index),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: GradientButton(
                label: last ? l.getStarted : l.next,
                onPressed: last
                    ? _finish
                    : () => _page.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.icon, required this.title, required this.body, required this.seed});

  final IconData icon;
  final String title;
  final String body;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _OrbitArt(icon: icon, seed: seed),
          const SizedBox(height: 48),
          Text(title, style: t.headlineMedium, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          Text(body, style: t.bodyLarge?.copyWith(color: AppColors.textSecondary, height: 1.5), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// A slowly rotating "360° sphere" illustration behind each slide icon.
class _OrbitArt extends StatefulWidget {
  const _OrbitArt({required this.icon, required this.seed});
  final IconData icon;
  final int seed;

  @override
  State<_OrbitArt> createState() => _OrbitArtState();
}

class _OrbitArtState extends State<_OrbitArt> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, _) => CustomPaint(
              size: const Size.square(220),
              painter: _OrbitPainter(_c.value * 2 * math.pi + widget.seed),
            ),
          ),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.brandGradient,
              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 40)],
            ),
            child: Icon(widget.icon, size: 48, color: Colors.black),
          ),
        ],
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.angle);
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.primary.withValues(alpha: 0.25);
    canvas.drawCircle(c, r, line);
    // Meridians: ellipses whose width oscillates → looks like a rotating globe.
    for (var k = 0; k < 4; k++) {
      final w = (math.cos(angle + k * math.pi / 4)).abs() * r;
      canvas.drawOval(Rect.fromCenter(center: c, width: w * 2, height: r * 2), line);
    }
    // Parallels.
    for (final f in [-0.5, 0.0, 0.5]) {
      final y = c.dy + f * r;
      final hw = math.sqrt(r * r - (f * r) * (f * r));
      canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, y), width: hw * 2, height: hw * 0.35), line);
    }
    // Orbiting dot.
    final dot = c + Offset(math.cos(angle * 1.5) * r, math.sin(angle * 1.5) * r * 0.3);
    canvas.drawCircle(dot, 5, Paint()..color = AppColors.secondary);
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.angle != angle;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          count,
          (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == index ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: i == index ? AppColors.primary : AppColors.outline,
            ),
          ),
        ),
      );
}
