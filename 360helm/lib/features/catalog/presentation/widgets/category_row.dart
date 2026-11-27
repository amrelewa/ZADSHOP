import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/l10n_ext.dart';
import '../../domain/category.dart';
import '../../domain/video.dart';
import 'category_icons.dart';
import 'video_card.dart';

/// Netflix-style row: category title + horizontally scrolling cards.
class CategoryRow extends StatelessWidget {
  const CategoryRow({super.key, required this.category, required this.videos});

  final Category category;
  final List<Video> videos;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 4, 8),
          child: Row(
            children: [
              Icon(categoryIcon(category.icon), size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(category.localizedName(lang),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
              TextButton(
                key: Key('see_all_${category.id}'),
                onPressed: () => context.push(Routes.category(category.id)),
                child: Text(context.l10n.seeAll),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: videos.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => VideoCard(video: videos[i], width: 200),
          ),
        ),
      ],
    );
  }
}
