/// Who appears in a video: an artist, a band, a person or a company.
/// Firestore `people/{id}`, managed by the admin; videos reference them via
/// `videos/{id}.peopleIds` (optional).
enum PersonType { artist, band, person, company }

class Person {
  const Person({required this.id, required this.name, this.nameAr, this.type = PersonType.artist, this.photoUrl});

  final String id;
  final String name;
  final String? nameAr;
  final PersonType type;
  final String? photoUrl;

  String localizedName(String languageCode) =>
      languageCode == 'ar' && (nameAr?.trim().isNotEmpty ?? false) ? nameAr! : name;

  Person copyWith({String? id, String? name, String? nameAr, PersonType? type, String? photoUrl}) => Person(
        id: id ?? this.id,
        name: name ?? this.name,
        nameAr: nameAr ?? this.nameAr,
        type: type ?? this.type,
        photoUrl: photoUrl ?? this.photoUrl,
      );
}
