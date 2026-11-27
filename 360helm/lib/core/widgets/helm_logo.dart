import 'package:material_ui/material_ui.dart';

/// Official 360HELM artwork (assets/branding/, generated from the logo file).
abstract final class BrandAssets {
  /// "360" green + "HELM" red, transparent background.
  static const wordmark = 'assets/branding/logo_wordmark.png';

  /// "EXPERIENCE BEYOND THE FRAME" outlined in white, for dark backgrounds.
  static const taglineDark = 'assets/branding/logo_tagline_dark.png';

  /// Width / height of each image, so layouts can size them exactly.
  static const wordmarkAspect = 1911 / 257;
  static const taglineAspect = 1906 / 89;
}

/// The 360HELM logo. Always laid out LTR (it is a brand name).
class HelmLogo extends StatelessWidget {
  const HelmLogo({super.key, this.width = 220, this.showTagline = false});

  /// Width of the "360HELM" wordmark; the tagline matches it.
  final double width;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Semantics(
        label: '360HELM',
        image: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              BrandAssets.wordmark,
              width: width,
              height: width / BrandAssets.wordmarkAspect,
              filterQuality: FilterQuality.medium,
            ),
            if (showTagline) ...[
              SizedBox(height: width * 0.07),
              Image.asset(
                BrandAssets.taglineDark,
                width: width,
                height: width / BrandAssets.taglineAspect,
                filterQuality: FilterQuality.medium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
