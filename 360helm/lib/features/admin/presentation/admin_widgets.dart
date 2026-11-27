import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../catalog/presentation/widgets/video_thumb.dart';

Future<bool> confirmDialog(BuildContext context, {required String message, required String confirm, bool destructive = false}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(context.l10n.cancel)),
        FilledButton(
          style: destructive ? FilledButton.styleFrom(backgroundColor: AppColors.live, foregroundColor: Colors.white) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Picks an image from the gallery, resized for the web (≤1600 px, JPEG 85).
Future<Uint8List?> pickImageBytes() async {
  final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
  return x?.readAsBytes();
}

/// 16:9 image picker tile showing the current image (bytes or URL).
class ImagePickTile extends StatelessWidget {
  const ImagePickTile({super.key, required this.label, required this.onPick, this.bytes, this.url, this.hint});

  final String label;
  final String? hint;
  final Uint8List? bytes;
  final String? url;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    Widget? preview;
    if (bytes != null) {
      preview = Image.memory(bytes!, fit: BoxFit.cover);
    } else if (url != null && url!.isNotEmpty) {
      preview = VideoThumb(url: url);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.outline),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(fit: StackFit.expand, children: [
                ?preview,
                Align(
                  alignment: preview == null ? Alignment.center : AlignmentDirectional.bottomEnd,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Chip(
                      avatar: const Icon(Icons.image_outlined, size: 18),
                      label: Text(context.l10n.chooseImage),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: 6),
          Text(hint!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted)),
        ],
      ],
    );
  }
}

/// Small coloured status chip.
class StatusChip extends StatelessWidget {
  const StatusChip(this.text, {super.key, this.color = AppColors.outline, this.fg = AppColors.textSecondary});
  final String text;
  final Color color;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
      );
}
