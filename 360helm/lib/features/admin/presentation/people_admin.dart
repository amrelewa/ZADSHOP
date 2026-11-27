import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../catalog/domain/person.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../catalog/presentation/widgets/async_states.dart';
import '../../catalog/presentation/widgets/person_widgets.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';
import 'person_form_screen.dart';

/// Admin → People & brands.
class PeopleTab extends ConsumerWidget {
  const PeopleTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final people = ref.watch(peopleProvider);
    final videos = ref.watch(adminVideosProvider).value ?? const [];
    return people.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (_, _) => ErrorState(onRetry: () => ref.invalidate(peopleProvider)),
      data: (list) => list.isEmpty
          ? EmptyState(icon: Icons.groups_outlined, title: l.noPeopleYet, body: l.featuringHint)
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final p = list[i];
                final count = videos.where((v) => v.peopleIds.contains(p.id)).length;
                return Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: PersonAvatar(person: p, size: 44),
                    title: Text(p.localizedName(lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${personTypeLabel(l, p.type)} · ${l.videosCount(count)}'),
                    onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PersonFormScreen(person: p))),
                    trailing: IconButton(
                      tooltip: l.delete,
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.live),
                      onPressed: () async {
                        final name = p.localizedName(lang);
                        if (await confirmDialog(context, message: l.deletePersonConfirm(name), confirm: l.delete, destructive: true)) {
                          await ref.read(adminRepositoryProvider).deletePerson(p.id);
                        }
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// Video form field: chips of selected people + "Add" (pick or create).
class PeoplePicker extends ConsumerWidget {
  const PeoplePicker({super.key, required this.selected, required this.onChanged});
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final all = ref.watch(peopleProvider).value ?? const <Person>[];
    final byId = {for (final p in all) p.id: p};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.featuringOptional, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(l.featuringHint, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final id in selected)
            if (byId[id] case final p?)
              InputChip(
                avatar: Icon(personTypeIcon(p.type), size: 18),
                label: Text(p.localizedName(lang)),
                onDeleted: () => onChanged(selected.where((x) => x != id).toList()),
              ),
          ActionChip(
            key: const Key('add_people'),
            avatar: const Icon(Icons.add_rounded, size: 18),
            label: Text(l.addPeople),
            onPressed: () async {
              final result = await showModalBottomSheet<List<String>>(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppColors.surface,
                showDragHandle: true,
                builder: (_) => _PickSheet(initial: selected),
              );
              if (result != null) onChanged(result);
            },
          ),
        ]),
      ],
    );
  }
}

class _PickSheet extends ConsumerStatefulWidget {
  const _PickSheet({required this.initial});
  final List<String> initial;

  @override
  ConsumerState<_PickSheet> createState() => _PickSheetState();
}

class _PickSheetState extends ConsumerState<_PickSheet> {
  late final List<String> _selected = [...widget.initial];
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final all = (ref.watch(peopleProvider).value ?? const <Person>[])
        .where((p) => '${p.name} ${p.nameAr ?? ''}'.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(children: [
              Expanded(child: Text(l.selectPeople, style: Theme.of(context).textTheme.titleMedium)),
              FilledButton(
                key: const Key('people_done'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: () => Navigator.pop(context, _selected),
                child: Text(l.done),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(hintText: l.search, prefixIcon: const Icon(Icons.search_rounded)),
            ),
          ),
          ListTile(
            key: const Key('people_new'),
            leading: const CircleAvatar(backgroundColor: AppColors.primary, child: Icon(Icons.add_rounded, color: Colors.black)),
            title: Text(l.newPerson),
            onTap: () async {
              final id = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const PersonFormScreen()));
              if (id != null) setState(() => _selected.add(id));
            },
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(children: [
              for (final p in all)
                CheckboxListTile(
                  key: Key('pick_${p.id}'),
                  value: _selected.contains(p.id),
                  onChanged: (v) => setState(() => v == true ? _selected.add(p.id) : _selected.remove(p.id)),
                  secondary: PersonAvatar(person: p, size: 40),
                  title: Text(p.localizedName(lang)),
                  subtitle: Text(personTypeLabel(l, p.type)),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
