import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';

/// Phase 2 builds the real search.
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.search)),
      body: Center(child: Text(l.comingInPhase(2), style: const TextStyle(color: AppColors.textSecondary))),
    );
  }
}
