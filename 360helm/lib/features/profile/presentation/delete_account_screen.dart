import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/validators.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/auth_providers.dart';

/// Profile → Delete account (required by the App Store for apps with sign-up).
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> implements ReauthPrompts {
  bool _understood = false;

  Future<void> _delete() async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ref.read(authControllerProvider.notifier).deleteAccount(this);
    if (ok) {
      // Signed out → the router shows the login screen.
      messenger.showSnackBar(SnackBar(content: Text(l.accountDeleted)));
    }
  }

  // ------------------------------------------------ re-authentication dialogs
  @override
  Future<String?> askPassword() => _ask(
        title: context.l10n.confirmPasswordTitle,
        label: context.l10n.password,
        obscure: true,
        fieldKey: const Key('reauth_password'),
      );

  @override
  Future<String?> askSmsCode(String phoneNumber) => _ask(
        title: context.l10n.confirmSmsTitle(phoneNumber),
        label: context.l10n.enterCode,
        keyboard: TextInputType.number,
        fieldKey: const Key('reauth_code'),
        transform: Validators.westernDigits,
      );

  Future<String?> _ask({
    required String title,
    required String label,
    required Key fieldKey,
    bool obscure = false,
    TextInputType? keyboard,
    String Function(String)? transform,
  }) async {
    if (!mounted) return null;
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _PromptDialog(title: title, label: label, fieldKey: fieldKey, obscure: obscure, keyboard: keyboard),
    );
    if (result == null || result.isEmpty) return null;
    return transform == null ? result : transform(result);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isOwner = ref.watch(isOwnerProvider).value ?? false;
    final busy = ref.watch(authControllerProvider).isLoading;
    ref.listen(authControllerProvider, (prev, next) {
      if (next is AsyncError && prev is! AsyncError) {
        context.showSnack(errorText(l, next.error), error: true);
      }
    });

    Widget item(IconData icon, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 20, color: AppColors.live),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(color: AppColors.textPrimary, height: 1.4))),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.deleteAccountTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.person_remove_rounded, size: 56, color: AppColors.live),
          const SizedBox(height: 20),
          Text(l.deleteAccountIntro, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          item(Icons.badge_outlined, l.deleteItemProfile),
          item(Icons.image_outlined, l.deleteItemPhoto),
          item(Icons.key_off_outlined, l.deleteItemLogin),
          const SizedBox(height: 16),
          Text(l.deleteIrreversible),
          const SizedBox(height: 8),
          Text(l.deleteReauthNote, style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 24),
          if (isOwner)
            Container(
              key: const Key('owner_cant_delete'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(14)),
              child: Text(l.ownerCantDelete),
            )
          else ...[
            CheckboxListTile(
              key: const Key('delete_understood'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _understood,
              onChanged: busy ? null : (v) => setState(() => _understood = v ?? false),
              title: Text(l.deleteConfirmCheck),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('delete_account_button'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.live, foregroundColor: Colors.white),
              onPressed: _understood && !busy ? _delete : null,
              child: busy
                  ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : Text(l.deleteAccountButton),
            ),
          ],
        ],
      ),
    );
  }
}

/// Owns its TextEditingController so it is disposed only after the dialog's
/// closing animation (disposing it right after `showDialog` returns crashes).
class _PromptDialog extends StatefulWidget {
  const _PromptDialog({required this.title, required this.label, required this.fieldKey, this.obscure = false, this.keyboard});
  final String title;
  final String label;
  final Key fieldKey;
  final bool obscure;
  final TextInputType? keyboard;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          key: widget.fieldKey,
          controller: _c,
          autofocus: true,
          obscureText: widget.obscure,
          keyboardType: widget.keyboard,
          inputFormatters: widget.keyboard == TextInputType.number ? [FilteringTextInputFormatter.digitsOnly] : null,
          decoration: InputDecoration(labelText: widget.label),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.cancel)),
          FilledButton(
            key: const Key('reauth_confirm'),
            onPressed: () => Navigator.pop(context, _c.text),
            child: Text(context.l10n.confirm),
          ),
        ],
      );
}
