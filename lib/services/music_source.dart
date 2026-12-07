import '../models/track.dart';

/// A swappable source of music. Implement this to plug in any
/// licensed catalogue or your own uploaded files.
abstract class MusicSource {
  Future<List<Track>> trending();
  Future<List<Track>> search(String query);
  Future<List<Track>> byTag(String tag);
}
