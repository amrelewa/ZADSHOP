import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/domain/video.dart';
import '../../catalog/domain/video_source.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';
import 'people_admin.dart';

enum _SourceKind { youtube, stream }

/// Create / edit a video or a live stream.
class VideoFormScreen extends ConsumerStatefulWidget {
  const VideoFormScreen({super.key, this.video, this.initialType});
  final Video? video;
  final VideoType? initialType;

  @override
  ConsumerState<VideoFormScreen> createState() => _VideoFormScreenState();
}

class _VideoFormScreenState extends ConsumerState<VideoFormScreen> {
  final _form = GlobalKey<FormState>();
  Video? get _v => widget.video;

  late final _title = TextEditingController(text: _v?.title);
  late final _titleAr = TextEditingController(text: _v?.titleAr);
  late final _desc = TextEditingController(text: _v?.description);
  late final _descAr = TextEditingController(text: _v?.descriptionAr);
  late final _youtube = TextEditingController(text: switch (_v?.source) { YouTubeSource s => s.videoId, _ => '' });
  late final _url = TextEditingController(
    text: switch (_v?.source) { StreamSource s => s.url, MuxSource s => s.url, _ => '' },
  );
  late String? _categoryId = _v?.categoryId;
  late VideoType _type = _v?.type ?? widget.initialType ?? VideoType.recorded;
  late _SourceKind _kind = switch (_v?.source) { StreamSource() || MuxSource() => _SourceKind.stream, _ => _SourceKind.youtube };
  late StereoMode _stereo = _v?.stereo ?? StereoMode.mono;
  late bool _featured = _v?.isFeatured ?? false;
  late bool _published = _v?.isPublished ?? true;
  late List<String> _people = [...?_v?.peopleIds];
  late DateTime? _scheduledAt = _v?.scheduledAt;
  late bool _commentsEnabled = _v?.commentsEnabled ?? true;

  Future<void> _pickSchedule() async {
    final now = DateTime.now();
    final initial = _scheduledAt ?? now.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (time == null) return;
    setState(() => _scheduledAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }
  Uint8List? _thumb;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_title, _titleAr, _desc, _descAr, _youtube, _url]) {
      c.dispose();
    }
    super.dispose();
  }

  VideoSource? _source() => switch (_kind) {
        _SourceKind.youtube => switch (YouTubeSource.parseId(_youtube.text)) { final id? => YouTubeSource(id), null => null },
        _SourceKind.stream => Uri.tryParse(_url.text.trim())?.scheme == 'https' ? StreamSource(_url.text.trim()) : null,
      };

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final source = _source()!;
    setState(() => _saving = true);
    final repo = ref.read(adminRepositoryProvider);
    try {
      var thumbUrl = _v?.thumbnailUrl;
      if (_thumb != null) {
        thumbUrl = await repo.uploadImage(
          folder: 'thumbnails',
          fileName: '${DateTime.now().millisecondsSinceEpoch}.jpg',
          bytes: _thumb!,
        );
      }
      final base = _v ?? Video(id: '', title: '', categoryId: '', source: source, createdAt: DateTime.now());
      // Status follows the type: new lives start "scheduled"; switching an
      // existing video between types resets it to a sensible status.
      final status = switch (_type) {
        VideoType.recorded => VideoStatus.ready,
        VideoType.live => base.type == VideoType.live ? base.status : VideoStatus.scheduled,
      };
      await repo.saveVideo(base.copyWith(
        title: _title.text.trim(),
        titleAr: _titleAr.text.trim(),
        description: _desc.text.trim(),
        descriptionAr: _descAr.text.trim(),
        categoryId: _categoryId,
        type: _type,
        status: status,
        source: source,
        stereo: _stereo,
        isFeatured: _featured,
        isPublished: _published,
        thumbnailUrl: thumbUrl,
        peopleIds: _people,
        commentsEnabled: _commentsEnabled,
        scheduledAt: _type == VideoType.live ? _scheduledAt : null,
        clearSchedule: _type != VideoType.live || _scheduledAt == null,
      ));
      if (!mounted) return;
      context.showSnack(context.l10n.saved);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) context.showSnack(context.l10n.errorGeneric, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(adminCategoriesProvider).value ?? const <Category>[];
    if (_categoryId != null && !categories.any((c) => c.id == _categoryId)) {
      // Category deleted meanwhile, or still loading.
      if (categories.isNotEmpty) _categoryId = null;
    }

    return Scaffold(
      appBar: AppBar(title: Text(_v == null ? l.addVideo : l.editVideo)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SegmentedButton<VideoType>(
              segments: [
                ButtonSegment(value: VideoType.recorded, label: Text(l.typeRecorded), icon: const Icon(Icons.video_library_outlined)),
                ButtonSegment(value: VideoType.live, label: Text(l.typeLive), icon: const Icon(Icons.sensors_rounded)),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            if (_type == VideoType.live) ...[
              const SizedBox(height: 12),
              ListTile(
                key: const Key('video_schedule'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_rounded),
                title: Text(_scheduledAt == null
                    ? l.pickDateTime
                    : '${l.scheduleFor}: ${MaterialLocalizations.of(context).formatMediumDate(_scheduledAt!)} · '
                        '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(_scheduledAt!))}'),
                trailing: _scheduledAt == null
                    ? const Icon(Icons.chevron_right_rounded)
                    : TextButton(onPressed: () => setState(() => _scheduledAt = null), child: Text(l.clearSchedule)),
                onTap: _pickSchedule,
              ),
            ],
            const SizedBox(height: 18),
            TextFormField(
              key: const Key('video_title'),
              controller: _title,
              decoration: InputDecoration(labelText: l.fieldTitle),
              validator: (v) => Validators.required(v)?.text(l),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleAr,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(labelText: l.fieldTitleAr),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(labelText: l.fieldDescription),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descAr,
              minLines: 2,
              maxLines: 5,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(labelText: l.fieldDescriptionAr),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('video_category'),
              initialValue: _categoryId,
              decoration: InputDecoration(labelText: l.fieldCategory),
              items: [
                for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.localizedName(lang))),
              ],
              onChanged: (v) => setState(() => _categoryId = v),
              validator: (v) => v == null ? (categories.isEmpty ? l.noCategoriesYet : l.errorRequired) : null,
            ),
            const SizedBox(height: 22),
            PeoplePicker(selected: _people, onChanged: (v) => setState(() => _people = v)),
            const SizedBox(height: 22),
            Text(l.sourceLabel, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<_SourceKind>(
              segments: [
                ButtonSegment(value: _SourceKind.youtube, label: Text(l.sourceYoutube), icon: const Icon(Icons.smart_display_outlined)),
                ButtonSegment(value: _SourceKind.stream, label: Text(l.sourceStream), icon: const Icon(Icons.dns_outlined)),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
            const SizedBox(height: 12),
            if (_kind == _SourceKind.youtube)
              TextFormField(
                key: const Key('video_youtube'),
                controller: _youtube,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: l.youtubeField, hintText: 'https://youtube.com/live/…'),
                validator: (v) => YouTubeSource.parseId(v ?? '') == null ? l.youtubeInvalid : null,
              )
            else ...[
              TextFormField(
                controller: _url,
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(labelText: l.streamUrl, hintText: 'https://…/master.m3u8'),
                validator: (v) => Uri.tryParse(v?.trim() ?? '')?.scheme == 'https' ? null : l.urlInvalid,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<StereoMode>(
                initialValue: _stereo,
                decoration: InputDecoration(labelText: l.stereoLabel),
                items: [
                  DropdownMenuItem(value: StereoMode.mono, child: Text(l.stereoMono)),
                  DropdownMenuItem(value: StereoMode.topBottom, child: Text(l.stereoTopBottom)),
                  DropdownMenuItem(value: StereoMode.leftRight, child: Text(l.stereoLeftRight)),
                ],
                onChanged: (v) => setState(() => _stereo = v ?? StereoMode.mono),
              ),
            ],
            const SizedBox(height: 22),
            ImagePickTile(
              label: l.thumbnail,
              bytes: _thumb,
              url: _v?.effectiveThumbnail ??
                  switch (YouTubeSource.parseId(_youtube.text)) { final id? => YouTubeSource(id).thumbnailUrl, null => null },
              hint: _kind == _SourceKind.youtube ? l.thumbnailAuto : null,
              onPick: () async {
                final b = await pickImageBytes();
                if (b != null) setState(() => _thumb = b);
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.featuredSwitch),
              value: _featured,
              onChanged: (v) => setState(() => _featured = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.allowComments),
              value: _commentsEnabled,
              onChanged: (v) => setState(() => _commentsEnabled = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.publishedSwitch),
              subtitle: Text(l.publishedHint),
              value: _published,
              onChanged: (v) => setState(() => _published = v),
            ),
            const SizedBox(height: 20),
            GradientButton(key: const Key('video_save'), label: l.save, loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
