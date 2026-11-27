import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_ext.dart';
import '../auth_controller.dart';

/// Shows a snackbar whenever an auth action fails. Put it once per screen.
class AuthErrorListener extends ConsumerWidget {
  const AuthErrorListener({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authControllerProvider, (prev, next) {
      if (next is AsyncError && prev is! AsyncError) {
        context.showSnack(errorText(context.l10n, next.error), error: true);
      }
    });
    return child;
  }
}
