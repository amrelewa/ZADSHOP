import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../admin/presentation/admin_widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../catalog/domain/video.dart';
import '../../catalog/presentation/widgets/badges.dart';
import '../domain/engagement.dart';
import 'engagement_providers.dart';

// ---------------------------------------------------------------- actions

/// Vertical Like / Comments / Share column on the player (TikTok-style).
class EngagementBar extends ConsumerStatefulWidget {
  const EngagementBar({super.key, required this.video, required this.onComments});
  final Video video;
  final VoidCallback onComments;

  @override
  ConsumerState<EngagementBar> createState() => _EngagementBarState();
}

class _EngagementBarState extends ConsumerState<EngagementBar> {
  final _hearts = GlobalKey<_FloatingHeartsState>();

  Future<void> _toggleLike() async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final liked = ref.read(likedProvider(widget.video.id)).value ?? false;
    if (!liked) _hearts.currentState?.burst();
    try {
      await ref.read(engagementRepositoryProvider).setLiked(videoId: widget.video.id, uid: uid, liked: !liked);
    } catch (_) {
      if (mounted) context.showSnack(context.l10n.errorGeneric, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final stats = ref.watch(videoStatsProvider(widget.video.id)).value ?? const VideoStats();
    final liked = ref.watch(likedProvider(widget.video.id)).value ?? false;
    return Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
      Positioned(bottom: 120, child: FloatingHearts(key: _hearts)),
      Column(mainAxisSize: MainAxisSize.min, children: [
        _Action(
          key: const Key('btn_like'),
          icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: liked ? AppColors.live : Colors.white,
          label: compactCount(stats.likes),
          tooltip: l.like,
          onTap: _toggleLike,
        ),
        const SizedBox(height: 14),
        _Action(
          key: const Key('btn_comments'),
          icon: Icons.chat_bubble_rounded,
          label: compactCount(stats.comments),
          tooltip: l.commentsLabel,
          onTap: widget.onComments,
        ),
        const SizedBox(height: 14),
        _Action(
          key: const Key('btn_share'),
          icon: Icons.reply_rounded,
          flipIcon: true,
          label: compactCount(stats.shares),
          tooltip: l.share,
          onTap: () => shareVideo(context, ref, widget.video),
        ),
      ]),
    ]);
  }
}

class _Action extends StatelessWidget {
  const _Action({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.color = Colors.white,
    this.flipIcon = false,
  });
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;
  final bool flipIcon;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkResponse(
          onTap: onTap,
          radius: 30,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(color: Color(0x66000000), shape: BoxShape.circle),
              child: Transform.flip(
                flipX: flipIcon,
                child: Icon(icon, color: color, size: 26),
              ),
            ),
            const SizedBox(height: 3),
            Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700, shadows: [
                  Shadow(blurRadius: 4, color: Colors.black54),
                ])),
          ]),
        ),
      );
}

/// Share a video. Uses the phone's share sheet; when that isn't available
/// (web, sandboxed pages, rare devices) the link is copied instead, and if even
/// the clipboard is blocked the link is shown in a dialog to copy by hand.
/// The tap never silently does nothing.
Future<void> shareVideo(BuildContext context, WidgetRef ref, Video video) async {
  final l = context.l10n;
  final lang = Localizations.localeOf(context).languageCode;
  final url = '${AppConfig.shareBaseUrl}/${video.id}';
  final text = l.shareText(video.localizedTitle(lang), url);
  final repo = ref.read(engagementRepositoryProvider);

  // Browsers: the Web Share API is often unavailable or blocked, so copy the
  // link right away (still inside the tap, which the clipboard requires).
  if (kIsWeb) {
    await _copyLink(context, url);
    await repo.recordShare(video.id).catchError((_) {});
    return;
  }

  try {
    final result = await SharePlus.instance.share(ShareParams(text: text, subject: video.localizedTitle(lang)));
    if (result.status == ShareResultStatus.unavailable) {
      if (context.mounted) await _copyLink(context, url);
    }
    if (result.status != ShareResultStatus.dismissed) {
      await repo.recordShare(video.id).catchError((_) {});
    }
  } catch (_) {
    if (context.mounted) await _copyLink(context, url);
    await repo.recordShare(video.id).catchError((_) {});
  }
}

Future<void> _copyLink(BuildContext context, String url) async {
  final l = context.l10n;
  try {
    // Some browsers reject the copy without ever answering; don't wait forever.
    await Clipboard.setData(ClipboardData(text: url)).timeout(const Duration(seconds: 2));
    if (context.mounted) context.showSnack(l.linkCopied);
  } catch (_) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.shareThisVideo),
        content: SelectableText(url, key: const Key('share_link_text')),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(l.done))],
      ),
    );
  }
}

// ---------------------------------------------------------------- hearts

/// Hearts that float up and fade (like burst on Like).
class FloatingHearts extends StatefulWidget {
  const FloatingHearts({super.key});

  @override
  State<FloatingHearts> createState() => _FloatingHeartsState();
}

class _FloatingHeartsState extends State<FloatingHearts> with TickerProviderStateMixin {
  final _rnd = math.Random();
  final _items = <(AnimationController, double, Color)>[];

  void burst() {
    for (var i = 0; i < 6; i++) {
      final c = AnimationController(vsync: this, duration: Duration(milliseconds: 1300 + _rnd.nextInt(600)));
      final item = (c, _rnd.nextDouble() * 50 - 25, [AppColors.live, AppColors.primary, Colors.white][_rnd.nextInt(3)]);
      setState(() => _items.add(item));
      Future<void>.delayed(Duration(milliseconds: i * 90), () {
        if (!mounted) return;
        c.forward().whenComplete(() {
          if (!mounted) return;
          setState(() => _items.remove(item));
          c.dispose();
        });
      });
    }
  }

  @override
  void dispose() {
    for (final i in _items) {
      i.$1.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: SizedBox(
          width: 80,
          height: 220,
          child: Stack(clipBehavior: Clip.none, children: [
            for (final (c, drift, color) in _items)
              AnimatedBuilder(
                animation: c,
                builder: (_, _) {
                  final t = Curves.easeOut.transform(c.value);
                  return Positioned(
                    left: 28 + drift * t + math.sin(t * 6) * 8,
                    bottom: t * 200,
                    child: Opacity(
                      opacity: (1 - t).clamp(0, 1),
                      child: Transform.scale(scale: 0.6 + t * 0.6, child: Icon(Icons.favorite_rounded, color: color, size: 26)),
                    ),
                  );
                },
              ),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- comments

/// Text field + send with a short cooldown (anti-spam) and 300-char limit.
class CommentComposer extends ConsumerStatefulWidget {
  const CommentComposer({super.key, required this.video, this.dense = false});
  final Video video;
  final bool dense;

  @override
  ConsumerState<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends ConsumerState<CommentComposer> {
  final _text = TextEditingController();
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = context.l10n;
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    if (DateTime.now().difference(_last) < const Duration(seconds: 3)) {
      context.showSnack(l.commentTooFast);
      return;
    }
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    final profile = ref.read(userProfileProvider).value;
    setState(() => _sending = true);
    try {
      await ref.read(engagementRepositoryProvider).addComment(
            videoId: widget.video.id,
            uid: user.uid,
            authorName: profile?.displayName ?? user.bestName,
            authorPhoto: profile?.photoUrl ?? user.photoUrl,
            text: text.length > Comment.maxLength ? text.substring(0, Comment.maxLength) : text,
          );
      _last = DateTime.now();
      _text.clear();
    } catch (_) {
      if (mounted) context.showSnack(l.errorGeneric, error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (!widget.video.commentsEnabled) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Text(l.commentsOff, style: const TextStyle(color: Colors.white70)),
      );
    }
    return Row(children: [
      Expanded(
        child: TextField(
          key: const Key('comment_input'),
          controller: _text,
          maxLength: Comment.maxLength,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _send(),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            counterText: '',
            isDense: widget.dense,
            hintText: l.saySomething,
            hintStyle: const TextStyle(color: Colors.white60),
            filled: true,
            fillColor: const Color(0x66000000),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      IconButton.filled(
        key: const Key('comment_send'),
        style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.black),
        onPressed: _sending ? null : _send,
        icon: const Icon(Icons.send_rounded),
      ),
    ]);
  }
}

class CommentTile extends ConsumerWidget {
  const CommentTile({super.key, required this.videoId, required this.comment, this.overlay = false});
  final String videoId;
  final Comment comment;

  /// Compact style over the live video.
  final bool overlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final mine = ref.watch(currentUidProvider) == comment.uid;
    final admin = ref.watch(isAdminProvider).value ?? false;
    final initial = comment.authorName.isEmpty ? '?' : comment.authorName.characters.first.toUpperCase();
    return GestureDetector(
      onLongPress: mine || admin
          ? () async {
              if (await confirmDialog(context, message: '${l.deleteComment}?', confirm: l.delete, destructive: true)) {
                await ref.read(engagementRepositoryProvider).deleteComment(videoId: videoId, commentId: comment.id);
              }
            }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: overlay ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6) : const EdgeInsets.symmetric(vertical: 6),
        decoration: overlay ? BoxDecoration(color: const Color(0x59000000), borderRadius: BorderRadius.circular(14)) : null,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
            radius: overlay ? 11 : 16,
            backgroundColor: AppColors.surfaceHigh,
            foregroundImage: comment.authorPhoto == null ? null : NetworkImage(comment.authorPhoto!),
            child: Text(initial, style: TextStyle(fontSize: overlay ? 11 : 14, color: AppColors.textPrimary)),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: '${comment.authorName}  ',
                  style: TextStyle(fontWeight: FontWeight.w800, color: overlay ? AppColors.primary : AppColors.textPrimary),
                ),
                TextSpan(text: comment.text, style: TextStyle(color: overlay ? Colors.white : AppColors.textSecondary)),
              ]),
              style: TextStyle(fontSize: overlay ? 13 : 14, height: 1.35),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Live chat over the video: the latest messages, newest at the bottom.
class LiveChatOverlay extends ConsumerWidget {
  const LiveChatOverlay({super.key, required this.video});
  final Video video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comments = ref.watch(commentsProvider(video.id)).value ?? const <Comment>[];
    final recent = comments.length > 6 ? comments.sublist(comments.length - 6) : comments;
    return Column(
      key: const Key('live_chat'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShaderMask(
          // Fade the oldest messages out at the top.
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.white],
            stops: [0, 0.3],
          ).createShader(r),
          blendMode: BlendMode.dstIn,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: ListView(
              shrinkWrap: true,
              reverse: true,
              padding: EdgeInsets.zero,
              children: [
                for (final c in recent.reversed) CommentTile(videoId: video.id, comment: c, overlay: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        CommentComposer(video: video, dense: true),
      ],
    );
  }
}

/// Bottom sheet with all comments (recorded videos / replays).
Future<void> showCommentsSheet(BuildContext context, Video video) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: SizedBox(height: MediaQuery.sizeOf(sheet).height * 0.6, child: _CommentsSheet(video: video)),
      ),
    );

class _CommentsSheet extends ConsumerWidget {
  const _CommentsSheet({required this.video});
  final Video video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final comments = ref.watch(commentsProvider(video.id)).value ?? const <Comment>[];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(children: [
          Text(l.commentsLabel, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: 8),
          Text('${comments.length}', style: const TextStyle(color: AppColors.textMuted)),
        ]),
      ),
      const Divider(height: 1),
      Expanded(
        child: comments.isEmpty
            ? Center(child: Text(l.noCommentsYet, style: const TextStyle(color: AppColors.textMuted)))
            : ListView(
                reverse: true,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [for (final c in comments.reversed) CommentTile(videoId: video.id, comment: c)],
              ),
      ),
      Padding(padding: const EdgeInsets.all(12), child: CommentComposer(video: video)),
    ]);
  }
}

/// Ticks every second (countdowns).
class Ticker extends StatefulWidget {
  const Ticker({super.key, required this.builder});
  final WidgetBuilder builder;

  @override
  State<Ticker> createState() => _TickerState();
}

class _TickerState extends State<Ticker> {
  late final Timer _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
