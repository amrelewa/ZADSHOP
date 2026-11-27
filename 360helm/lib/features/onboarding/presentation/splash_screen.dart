import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/helm_logo.dart';
import '../data/onboarding_repository.dart';

/// Splash: the wordmark is revealed by a left-to-right sweep (a camera pan),
/// with a soft green glow, then the tagline fades in.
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
    final width = (MediaQuery.sizeOf(context).width * 0.72).clamp(200.0, 360.0);
    return Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final sweep = Curves.easeInOutCubic.transform((_c.value / 0.6).clamp(0, 1));
            final tagline = Curves.easeOut.transform(((_c.value - 0.55) / 0.35).clamp(0, 1));
            return Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // Soft round green glow that grows with the sweep.
                      IgnorePointer(
                        child: Container(
                          width: width * 1.3,
                          height: width * 0.7,
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                AppColors.primary.withValues(alpha: 0.22 * sweep),
                                AppColors.primary.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      ClipRect(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: sweep,
                          child: Image.asset(
                            BrandAssets.wordmark,
                            width: width,
                            height: width / BrandAssets.wordmarkAspect,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: width * 0.08),
                  Opacity(
                    opacity: tagline,
                    child: Transform.translate(
                      offset: Offset(0, 8 * (1 - tagline)),
                      child: Image.asset(
                        BrandAssets.taglineDark,
                        width: width,
                        height: width / BrandAssets.taglineAspect,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
