import 'package:flutter_test/flutter_test.dart';
import 'package:helm360/features/catalog/domain/video_source.dart';

void main() {
  group('YouTube id parsing', () {
    const id = 'dQw4w9WgXcQ';
    for (final input in [
      id,
      'https://www.youtube.com/watch?v=$id',
      'https://youtube.com/watch?feature=share&v=$id',
      'https://youtu.be/$id?si=abc',
      'https://www.youtube.com/live/$id?si=x',
      'https://www.youtube.com/embed/$id',
      'https://youtube.com/shorts/$id',
      '  $id  ',
    ]) {
      test(input, () => expect(YouTubeSource.parseId(input), id));
    }
    test('rejects garbage', () {
      expect(YouTubeSource.parseId('hello'), isNull);
      expect(YouTubeSource.parseId('https://vimeo.com/123'), isNull);
    });
  });

  test('round-trips through Firestore maps', () {
    for (final s in <VideoSource>[
      const YouTubeSource('dQw4w9WgXcQ'),
      const StreamSource('https://cdn.example.com/live/master.m3u8'),
    ]) {
      expect(VideoSource.fromMap(s.toMap()), s);
    }
    expect((VideoSource.fromMap({'provider': 'mux', 'playbackId': 'abc'}) as MuxSource).url,
        'https://stream.mux.com/abc.m3u8');
    expect(VideoSource.fromMap({'provider': 'unknown'}), isNull);
  });

  test('VR only where our renderer draws frames', () {
    expect(const YouTubeSource('dQw4w9WgXcQ').supportsVr, isFalse);
    expect(const StreamSource('https://x/y.m3u8').supportsVr, isTrue);
  });
}
