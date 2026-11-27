import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import 'catalog_providers.dart';
import 'widgets/async_states.dart';
import 'widgets/person_widgets.dart';
import 'widgets/video_card.dart';

/// An artist / band / person / company and all their published videos.
class PersonScreen extends ConsumerWidget {
  const PersonScreen({super.key, required this.personId});
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final person = ref.watch(personByIdProvider(personId));
    final videos = ref.watch(videosByPersonProvider(personId));
    if (person == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ref.watch(peopleProvider).isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : EmptyState(icon: Icons.person_off_outlined, title: l.videoUnavailable),
      );
    }
    return Scaffold(
      appBar: AppBar(),
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Column(children: [
            PersonAvatar(person: person, size: 112),
            const SizedBox(height: 14),
            Text(person.localizedName(lang), style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(personTypeIcon(person.type), size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Text('${personTypeLabel(l, person.type)} · ${l.videosCount(videos.length)}',
                  style: const TextStyle(color: AppColors.textSecondary)),
            ]),
            const SizedBox(height: 16),
          ]),
        ),
        if (videos.isEmpty)
          SliverFillRemaining(hasScrollBody: false, child: EmptyState(icon: Icons.video_library_outlined, title: l.categoryEmpty))
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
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
      ]),
    );
  }
}
