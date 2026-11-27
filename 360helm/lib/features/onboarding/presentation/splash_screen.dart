import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/helm_logo.dart';
import '../data/onboarding_repository.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: AppConfig.splashMinDuration)
    ..forward().whenComplete(() {
      if (mounted) ref.read(splashDoneProvider.notifier).done();
    });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_c.value);
            final fadeIn = Curves.easeOut.transform((_c.value * 2).clamp(0, 1));
            final textIn = Curves.easeOut.transform(((_c.value - 0.45) / 0.4).clamp(0, 1));
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: fadeIn,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.25 * t),
                          blurRadius: 60 * t,
                          spreadRadius: 6 * t,
                        ),
                      ],
                    ),
                    child: Transform.scale(
                      scale: 0.7 + 0.3 * t,
                      child: HelmMark(size: 120, rotation: -math.pi * (1 - t)),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Opacity(
                  opacity: textIn,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - textIn)),
                    child: Column(
                      children: [
                        const HelmWordmark(size: 110),
                        const SizedBox(height: 8),
                        Text(context.l10n.tagline, style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

