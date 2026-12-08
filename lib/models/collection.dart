import 'track.dart';

/// Light-weight reference to an album / artist / playlist (used in shelves).
class CollectionRef {
  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  const CollectionRef({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.imageUrl = '',
  });
}

/// Full album or artist page.
class CollectionPage {
  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final List<Track> tracks;
  final List<CollectionRef> albums;
  final List<CollectionRef> similar;
  const CollectionPage({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.imageUrl = '',
    this.tracks = const [],
    this.albums = const [],
    this.similar = const [],
  });
}
