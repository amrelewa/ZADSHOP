import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../features/admin/domain/admin_repository.dart';
import '../features/admin/domain/managed_user.dart';
import '../features/admin/domain/users_repository.dart';
import '../features/catalog/domain/catalog_repository.dart';
import '../features/catalog/domain/category.dart';
import '../features/catalog/domain/person.dart';
import '../features/catalog/domain/video.dart';
import '../features/catalog/domain/video_source.dart';
import '../features/engagement/domain/engagement.dart';
import '../features/profile/data/avatar_storage.dart';
import '../features/profile/domain/user_profile.dart';

/// In-memory catalog + admin + presence for the web preview and tests.
/// Every change is visible immediately to every screen, like Firestore.
class DemoCatalog
    implements CatalogRepository, AdminRepository, PresenceRepository, UsersRepository, EngagementRepository, AvatarStorage {
  /// [liveChat]: fake viewers keep chatting on the live video (web preview).
  DemoCatalog({bool seed = true, this.liveChat = false}) {
    if (seed) _seed();
  }

  final bool liveChat;

  final _categories = <Category>[];
  final _people = <Person>[];
  final _people$ = StreamController<List<Person>>.broadcast();
  final _videos = <Video>[];
  final _cats$ = StreamController<List<Category>>.broadcast();
  final _vids$ = StreamController<List<Video>>.broadcast();
  final List<({String title, String body, String? videoId})> sentNotifications = [];
  int _ids = 100;

  /// Last video saved through the admin API (handy in tests).
  Video? lastSaved;

  Video? byId(String id) => _videos.where((v) => v.id == id).firstOrNull;

  String _id() => 'd${_ids++}';

  void _emit() {
    _cats$.add(_sortedCategories());
    _vids$.add(_sortedVideos());
  }

  List<Category> _sortedCategories() => [..._categories]..sort((a, b) => a.order.compareTo(b.order));
  List<Video> _sortedVideos() => [..._videos]..sort((a, b) => b.sortDate.compareTo(a.sortDate));

  Stream<T> _watch<T>(T Function() now, Stream<T> changes) async* {
    yield now();
    yield* changes;
  }

  // ------------------------------------------------------------ catalog
  @override
  Stream<List<Category>> watchCategories() => _watch(_sortedCategories, _cats$.stream);

  @override
  Stream<List<Video>> watchPublishedVideos() => _watch(
        () => _sortedVideos().where((v) => v.isPublished).toList(),
        _vids$.stream.map((l) => l.where((v) => v.isPublished).toList()),
      );

  List<Person> _sortedPeople() => [..._people]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  @override
  Stream<List<Person>> watchPeople() => _watch(_sortedPeople, _people$.stream);

  // ------------------------------------------------------------ admin
  @override
  Stream<List<Category>> watchAllCategories() => watchCategories();

  @override
  Future<String> savePerson(Person p) async {
    if (p.id.isEmpty) {
      final created = p.copyWith(id: _id());
      _people.add(created);
      _people$.add(_sortedPeople());
      return created.id;
    }
    _people[_people.indexWhere((e) => e.id == p.id)] = p;
    _people$.add(_sortedPeople());
    return p.id;
  }

  @override
  Future<void> deletePerson(String id) async {
    _people.removeWhere((p) => p.id == id);
    for (var i = 0; i < _videos.length; i++) {
      if (_videos[i].peopleIds.contains(id)) {
        _videos[i] = _videos[i].copyWith(peopleIds: _videos[i].peopleIds.where((x) => x != id).toList());
      }
    }
    _people$.add(_sortedPeople());
    _emit();
  }

  @override
  Stream<List<Video>> watchAllVideos() => _watch(_sortedVideos, _vids$.stream);

  @override
  Future<String> saveCategory(Category c) async {
    if (c.id.isEmpty) {
      final created = c.copyWith(id: _id(), order: _categories.length);
      _categories.add(created);
      _emit();
      return created.id;
    }
    _categories[_categories.indexWhere((e) => e.id == c.id)] = c;
    _emit();
    return c.id;
  }

  @override
  Future<void> deleteCategory(String id) async {
    _categories.removeWhere((c) => c.id == id);
    _emit();
  }

  @override
  Future<void> reorderCategories(List<String> orderedIds) async {
    for (var i = 0; i < orderedIds.length; i++) {
      final idx = _categories.indexWhere((c) => c.id == orderedIds[i]);
      if (idx >= 0) _categories[idx] = _categories[idx].copyWith(order: i);
    }
    _emit();
  }

  @override
  Future<String> saveVideo(Video v) async {
    final video = v.isPublished && v.publishedAt == null ? v.copyWith(publishedAt: DateTime.now()) : v;
    if (video.id.isEmpty) {
      final created = video.copyWith(id: _id(), createdAt: DateTime.now());
      _videos.add(created);
      lastSaved = created;
      _emit();
      return created.id;
    }
    _videos[_videos.indexWhere((e) => e.id == video.id)] = video;
    lastSaved = video;
    _emit();
    return video.id;
  }

  @override
  Future<void> deleteVideo(String id) async {
    _videos.removeWhere((v) => v.id == id);
    _emit();
  }

  Future<void> _update(String id, Video Function(Video) f) async {
    final i = _videos.indexWhere((v) => v.id == id);
    if (i < 0) return;
    _videos[i] = f(_videos[i]);
    _emit();
  }

  @override
  Future<void> goLive(String videoId) => _update(
        videoId,
        (v) => v.copyWith(
          type: VideoType.live,
          status: VideoStatus.live,
          isPublished: true,
          startedAt: DateTime.now(),
          publishedAt: DateTime.now(),
        ),
      );

  @override
  Future<void> endLive(String videoId) =>
      _update(videoId, (v) => v.copyWith(status: VideoStatus.ended, endedAt: DateTime.now()));

  @override
  Future<String> uploadImage({required String folder, required String fileName, required Uint8List bytes}) async =>
      'data:image/jpeg;base64,${base64Encode(bytes)}';

  @override
  Future<void> sendNotification({required String title, required String body, String? videoId}) async =>
      sentNotifications.add((title: title, body: body, videoId: videoId));

  // ------------------------------------------------------------ presence
  @override
  Future<void> heartbeat({required String videoId, required String uid}) async {}

  @override
  Future<void> leave({required String videoId, required String uid}) async {}

  @override
  Stream<int> watchViewerCount(String videoId) async* {
    final rnd = math.Random(videoId.hashCode);
    var n = 1200 + rnd.nextInt(900);
    yield n;
    // Stream.periodic cancels its timer when the listener goes away.
    yield* Stream<int>.periodic(const Duration(seconds: 5), (_) => n = math.max(1, n + rnd.nextInt(60) - 25));
  }

  // ------------------------------------------------------------ users & roles
  static const ownerUid = 'owner';
  final _users = <String, ManagedUser>{};
  final _users$ = StreamController<void>.broadcast();

  void _emitUsers() => _users$.add(null);

  /// Called by DemoAuthRepository on every sign-in. New users are viewers.
  void registerUser(ManagedUser u) {
    final existing = _users[u.uid];
    _users[u.uid] = existing == null
        ? u
        : ManagedUser(
            uid: u.uid,
            displayName: u.displayName ?? existing.displayName,
            email: u.email ?? existing.email,
            phoneNumber: u.phoneNumber ?? existing.phoneNumber,
            providers: u.providers,
            createdAt: existing.createdAt,
            lastLoginAt: DateTime.now(),
            isAdmin: existing.isAdmin,
            isOwner: existing.isOwner,
            blocked: existing.blocked,
          );
    _emitUsers();
  }

  List<ManagedUser> _userList() =>
      _users.values.toList()..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));

  @override
  Stream<List<ManagedUser>> watchUsers() => _watch(_userList, _users$.stream.map((_) => _userList()));

  Stream<bool> watchIsAdmin(String uid) =>
      _watch(() => _users[uid]?.isAdmin ?? false, _users$.stream.map((_) => _users[uid]?.isAdmin ?? false)).distinct();

  Stream<UserProfile?> watchProfile(String uid) {
    UserProfile? p() {
      final u = _users[uid];
      return u == null
          ? null
          : UserProfile(uid: uid, displayName: u.displayName, email: u.email, phoneNumber: u.phoneNumber, blocked: u.blocked);
    }

    return _watch(p, _users$.stream.map((_) => p()));
  }

  Stream<bool> watchIsOwner(String uid) =>
      _watch(() => _users[uid]?.isOwner ?? false, _users$.stream.map((_) => _users[uid]?.isOwner ?? false)).distinct();

  /// Account deletion (demo): the user disappears from Admin → Users.
  void removeUser(String uid) {
    _users.remove(uid);
    _emitUsers();
  }

  @override
  Future<void> setAdmin(String uid, {required bool admin}) async {
    final u = _users[uid];
    if (u == null || u.isOwner) throw StateError('not allowed');
    _users[uid] = u.copyWith(isAdmin: admin, blocked: admin ? false : null);
    _emitUsers();
  }

  @override
  Future<void> setBlocked(String uid, {required bool blocked}) async {
    final u = _users[uid];
    if (u == null || u.isAdmin) throw StateError('not allowed');
    _users[uid] = u.copyWith(blocked: blocked);
    _emitUsers();
  }

  // ------------------------------------------------------------ engagement
  final _stats = <String, VideoStats>{};
  final _likes = <String, Set<String>>{};
  final _comments = <String, List<Comment>>{};
  final _engagement$ = StreamController<void>.broadcast();

  VideoStats _statsOf(String id) =>
      (_stats[id] ?? const VideoStats()).copyWith(likes: _likes[id]?.length ?? 0, comments: _comments[id]?.length ?? 0);

  void _emitEngagement() => _engagement$.add(null);

  @override
  Stream<VideoStats> watchStats(String videoId) =>
      _watch(() => _statsOf(videoId), _engagement$.stream.map((_) => _statsOf(videoId)));

  @override
  Stream<bool> watchLiked({required String videoId, required String uid}) => _watch(
        () => _likes[videoId]?.contains(uid) ?? false,
        _engagement$.stream.map((_) => _likes[videoId]?.contains(uid) ?? false),
      );

  @override
  Future<void> setLiked({required String videoId, required String uid, required bool liked}) async {
    final set = _likes.putIfAbsent(videoId, () => {});
    liked ? set.add(uid) : set.remove(uid);
    _emitEngagement();
  }

  @override
  Stream<List<Comment>> watchComments(String videoId, {int limit = 50}) {
    List<Comment> now() {
      final all = _comments[videoId] ?? const <Comment>[];
      return all.length <= limit ? [...all] : all.sublist(all.length - limit);
    }

    final base = _watch(now, _engagement$.stream.map((_) => now()));
    if (!liveChat || !(byId(videoId)?.isLiveNow ?? false)) return base;
    // Web preview: simulated viewers chatting during the live.
    final rnd = math.Random(videoId.hashCode);
    const fans = ['Sara', 'Omar', 'Lina', 'Youssef', 'Mona', 'Karim', 'Hana'];
    const lines = ['🔥🔥🔥', 'Amazing view!', 'رهيب 😍', 'Greetings from Cairo', 'تحفة', 'Look behind you 👀', 'VR mode is crazy', 'مين من دبي؟'];
    final ticker = Stream<void>.periodic(const Duration(seconds: 4)).map((_) {
      final c = Comment(
        id: _id(),
        uid: 'fan',
        authorName: fans[rnd.nextInt(fans.length)],
        text: lines[rnd.nextInt(lines.length)],
        createdAt: DateTime.now(),
      );
      _comments.putIfAbsent(videoId, () => []).add(c);
      if (rnd.nextBool()) _likes.putIfAbsent(videoId, () => {}).add('fan_${_ids++}');
      _emitEngagement();
    });
    late StreamController<List<Comment>> out;
    StreamSubscription<Object?>? a, b;
    out = StreamController<List<Comment>>(
      onListen: () {
        a = base.listen(out.add);
        b = ticker.listen((_) {});
      },
      onCancel: () async {
        await a?.cancel();
        await b?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Future<void> addComment({
    required String videoId,
    required String uid,
    required String authorName,
    String? authorPhoto,
    required String text,
  }) async {
    final v = byId(videoId);
    if (v != null && !v.commentsEnabled) throw StateError('comments off');
    _comments.putIfAbsent(videoId, () => []).add(Comment(
          id: _id(),
          uid: uid,
          authorName: authorName,
          authorPhoto: authorPhoto,
          text: text.trim(),
          createdAt: DateTime.now(),
        ));
    _emitEngagement();
  }

  @override
  Future<void> deleteComment({required String videoId, required String commentId}) async {
    _comments[videoId]?.removeWhere((c) => c.id == commentId);
    _emitEngagement();
  }

  @override
  Future<void> recordView(String videoId) async {
    final s = _stats[videoId] ?? const VideoStats();
    _stats[videoId] = s.copyWith(views: s.views + 1);
    _emitEngagement();
  }

  @override
  Future<void> recordShare(String videoId) async {
    final s = _stats[videoId] ?? const VideoStats();
    _stats[videoId] = s.copyWith(shares: s.shares + 1);
    _emitEngagement();
  }

  @override
  Future<Map<String, VideoStats>> statsFor(List<String> videoIds) async => {for (final id in videoIds) id: _statsOf(id)};

  // ------------------------------------------------------------ avatars
  @override
  Future<String> upload(String uid, Uint8List jpegBytes) async => 'data:image/jpeg;base64,${base64Encode(jpegBytes)}';

  @override
  Future<void> delete(String uid) async {}

  // ------------------------------------------------------------ seed data
  void _seed() {
    final now = DateTime.now();
    ManagedUser user(String uid, String name, String contact, int daysAgo, List<String> providers,
            {bool admin = false, bool owner = false, bool blocked = false}) =>
        ManagedUser(
          uid: uid,
          displayName: name,
          email: contact.contains('@') ? contact : null,
          phoneNumber: contact.startsWith('+') ? contact : null,
          providers: providers,
          createdAt: now.subtract(Duration(days: daysAgo, hours: 3)),
          lastLoginAt: now.subtract(Duration(hours: daysAgo * 5 + 1)),
          isAdmin: admin,
          isOwner: owner,
          blocked: blocked,
        );
    final seedStats = {
      'live1': (2140, 6, 31, 1890),
      'c2': (5320, 1, 64, 0),
      'c3': (8710, 3, 120, 2350),
      'car1': (4410, 2, 48, 0),
      't1': (3030, 0, 22, 0),
      'w1': (980, 0, 7, 0),
    };
    seedStats.forEach((id, s) {
      _stats[id] = VideoStats(views: s.$1, shares: s.$3, peakViewers: s.$4);
      _likes[id] = {for (var i = 0; i < s.$1 ~/ 9; i++) 'seed_$i'};
    });
    final t0 = DateTime.now();
    _comments['live1'] = [
      Comment(id: 'cm1', uid: 'u_sara', authorName: 'Sara M.', text: 'This is incredible in VR 🤯', createdAt: t0.subtract(const Duration(minutes: 3))),
      Comment(id: 'cm2', uid: 'u_omar', authorName: 'Omar K.', text: 'تحية من القاهرة 👋', createdAt: t0.subtract(const Duration(minutes: 2))),
      Comment(id: 'cm3', uid: 'u_lina', authorName: 'Lina A.', text: 'Turn around and look at the crowd!', createdAt: t0.subtract(const Duration(minutes: 1))),
    ];
    _comments['c3'] = [
      Comment(id: 'cm4', uid: 'u_youssef', authorName: 'Youssef H.', text: 'Best concert of the year', createdAt: t0.subtract(const Duration(days: 6))),
    ];
    for (final u in [
      user(ownerUid, 'Owner', 'owner@360helm.com', 60, ['google.com'], admin: true, owner: true),
      user('u_sara', 'Sara M.', 'sara@example.com', 1, ['password']),
      user('u_omar', 'Omar K.', '+971500000001', 2, ['phone']),
      user('u_lina', 'Lina A.', 'lina@example.com', 4, ['apple.com']),
      user('u_youssef', 'Youssef H.', 'youssef@example.com', 9, ['google.com']),
      user('u_nour', 'Nour E.', '+201000000002', 15, ['phone'], blocked: true),
      user('u_karim', 'Karim S.', 'karim@example.com', 30, ['password'], admin: true),
    ]) {
      _users[u.uid] = u;
    }

    const cats = [
      Category(id: 'concerts', nameEn: 'Concerts', nameAr: 'حفلات', icon: 'music', order: 0),
      Category(id: 'cars', nameEn: 'Cars', nameAr: 'سيارات', icon: 'car', order: 1),
      Category(id: 'travel', nameEn: 'Travel', nameAr: 'سفر', icon: 'travel', order: 2),
      Category(id: 'work', nameEn: 'Work', nameAr: 'العمل', icon: 'construction', order: 3),
    ];
    _categories.addAll(cats);
    _people.addAll(const [
      Person(id: 'p_nova', name: 'Nova Band', nameAr: 'فرقة نوفا', type: PersonType.band),
      Person(id: 'p_layla', name: 'Layla', nameAr: 'ليلى', type: PersonType.artist),
      Person(id: 'p_riders', name: 'Desert Riders', nameAr: 'دزرت رايدرز', type: PersonType.company),
      Person(id: 'p_build', name: 'Helm Build Co.', nameAr: 'هيلم للإنشاءات', type: PersonType.company),
    ]);
    Video v(String id, String cat, String pano, String thumb, String en, String ar, String desc, String descAr,
            {VideoType type = VideoType.recorded,
            VideoStatus status = VideoStatus.ready,
            bool featured = false,
            int? dur,
            int daysAgo = 1,
            List<String> people = const []}) =>
        Video(
          id: id,
          title: en,
          titleAr: ar,
          description: desc,
          descriptionAr: descAr,
          categoryId: cat,
          thumbnailUrl: 'asset:assets/demo/thumb_$thumb.jpg',
          type: type,
          status: status,
          isPublished: true,
          isFeatured: featured,
          source: PanoramaImageSource('asset:assets/demo/pano_$pano.jpg'),
          durationSec: dur,
          startedAt: type == VideoType.live ? now.subtract(Duration(days: daysAgo)) : null,
          publishedAt: now.subtract(Duration(days: daysAgo, minutes: 0)),
          peopleIds: people,
        );
    _videos.addAll([
      v('live1', 'concerts', 'stage', 'stage_front', 'Front row: Summer Night Live', 'الصف الأول: حفلة ليلة صيف',
          'Stand in front of the stage — look up at the lights, turn around to see the crowd.',
          'قف أمام المسرح — انظر للأضواء، والتفت لترى الجمهور.',
          type: VideoType.live, status: VideoStatus.live, daysAgo: 0, people: ['p_nova', 'p_layla']),
      v('c2', 'concerts', 'stage', 'stage_lights', 'Light show from the stage', 'عرض الأضواء من المسرح',
          'The beams, the screen and the sound — from the artist\'s point of view.', 'الأضواء والشاشة والصوت — من زاوية الفنان.',
          featured: true, dur: 412, daysAgo: 2, people: ['p_layla']),
      v('c3', 'concerts', 'stage', 'stage_crowd', 'Inside the crowd (replay)', 'وسط الجمهور (إعادة)',
          'Last week\'s live, now as a replay.', 'بث الأسبوع الماضي، متاح الآن كإعادة.',
          type: VideoType.live, status: VideoStatus.ended, dur: 3720, daysAgo: 7, people: ['p_nova']),
      v('car1', 'cars', 'desert', 'desert_road', 'Desert road at sunset', 'طريق الصحراء وقت الغروب',
          'Ride along on an empty desert highway.', 'رافقنا على طريق صحراوي خالٍ.', featured: true, dur: 540, daysAgo: 1,
          people: ['p_riders']),
      v('car2', 'cars', 'desert', 'desert_sun', 'Chasing the sun', 'في مطاردة الشمس',
          'Golden hour, 360° around the car.', 'الساعة الذهبية بزاوية 360° حول السيارة.', dur: 300, daysAgo: 4,
          people: ['p_riders']),
      v('car3', 'cars', 'desert', 'desert_back', 'The road behind', 'الطريق من الخلف',
          'Look back at the miles you\'ve driven.', 'انظر خلفك للطريق الذي قطعته.', dur: 245, daysAgo: 9),
      v('t1', 'travel', 'harbor', 'harbor_boats', 'Harbor sailing day', 'يوم إبحار في الميناء',
          'Sailboats all around you on a clear day.', 'قوارب شراعية حولك في يوم صافٍ.', featured: true, dur: 680, daysAgo: 3),
      v('soon1', 'concerts', 'stage', 'stage_lights', 'Nova Band: New Year Live', 'فرقة نوفا: حفلة رأس السنة',
              'Live in 360° — set a reminder!', 'بث مباشر بتقنية 360° — لا تفوّته!',
              type: VideoType.live, status: VideoStatus.scheduled, daysAgo: 0, people: ['p_nova'])
          .copyWith(scheduledAt: now.add(const Duration(hours: 5, minutes: 42))),
      v('t2', 'travel', 'harbor', 'harbor_sky', 'Clouds over the bay', 'غيوم فوق الخليج',
          'Lie back and watch the sky.', 'استرخِ وتأمّل السماء.', dur: 190, daysAgo: 6),
      v('w1', 'work', 'site', 'site_crane', 'On top of the crane', 'فوق الرافعة',
          'A 360° tour of a construction site.', 'جولة 360° في موقع إنشاء.', dur: 420, daysAgo: 5,
          people: ['p_build']),
      v('w2', 'work', 'site', 'site_city', 'City skyline from the site', 'أفق المدينة من الموقع',
          'Where the project meets the city.', 'حيث يلتقي المشروع بالمدينة.', dur: 260, daysAgo: 8),
    ]);
  }
}
