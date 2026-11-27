import 'package:material_ui/material_ui.dart';

/// Icons the admin can pick for a category (key stored in Firestore).
const categoryIcons = <String, IconData>{
  'category': Icons.category_rounded,
  'music': Icons.music_note_rounded,
  'concert': Icons.queue_music_rounded,
  'car': Icons.directions_car_rounded,
  'race': Icons.sports_motorsports_rounded,
  'travel': Icons.flight_takeoff_rounded,
  'beach': Icons.beach_access_rounded,
  'mountain': Icons.landscape_rounded,
  'city': Icons.location_city_rounded,
  'work': Icons.work_rounded,
  'construction': Icons.construction_rounded,
  'sports': Icons.sports_soccer_rounded,
  'food': Icons.restaurant_rounded,
  'nature': Icons.park_rounded,
  'sea': Icons.sailing_rounded,
  'event': Icons.celebration_rounded,
  'education': Icons.school_rounded,
  'camera': Icons.videocam_rounded,
};

IconData categoryIcon(String key) => categoryIcons[key] ?? Icons.category_rounded;
