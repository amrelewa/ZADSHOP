/// Firestore `categories/{id}`. Created and ordered by the admin.
class Category {
  const Category({
    required this.id,
    required this.nameEn,
    this.nameAr,
    this.icon = 'category',
    this.coverUrl,
    this.order = 0,
    this.isVisible = true,
  });

  final String id;
  final String nameEn;
  final String? nameAr;

  /// Key into `categoryIcons` (presentation), e.g. `music`, `car`.
  final String icon;
  final String? coverUrl;
  final int order;
  final bool isVisible;

  String localizedName(String languageCode) =>
      languageCode == 'ar' && (nameAr?.trim().isNotEmpty ?? false) ? nameAr! : nameEn;

  Category copyWith({String? id, String? nameEn, String? nameAr, String? icon, String? coverUrl, int? order, bool? isVisible}) =>
      Category(
        id: id ?? this.id,
        nameEn: nameEn ?? this.nameEn,
        nameAr: nameAr ?? this.nameAr,
        icon: icon ?? this.icon,
        coverUrl: coverUrl ?? this.coverUrl,
        order: order ?? this.order,
        isVisible: isVisible ?? this.isVisible,
      );
}
