import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';
import '../utils/l10n_ext.dart';

Future<void> openExternal(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {/* no browser available */}
}

/// "By continuing, you agree to…" + Terms / Privacy links (sign-in screens).
class LegalNotice extends StatelessWidget {
  const LegalNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const linkStyle = TextStyle(fontSize: 12.5, decoration: TextDecoration.underline);
    return Column(children: [
      Text(l.legalNotice, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
      Wrap(alignment: WrapAlignment.center, children: [
        TextButton(onPressed: () => openExternal(AppConfig.termsUrl), child: Text(l.termsOfUse, style: linkStyle)),
        TextButton(onPressed: () => openExternal(AppConfig.privacyUrl), child: Text(l.privacyPolicy, style: linkStyle)),
      ]),
    ]);
  }
}
