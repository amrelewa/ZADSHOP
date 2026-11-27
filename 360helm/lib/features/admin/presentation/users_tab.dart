import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../catalog/presentation/widgets/async_states.dart';
import '../../profile/presentation/user_avatar.dart';
import '../domain/managed_user.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';

enum _Filter { all, admins, viewers, blocked }

/// Admin → Users: everyone who signed up, their role, and controls to
/// promote / demote / block. Everyone starts as a viewer.
class UsersTab extends ConsumerStatefulWidget {
  const UsersTab({super.key});

  @override
  ConsumerState<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends ConsumerState<UsersTab> {
  final _query = TextEditingController();
  _Filter _filter = _Filter.all;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _matches(ManagedUser u) {
    final q = _query.text.trim().toLowerCase();
    final passFilter = switch (_filter) {
      _Filter.all => true,
      _Filter.admins => u.isAdmin,
      _Filter.viewers => !u.isAdmin,
      _Filter.blocked => u.blocked,
    };
    if (!passFilter) return false;
    if (q.isEmpty) return true;
    return '${u.displayName ?? ''} ${u.email ?? ''} ${u.phoneNumber ?? ''}'.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final async = ref.watch(managedUsersProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (_, _) => ErrorState(onRetry: () => ref.invalidate(managedUsersProvider)),
      data: (users) {
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        final newCount = users.where((u) => u.createdAt?.isAfter(weekAgo) ?? false).length;
        final shown = users.where(_matches).toList();
        int count(_Filter f) => users.where((u) => switch (f) {
              _Filter.all => true,
              _Filter.admins => u.isAdmin,
              _Filter.viewers => !u.isAdmin,
              _Filter.blocked => u.blocked,
            }).length;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Row(children: [
                Text(l.usersTotal(users.length),
                    key: const Key('users_total'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const Spacer(),
                if (newCount > 0)
                  StatusChip(l.newThisWeek(newCount), color: AppColors.primary.withValues(alpha: 0.18), fg: AppColors.primary),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                key: const Key('users_search'),
                controller: _query,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: l.searchUsers,
                  prefixIcon: const Icon(Icons.search_rounded),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            SizedBox(
              key: const Key('user_filters'),
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final f in _Filter.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text('${_filterLabel(l, f)} · ${count(f)}'),
                        selected: _filter == f,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(color: _filter == f ? Colors.black : AppColors.textPrimary),
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: shown.isEmpty
                  ? EmptyState(icon: Icons.person_search_rounded, title: l.noUsersFound)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
                      itemCount: shown.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _UserTile(user: shown[i]),
                    ),
            ),
          ],
        );
      },
    );
  }

  String _filterLabel(AppLocalizations l, _Filter f) => switch (f) {
        _Filter.all => l.filterAll,
        _Filter.admins => l.filterAdmins,
        _Filter.viewers => l.filterViewers,
        _Filter.blocked => l.filterBlocked,
      };
}

class RoleChip extends StatelessWidget {
  const RoleChip({super.key, required this.user});
  final ManagedUser user;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (user.isOwner) return StatusChip(l.owner, color: AppColors.primary, fg: Colors.black);
    if (user.isAdmin) return StatusChip(l.adminBadge, color: AppColors.primary.withValues(alpha: 0.2), fg: AppColors.primary);
    if (user.blocked) return StatusChip(l.filterBlocked, color: AppColors.live.withValues(alpha: 0.2), fg: AppColors.live);
    return StatusChip(l.viewer);
  }
}

class _UserTile extends ConsumerWidget {
  const _UserTile({required this.user});
  final ManagedUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMe = ref.watch(currentUidProvider) == user.uid;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        key: Key('user_${user.uid}'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: UserAvatar(photoUrl: user.photoUrl, name: user.label, radius: 20),
        title: Row(children: [
          Flexible(child: Text(user.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (isMe) ...[const SizedBox(width: 6), Text('(${context.l10n.you})', style: const TextStyle(color: AppColors.textMuted))],
        ]),
        subtitle: Directionality(
          textDirection: TextDirection.ltr,
          child: Text(user.contact, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        trailing: RoleChip(user: user),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          backgroundColor: AppColors.surface,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => _UserSheet(uid: user.uid),
        ),
      ),
    );
  }
}

/// Details + role controls. Reads the live user so it updates after changes.
class _UserSheet extends ConsumerWidget {
  const _UserSheet({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(managedUsersProvider).value?.where((u) => u.uid == uid).firstOrNull;
    if (user == null) return const SizedBox(height: 120);
    final isMe = ref.watch(currentUidProvider) == uid;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String fmt(DateTime? d) => d == null ? '—' : DateFormat.yMMMd(locale).add_jm().format(d);
    final repo = ref.read(usersRepositoryProvider);

    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
        if (context.mounted) context.showSnack(l.roleUpdated);
      } catch (_) {
        if (context.mounted) context.showSnack(l.errorGeneric, error: true);
      }
    }

    final providerNames = user.providers
        .map((p) => switch (p) {
              'google.com' => 'Google',
              'apple.com' => 'Apple',
              'phone' => l.phoneNumber,
              'password' => l.email,
              _ => p,
            })
        .join(' · ');

    String? lockReason;
    if (user.isOwner) {
      lockReason = l.ownerProtected;
    } else if (isMe) {
      lockReason = l.cantChangeSelf;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: UserAvatar(photoUrl: user.photoUrl, name: user.label, radius: 34)),
            const SizedBox(height: 12),
            Text(user.label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            if (user.contact.isNotEmpty)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(user.contact, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
              ),
            const SizedBox(height: 10),
            Center(child: RoleChip(user: user)),
            const SizedBox(height: 16),
            _Info(icon: Icons.event_available_rounded, text: l.joinedOn(fmt(user.createdAt))),
            _Info(icon: Icons.login_rounded, text: l.lastSignIn(fmt(user.lastLoginAt))),
            if (providerNames.isNotEmpty) _Info(icon: Icons.key_rounded, text: '${l.signInMethod}: $providerNames'),
            const SizedBox(height: 16),
            if (lockReason != null)
              Text(lockReason, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted))
            else ...[
              FilledButton.icon(
                key: const Key('toggle_admin'),
                style: user.isAdmin
                    ? FilledButton.styleFrom(backgroundColor: AppColors.surfaceHigh, foregroundColor: AppColors.textPrimary)
                    : null,
                icon: Icon(user.isAdmin ? Icons.person_outline_rounded : Icons.admin_panel_settings_outlined),
                label: Text(user.isAdmin ? l.removeAdmin : l.makeAdmin),
                onPressed: () async {
                  final ok = await confirmDialog(
                    context,
                    message: user.isAdmin ? l.removeAdminConfirm(user.label) : l.makeAdminConfirm(user.label),
                    confirm: user.isAdmin ? l.removeAdmin : l.makeAdmin,
                  );
                  if (ok) await run(() => repo.setAdmin(uid, admin: !user.isAdmin));
                },
              ),
              const SizedBox(height: 10),
              if (user.isAdmin)
                Text(l.demoteToBlock, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted))
              else
                OutlinedButton.icon(
                  key: const Key('toggle_block'),
                  style: OutlinedButton.styleFrom(foregroundColor: user.blocked ? AppColors.primary : AppColors.live),
                  icon: Icon(user.blocked ? Icons.lock_open_rounded : Icons.block_rounded),
                  label: Text(user.blocked ? l.unblock : l.block),
                  onPressed: () async {
                    if (!user.blocked) {
                      final ok = await confirmDialog(context, message: l.blockConfirm(user.label), confirm: l.block, destructive: true);
                      if (!ok) return;
                    }
                    await run(() => repo.setBlocked(uid, blocked: !user.blocked));
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.textSecondary))),
        ]),
      );
}
