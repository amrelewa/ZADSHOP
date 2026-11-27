import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../core/locale/locale_controller.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/legal_links.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/auth_providers.dart';
import 'user_avatar.dart';

final _packageInfoProvider = FutureProvider((ref) => PackageInfo.fromPlatform());

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(authStateProvider).value;
    final profile = ref.watch(userProfileProvider).value;
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final locale = ref.watch(localeControllerProvider);
    final version = ref.watch(_packageInfoProvider).value;

    if (user == null) return const SizedBox.shrink();
    final name = profile?.displayName ?? user.bestName;
    final contact = user.email ?? user.phoneNumber ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(l.profile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(child: UserAvatar(photoUrl: profile?.photoUrl ?? user.photoUrl, name: name, radius: 46)),
          const SizedBox(height: 16),
          Text(name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(contact, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(height: 10),
          Center(
            child: Chip(
              avatar: Icon(isAdmin ? Icons.verified_rounded : Icons.visibility_rounded, size: 18,
                  color: isAdmin ? AppColors.primary : AppColors.textSecondary),
              label: Text(isAdmin ? l.adminBadge : l.viewer),
              side: const BorderSide(color: AppColors.outline),
            ),
          ),
          const SizedBox(height: 24),
          _Section(children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l.editProfile),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(Routes.editProfile),
            ),
            if (isAdmin)
              ListTile(
                key: const Key('open_admin'),
                leading: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.primary),
                title: Text(l.adminPanel),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.admin),
              ),
          ]),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8, bottom: 8),
            child: Text(l.settings, style: Theme.of(context).textTheme.labelLarge),
          ),
          _Section(children: [
            ListTile(
              leading: const Icon(Icons.language_rounded),
              title: Text(l.language),
              trailing: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 'en', label: Text(l.english)),
                  ButtonSegment(value: 'ar', label: Text(l.arabic)),
                ],
                selected: {locale?.languageCode ?? Localizations.localeOf(context).languageCode},
                onSelectionChanged: (s) =>
                    ref.read(localeControllerProvider.notifier).setLocale(Locale(s.first)),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          _Section(children: [
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l.privacyPolicy),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => openExternal(AppConfig.privacyUrl),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(l.termsOfUse),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => openExternal(AppConfig.termsUrl),
            ),
          ]),
          const SizedBox(height: 16),
          _Section(children: [
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.live),
              title: Text(l.logout, style: const TextStyle(color: AppColors.live)),
              onTap: () => _confirmLogout(context, ref),
            ),
            ListTile(
              key: const Key('open_delete_account'),
              leading: const Icon(Icons.person_remove_outlined, color: AppColors.textSecondary),
              title: Text(l.deleteAccount, style: const TextStyle(color: AppColors.textSecondary)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(Routes.deleteAccount),
            ),
          ]),
          const SizedBox(height: 24),
          if (version != null)
            Text(l.version('${version.version} (${version.buildNumber})'),
                textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.logout),
        content: Text(l.logoutConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.logout, style: const TextStyle(color: AppColors.live)),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authControllerProvider.notifier).signOut();
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
        // A Material (not a coloured Container) so ListTile ink splashes show.
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );
}
