import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/l10n_ext.dart';
import '../../../../core/widgets/helm_logo.dart';
import '../auth_controller.dart';

/// Shown instead of the app when an admin has blocked this account.
class BlockedScreen extends ConsumerWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: HelmLogo(width: 200)),
              const SizedBox(height: 40),
              const Icon(Icons.block_rounded, size: 48, color: AppColors.live),
              const SizedBox(height: 16),
              Text(l.blockedTitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(l.blockedBody, textAlign: TextAlign.center),
              const SizedBox(height: 32),
              OutlinedButton(
                key: const Key('blocked_logout'),
                onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
                child: Text(l.logout),
              ),
              TextButton(
                onPressed: () => context.push(Routes.deleteAccount),
                child: Text(l.deleteAccount, style: const TextStyle(color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
