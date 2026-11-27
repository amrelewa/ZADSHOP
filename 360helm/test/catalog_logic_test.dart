import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/demo/demo_catalog.dart';
import 'package:helm360/features/catalog/presentation/catalog_providers.dart';

void main() {
  late DemoCatalog store;
  late ProviderContainer c;

  setUp(() async {
    store = DemoCatalog();
    c = ProviderContainer(overrides: [catalogRepositoryProvider.overrideWithValue(store)]);
    c.listen(publishedVideosProvider, (_, _) {});
    c.listen(categoriesProvider, (_, _) {});
    c.listen(peopleProvider, (_, _) {});
    await c.read(publishedVideosProvider.future);
    await c.read(categoriesProvider.future);
    await c.read(peopleProvider.future);
  });
  tearDown(() => c.dispose());

  test('live now + featured', () {
    expect(c.read(liveNowProvider)?.id, 'live1');
    expect(c.read(featuredVideosProvider).map((v) => v.id), containsAll(['c2', 'car1', 't1']));
    expect(c.read(featuredVideosProvider).any((v) => v.isLiveNow), isFalse);
  });

  test('category rows put the live video first', () {
    expect(c.read(videosByCategoryProvider('concerts')).first.id, 'live1');
  });

  test('ending a live turns it into a replay and removes the banner', () async {
    await store.endLive('live1');
    await Future<void>.delayed(Duration.zero);
    expect(c.read(liveNowProvider), isNull);
    expect(c.read(videoByIdProvider('live1'))!.isReplay, isTrue);
  });

  test('drafts never reach viewers', () async {
    final v = c.read(videoByIdProvider('car2'))!;
    await store.saveVideo(v.copyWith(isPublished: false));
    await Future<void>.delayed(Duration.zero);
    expect(c.read(videoByIdProvider('car2')), isNull);
  });

  group('people', () {
    test('videos of a person + people of a video', () {
      expect(c.read(videosByPersonProvider('p_riders')).map((v) => v.id).toSet(), {'car1', 'car2'});
      expect(c.read(peopleOfVideoProvider('live1')).map((p) => p.name), ['Nova Band', 'Layla']);
    });
    test('home row lists people who appear in published videos, most videos first', () {
      final ids = c.read(featuredPeopleProvider).map((p) => p.id).toList();
      expect(ids.first, isIn(['p_nova', 'p_layla', 'p_riders']));
      expect(ids, containsAll(['p_build']));
    });
    test('deleting a person removes them from every video', () async {
      await store.deletePerson('p_layla');
      await Future<void>.delayed(Duration.zero);
      expect(c.read(videoByIdProvider('live1'))!.peopleIds, ['p_nova']);
      expect(c.read(personByIdProvider('p_layla')), isNull);
    });
  });

  group('search', () {
    List<String> q(String s) => searchVideos(
          c.read(publishedVideosProvider).value!,
          c.read(categoriesProvider).value!,
          s,
          people: c.read(peopleProvider).value!,
        ).map((v) => v.id).toList();

    test('finds videos by artist / company name (English and Arabic)', () {
      expect(q('layla').toSet(), {'live1', 'c2'});
      expect(q('ليلى').toSet(), {'live1', 'c2'});
      expect(q('riders').toSet(), {'car1', 'car2'});
    });

    test('english, case-insensitive, all words', () {
      expect(q('DESERT sunset'), ['car1']);
    });
    test('arabic with letter variants (أ/ا, ة/ه)', () {
      expect(q('الصحراء'), contains('car1'));
      expect(q('حفله'), containsAll(['live1'])); // matches "حفلة"
    });
    test('matches category names', () {
      expect(q('cars').toSet(), {'car1', 'car2', 'car3'});
    });
    test('empty query → nothing', () => expect(q('   '), isEmpty));
  });
}
