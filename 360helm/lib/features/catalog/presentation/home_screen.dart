import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/helm_logo.dart';
import '../../auth/presentation/auth_providers.dart';
import 'catalog_providers.dart';
import 'widgets/async_states.dart';
import 'widgets/category_row.dart';
import 'widgets/featured_carousel.dart';
import 'widgets/live_now_banner.dart';
import 'widgets/person_widgets.dart';
import 'widgets/upcoming_banner.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final videosAsync = ref.watch(publishedVideosProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final live = ref.watch(liveNowProvider);
    final featured = ref.watch(featuredVideosProvider);
    final upcoming = ref.watch(nextUpcomingProvider);
    final isAdmin = ref.watch(isAdminProvider).value ?? false;

    Widget body;
    if (videosAsync.hasError || categoriesAsync.hasError) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorState(onRetry: () {
          ref.invalidate(publishedVideosProvider);
          ref.invalidate(categoriesProvider);
        }),
      );
    } else if (!videosAsync.hasValue || !categoriesAsync.hasValue) {
      body = const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    } else {
      final rows = [
        for (final c in categoriesAsync.value!)
          if (ref.watch(videosByCategoryProvider(c.id)).isNotEmpty)
            CategoryRow(category: c, videos: ref.watch(videosByCategoryProvider(c.id))),
      ];
      if (live == null && upcoming == null && featured.isEmpty && rows.isEmpty) {
        body = SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.threesixty_rounded,
            title: l.noContentTitle,
            body: isAdmin ? l.noContentAdminBody : l.noContentBody,
            action: isAdmin
                ? FilledButton.icon(
                    onPressed: () => context.push(Routes.admin),
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: Text(l.adminPanel),
                  )
                : null,
          ),
        );
      } else {
        body = SliverList.list(
          children: [
            if (live != null) LiveNowBanner(video: live),
            if (upcoming != null) UpcomingBanner(video: upcoming),
            if (featured.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 10),
                child: Text(l.featured,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
              FeaturedCarousel(videos: featured),
            ],
            ...rows.take(1),
            if (ref.watch(featuredPeopleProvider).isNotEmpty)
              PeopleRow(title: l.artistsAndBrands, people: ref.watch(featuredPeopleProvider)),
            ...rows.skip(1),
            const SizedBox(height: 32),
          ],
        );
      }
    }

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(publishedVideosProvider);
          ref.invalidate(categoriesProvider);
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              backgroundColor: AppColors.background.withValues(alpha: 0.92),
              title: const HelmLogo(width: 130),
              actions: [
                if (isAdmin)
                  IconButton(
                    tooltip: l.adminPanel,
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    onPressed: () => context.push(Routes.admin),
                  ),
                IconButton(
                  tooltip: l.search,
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => context.go(Routes.search),
                ),
              ],
            ),
            body,
          ],
        ),
      ),
    );
  }
}
