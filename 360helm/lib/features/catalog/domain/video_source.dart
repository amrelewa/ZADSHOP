/// Where a video plays from. Stored in Firestore as `videos/{id}.source`.
///
/// This is the provider abstraction: YouTube today, your own streaming server
/// (Mux, AWS IVS, any HLS/MP4 URL) later. Screens only ever see [VideoSource].
sealed class VideoSource {
  const VideoSource();

  String get provider;
  Map<String, dynamic> toMap();

  /// True when our own 360 renderer draws the frames (enables VR split-screen).
  /// YouTube renders inside its own player, so it supports look-around but
  /// not Cardboard split-screen.
  bool get supportsVr;

  static VideoSource? fromMap(Map<String, dynamic>? m) {
    if (m == null) return null;
    return switch (m['provider']) {
      'youtube' when m['youtubeId'] is String => YouTubeSource(m['youtubeId'] as String),
      'hls' || 'mp4' || 'url' when m['url'] is String => StreamSource(m['url'] as String),
      'mux' when m['playbackId'] is String => MuxSource(m['playbackId'] as String),
      'image' when m['url'] is String => PanoramaImageSource(m['url'] as String),
      _ => null,
    };
  }
}

class YouTubeSource extends VideoSource {
  const YouTubeSource(this.videoId);
  final String videoId;

  @override
  String get provider => 'youtube';
  @override
  bool get supportsVr => false;
  @override
  Map<String, dynamic> toMap() => {'provider': provider, 'youtubeId': videoId};

  String get thumbnailUrl => 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

  static final _id = RegExp(r'^[A-Za-z0-9_-]{11}$');
  static final _patterns = [
    RegExp(r'youtu\.be/([A-Za-z0-9_-]{11})'),
    RegExp(r'[?&]v=([A-Za-z0-9_-]{11})'),
    RegExp(r'youtube\.com/(?:live|embed|shorts|v)/([A-Za-z0-9_-]{11})'),
  ];

  /// Accepts a bare 11-character ID or any common YouTube URL
  /// (watch, youtu.be, live, embed, shorts). Returns null if none found.
  static String? parseId(String input) {
    final s = input.trim();
    if (_id.hasMatch(s)) return s;
    for (final p in _patterns) {
      final m = p.firstMatch(s);
      if (m != null) return m.group(1);
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is YouTubeSource && other.videoId == videoId;
  @override
  int get hashCode => videoId.hashCode;
}

/// HLS (.m3u8) or MP4 from your own server / CDN (AWS IVS, CloudFront…).
/// The server must send CORS headers (`Access-Control-Allow-Origin: *`).
class StreamSource extends VideoSource {
  const StreamSource(this.url);
  final String url;

  bool get isHls => url.toLowerCase().contains('.m3u8');

  @override
  String get provider => 'hls';
  @override
  bool get supportsVr => true;
  @override
  Map<String, dynamic> toMap() => {'provider': provider, 'url': url};

  @override
  bool operator ==(Object other) => other is StreamSource && other.url == url;
  @override
  int get hashCode => url.hashCode;
}

/// Mux playback ID → Mux's public HLS URL.
class MuxSource extends VideoSource {
  const MuxSource(this.playbackId);
  final String playbackId;

  String get url => 'https://stream.mux.com/$playbackId.m3u8';

  @override
  String get provider => 'mux';
  @override
  bool get supportsVr => true;
  @override
  Map<String, dynamic> toMap() => {'provider': provider, 'playbackId': playbackId};
}

/// A 360° photo (equirectangular). `asset:` prefix = bundled asset (demo).
class PanoramaImageSource extends VideoSource {
  const PanoramaImageSource(this.url);
  final String url;

  @override
  String get provider => 'image';
  @override
  bool get supportsVr => true;
  @override
  Map<String, dynamic> toMap() => {'provider': provider, 'url': url};
}
