import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/person.dart';
import 'video_thumb.dart';

IconData personTypeIcon(PersonType t) => switch (t) {
      PersonType.artist => Icons.mic_external_on_rounded,
      PersonType.band => Icons.groups_rounded,
      PersonType.person => Icons.person_rounded,
      PersonType.company => Icons.business_rounded,
    };

String personTypeLabel(AppLocalizations l, PersonType t) => switch (t) {
      PersonType.artist => l.typeArtist,
      PersonType.band => l.typeBand,
      PersonType.person => l.typePerson,
      PersonType.company => l.typeCompany,
    };

/// Round photo (or type icon) with a brand-green ring.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.person, this.size = 64});
  final Person person;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2.5),
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.brandGradient),
        child: ClipOval(
          child: ColoredBox(
            color: AppColors.surfaceHigh,
            child: person.photoUrl == null
                ? Icon(personTypeIcon(person.type), color: AppColors.primary, size: size * 0.45)
                : VideoThumb(url: person.photoUrl),
          ),
        ),
      );
}

/// Horizontal row of people on Home.
class PeopleRow extends StatelessWidget {
  const PeopleRow({super.key, required this.title, required this.people});
  final String title;
  final List<Person> people;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 10),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        ),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: people.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, i) {
              final p = people[i];
              return InkWell(
                key: Key('person_${p.id}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.push(Routes.person(p.id)),
                child: SizedBox(
                  width: 76,
                  child: Column(children: [
                    PersonAvatar(person: p, size: 68),
                    const SizedBox(height: 6),
                    Text(p.localizedName(lang),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
