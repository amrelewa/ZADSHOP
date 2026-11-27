import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/domain/video.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../catalog/presentation/widgets/async_states.dart';
import '../../catalog/presentation/widgets/badges.dart';
import '../../catalog/presentation/widgets/category_icons.dart';
import '../../catalog/presentation/widgets/video_thumb.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';
import 'category_form_screen.dart';
import 'people_admin.dart';
import 'stats_tab.dart';
import 'person_form_screen.dart';
import 'users_tab.dart';
import 'video_form_screen.dart';

/// Admin panel: Content · Categories · Live. Only reachable by the admin
/// (router guard), and every write is enforced by the security rules.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 6, vsync: this)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // One FAB on the outer Scaffold so snackbars push it up instead of covering it.
    final fab = switch (_tabs.index) {
      0 => FloatingActionButton.extended(
        key: const Key('add_video'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const VideoFormScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.addVideo),
      ),
      1 => FloatingActionButton.extended(
        key: const Key('add_category'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const CategoryFormScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.addCategory),
      ),
      3 => FloatingActionButton.extended(
        key: const Key('add_person'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const PersonFormScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.newPerson),
      ),
      _ => null,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l.adminPanel),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          tabs: [
            Tab(
              text: l.content,
              icon: const Icon(Icons.video_library_outlined),
            ),
            Tab(text: l.categories, icon: const Icon(Icons.category_outlined)),
            Tab(text: l.liveControl, icon: const Icon(Icons.sensors_rounded)),
            Tab(
              text: l.peopleTab,
              icon: const Icon(Icons.mic_external_on_outlined),
            ),
            Tab(text: l.users, icon: const Icon(Icons.group_outlined)),
            Tab(text: l.stats, icon: const Icon(Icons.insights_outlined)),
          ],
        ),
      ),
      floatingActionButton: fab,
      body: TabBarView(
        controller: _tabs,
        children: const [
          _ContentTab(),
          _CategoriesTab(),
          _LiveTab(),
          PeopleTab(),
          UsersTab(),
          StatsTab(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- content

class _ContentTab extends ConsumerWidget {
  const _ContentTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(adminVideosProvider);
    return async.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      error: (_, _) =>
          ErrorState(onRetry: () => ref.invalidate(adminVideosProvider)),
      data: (videos) => videos.isEmpty
          ? EmptyState(
              icon: Icons.video_library_outlined,
              title: l.noContentTitle,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
              itemCount: videos.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _VideoTile(video: videos[i]),
            ),
    );
  }
}

class _VideoTile extends ConsumerWidget {
  const _VideoTile({required this.video});
  final Video video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final repo = ref.read(adminRepositoryProvider);
    final title = video.localizedTitle(lang);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => VideoFormScreen(video: video),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 112,
                  height: 63,
                  child: VideoThumb(url: video.effectiveThumbnail),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (!video.isPublished) StatusChip(l.draft),
                        if (video.isLiveNow) const LiveBadge(),
                        if (video.isReplay) StatusChip(l.replay),
                        if (video.isUpcoming)
                          StatusChip(
                            l.upcoming,
                            color: AppColors.primary,
                            fg: Colors.black,
                          ),
                        if (video.isFeatured)
                          StatusChip(
                            l.featured,
                            color: AppColors.surfaceHigh,
                            fg: AppColors.primary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (action) async {
                  switch (action) {
                    case 'edit':
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => VideoFormScreen(video: video),
                        ),
                      );
                    case 'watch':
                      context.push(Routes.watch(video.id));
                    case 'live':
                      if (await confirmDialog(
                        context,
                        message: l.goLiveConfirm(title),
                        confirm: l.goLive,
                      )) {
                        await repo.goLive(video.id);
                      }
                    case 'end':
                      if (await confirmDialog(
                        context,
                        message: l.endLiveConfirm(title),
                        confirm: l.endLive,
                        destructive: true,
                      )) {
                        await repo.endLive(video.id);
                      }
                    case 'delete':
                      if (await confirmDialog(
                        context,
                        message: l.deleteConfirm(title),
                        confirm: l.delete,
                        destructive: true,
                      )) {
                        await repo.deleteVideo(video.id);
                        if (context.mounted) context.showSnack(l.deleted);
                      }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text(l.editVideo)),
                  if (video.isPublished)
                    PopupMenuItem(value: 'watch', child: Text(l.watchNow)),
                  if (video.type == VideoType.live && !video.isLiveNow)
                    PopupMenuItem(value: 'live', child: Text(l.goLive)),
                  if (video.isLiveNow)
                    PopupMenuItem(value: 'end', child: Text(l.endLive)),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      l.delete,
                      style: const TextStyle(color: AppColors.live),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- categories

class _CategoriesTab extends ConsumerStatefulWidget {
  const _CategoriesTab();

  @override
  ConsumerState<_CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends ConsumerState<_CategoriesTab> {
  List<Category>? _optimistic;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final async = ref.watch(adminCategoriesProvider);
    final videos = ref.watch(adminVideosProvider).value ?? const <Video>[];
    ref.listen(adminCategoriesProvider, (_, _) => _optimistic = null);

    return async.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      error: (_, _) =>
          ErrorState(onRetry: () => ref.invalidate(adminCategoriesProvider)),
      data: (fetched) {
        final cats = _optimistic ?? fetched;
        if (cats.isEmpty) {
          return EmptyState(
            icon: Icons.category_outlined,
            title: l.noCategoriesYet,
          );
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                l.reorderHint,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                itemCount: cats.length,
                onReorderItem: (oldIndex, newIndex) {
                  final list = [...cats];
                  list.insert(newIndex, list.removeAt(oldIndex));
                  setState(() => _optimistic = list);
                  ref.read(adminRepositoryProvider).reorderCategories([
                    for (final c in list) c.id,
                  ]);
                },
                itemBuilder: (_, i) {
                  final c = cats[i];
                  final count = videos
                      .where((v) => v.categoryId == c.id)
                      .length;
                  return Padding(
                    key: ValueKey(c.id),
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.surfaceHigh,
                          child: Icon(
                            categoryIcon(c.icon),
                            color: AppColors.primary,
                          ),
                        ),
                        title: Text(
                          c.localizedName(lang),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '$count · ${c.isVisible ? l.visibleToViewers : l.draft}',
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => CategoryFormScreen(category: c),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: l.delete,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.live,
                              ),
                              onPressed: () async {
                                if (count > 0) {
                                  context.showSnack(
                                    l.categoryHasVideos(count),
                                    error: true,
                                  );
                                  return;
                                }
                                final name = c.localizedName(lang);
                                if (await confirmDialog(
                                  context,
                                  message: l.deleteConfirm(name),
                                  confirm: l.delete,
                                  destructive: true,
                                )) {
                                  await ref
                                      .read(adminRepositoryProvider)
                                      .deleteCategory(c.id);
                                }
                              },
                            ),
                            ReorderableDragStartListener(
                              index: i,
                              child: const Icon(Icons.drag_handle_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------- live

class _LiveTab extends ConsumerWidget {
  const _LiveTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final videos = ref.watch(adminVideosProvider).value ?? const <Video>[];
    final lives = videos.where((v) => v.type == VideoType.live).toList();
    final current = lives.where((v) => v.isLiveNow).firstOrNull;
    final viewers = current == null
        ? null
        : ref.watch(viewerCountProvider(current.id)).value;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: current != null ? AppColors.live : AppColors.outline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (current != null)
                    const LiveBadge(large: true)
                  else
                    const Icon(Icons.sensors_off_rounded),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      current != null ? l.youAreLive : l.notLive,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (viewers != null)
                    Text(
                      l.viewers(viewers),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                ],
              ),
              if (current != null) ...[
                const SizedBox(height: 10),
                Text(
                  current.localizedTitle(lang),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('send_notification'),
                        onPressed: () =>
                            _sendNotification(context, ref, current),
                        icon: const Icon(Icons.notifications_active_outlined),
                        label: Text(l.sendNotification),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        foregroundColor: AppColors.live,
                      ),
                      onPressed: () async {
                        final title = current.localizedTitle(lang);
                        if (await confirmDialog(
                          context,
                          message: l.endLiveConfirm(title),
                          confirm: l.endLive,
                          destructive: true,
                        )) {
                          await ref
                              .read(adminRepositoryProvider)
                              .endLive(current.id);
                        }
                      },
                      child: Text(l.endLive),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(l.liveHowTo, style: const TextStyle(height: 1.6)),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                l.liveVideos,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const VideoFormScreen(initialType: VideoType.live),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.addVideo),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (lives.isEmpty)
          Text(
            l.noLiveVideos,
            style: const TextStyle(color: AppColors.textMuted),
          )
        else
          for (final v in lives)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  v.localizedTitle(lang),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  v.isLiveNow
                                      ? l.live
                                      : (v.isReplay ? l.replay : l.upcoming),
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (v.isLiveNow) const LiveBadge(),
                        ],
                      ),
                      if (!v.isLiveNow) ...[
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          key: Key('go_live_${v.id}'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(42),
                            backgroundColor: AppColors.live,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.sensors_rounded, size: 18),
                          onPressed: () => _goLiveAndNotify(context, ref, v),
                          label: Text(l.goLiveNotify),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  /// One tap: go live + push "360HELM is live now" to everyone.
  Future<void> _goLiveAndNotify(
    BuildContext context,
    WidgetRef ref,
    Video v,
  ) async {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final title = v.localizedTitle(lang);
    final ok = await confirmDialog(
      context,
      message: l.goLiveNotifyConfirm(title),
      confirm: l.goLiveNotify,
    );
    if (!ok || !context.mounted) return;
    final repo = ref.read(adminRepositoryProvider);
    try {
      await repo.goLive(v.id);
      await repo.sendNotification(
        title: l.notifDefaultTitle,
        body: title,
        videoId: v.id,
      );
      if (context.mounted) context.showSnack(l.liveAndNotified);
    } catch (_) {
      if (context.mounted) context.showSnack(l.errorGeneric, error: true);
    }
  }

  Future<void> _sendNotification(
    BuildContext context,
    WidgetRef ref,
    Video live,
  ) async {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _NotifyDialog(
        title: l.notifDefaultTitle,
        body: live.localizedTitle(lang),
      ),
    );
    if (result == null) return;
    try {
      await ref
          .read(adminRepositoryProvider)
          .sendNotification(
            title: result.$1,
            body: result.$2,
            videoId: live.id,
          );
      if (context.mounted) context.showSnack(l.notificationQueued);
    } catch (_) {
      if (context.mounted) context.showSnack(l.errorGeneric, error: true);
    }
  }
}

/// Owns its controllers (disposed after the closing animation).
class _NotifyDialog extends StatefulWidget {
  const _NotifyDialog({required this.title, required this.body});
  final String title;
  final String body;

  @override
  State<_NotifyDialog> createState() => _NotifyDialogState();
}

class _NotifyDialogState extends State<_NotifyDialog> {
  late final _title = TextEditingController(text: widget.title);
  late final _body = TextEditingController(text: widget.body);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.sendNotification),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _title,
            decoration: InputDecoration(labelText: l.notifTitle),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _body,
            maxLines: 3,
            decoration: InputDecoration(labelText: l.notifBody),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('confirm_send'),
          onPressed: () => Navigator.pop(context, (_title.text, _body.text)),
          child: Text(l.send),
        ),
      ],
    );
  }
}
