import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/l10n_ext.dart';
import '../auth_controller.dart';

/// Google / Apple / Phone buttons, shared by Login and Sign-up.
class SocialButtons extends ConsumerWidget {
  const SocialButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final busy = ref.watch(authControllerProvider).isLoading;
    final ctrl = ref.read(authControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: busy ? null : ctrl.signInWithGoogle,
          icon: const _GoogleG(),
          label: Text(l.continueWithGoogle),
        ),
        if (AppConfig.showAppleSignIn) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
            onPressed: busy ? null : ctrl.signInWithApple,
            icon: const Icon(Icons.apple, size: 24),
            label: Text(l.continueWithApple),
          ),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: busy ? null : () => context.push(Routes.phone),
          icon: const Icon(Icons.phone_iphone_rounded),
          label: Text(l.continueWithPhone),
        ),
      ],
    );
  }
}

/// Minimal multi-colour "G" so we don't need an image asset.
class _GoogleG extends StatelessWidget {
  const _GoogleG();

  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (b) => const SweepGradient(
          colors: [Color(0xFF4285F4), Color(0xFF34A853), Color(0xFFFBBC05), Color(0xFFEA4335), Color(0xFF4285F4)],
        ).createShader(b),
        child: const Text('G', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
      );
}
