import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../data/push_notifications.dart';

final pushNotificationsProvider =
    Provider<PushNotifications>((ref) => FcmPushNotifications(FirebaseMessaging.instance));

/// Starts push once the user is signed in (inside the Home shell):
/// tapping a "we're live" notification opens the stream; while the app is
/// open, an in-app banner offers "Watch".
class PushBinder extends ConsumerStatefulWidget {
  const PushBinder({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<PushBinder> createState() => _PushBinderState();
}

class _PushBinderState extends ConsumerState<PushBinder> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(pushNotificationsProvider).init(onOpen: _open, onForeground: _banner);
    });
  }

  void _open(IncomingPush p) {
    if (!mounted || p.videoId == null) return;
    context.push(Routes.watch(p.videoId!));
  }

  void _banner(IncomingPush p) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showMaterialBanner(MaterialBanner(
      backgroundColor: AppColors.surfaceHigh,
      leading: const Icon(Icons.sensors_rounded, color: AppColors.live),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.title, style: const TextStyle(fontWeight: FontWeight.w800)),
          if (p.body.isNotEmpty) Text(p.body),
        ],
      ),
      actions: [
        TextButton(onPressed: messenger.hideCurrentMaterialBanner, child: Text(context.l10n.cancel)),
        if (p.videoId != null)
          FilledButton(
            onPressed: () {
              messenger.hideCurrentMaterialBanner();
              _open(p);
            },
            child: Text(context.l10n.watchNow),
          ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
