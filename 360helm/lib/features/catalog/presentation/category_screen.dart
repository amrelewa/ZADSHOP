import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/l10n_ext.dart';
import 'catalog_providers.dart';
import 'widgets/async_states.dart';
import 'widgets/category_icons.dart';
import 'widgets/video_card.dart';
import 'widgets/video_thumb.dart';

class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({super.key, required this.categoryId});
  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    final category = ref.watch(categoryByIdProvider(categoryId));
    final videos = ref.watch(videosByCategoryProvider(categoryId));
    final title = category?.localizedName(lang) ?? '';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: category?.coverUrl != null ? 180 : null,
            title: Text(title),
            flexibleSpace: category?.coverUrl == null
                ? null
                : FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        VideoThumb(url: category!.coverUrl),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x66000000), Color(0xFF07090D)],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          if (videos.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(icon: categoryIcon(category?.icon ?? ''), title: context.l10n.categoryEmpty),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 260,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.98,
                ),
                itemCount: videos.length,
                itemBuilder: (_, i) => VideoCard(video: videos[i]),
              ),
            ),
        ],
      ),
    );
  }
}
