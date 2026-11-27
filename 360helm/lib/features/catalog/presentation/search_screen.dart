import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/l10n_ext.dart';
import 'catalog_providers.dart';
import 'widgets/async_states.dart';
import 'widgets/video_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final q = _query.text.trim();
    final results = searchVideos(
      ref.watch(publishedVideosProvider).value ?? const [],
      ref.watch(categoriesProvider).value ?? const [],
      q,
      people: ref.watch(peopleProvider).value ?? const [],
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: TextField(
          key: const Key('search_field'),
          controller: _query,
          autofocus: false,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: l.searchHint,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: q.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(_query.clear),
                  ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
      body: q.isEmpty
          ? EmptyState(icon: Icons.travel_explore_rounded, title: l.searchPrompt)
          : results.isEmpty
              ? EmptyState(icon: Icons.search_off_rounded, title: l.searchEmpty(q))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.98,
                  ),
                  itemCount: results.length,
                  itemBuilder: (_, i) => VideoCard(video: results[i]),
                ),
    );
  }
}
