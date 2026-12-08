class Track {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String imageUrl;
  final String audioUrl;
  final int duration;

  /// Provider identifier, e.g. audius or jamendo.
  final String source;

  /// A separate provider-authorized URL. Never infer download permission from audioUrl.
  final String downloadUrl;
  final bool downloadable;

  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.imageUrl,
    required this.audioUrl,
    required this.duration,
    this.source = 'legacy',
    this.downloadUrl = '',
    this.downloadable = false,
  });

  Track copyWith({
    String? id, String? title, String? artist, String? album,
    String? imageUrl, String? audioUrl, int? duration,
    String? source, String? downloadUrl, bool? downloadable,
  }) => Track(
    id: id ?? this.id,
    title: title ?? this.title,
    artist: artist ?? this.artist,
    album: album ?? this.album,
    imageUrl: imageUrl ?? this.imageUrl,
    audioUrl: audioUrl ?? this.audioUrl,
    duration: duration ?? this.duration,
    source: source ?? this.source,
    downloadUrl: downloadUrl ?? this.downloadUrl,
    downloadable: downloadable ?? this.downloadable,
  );

  factory Track.fromJson(Map<String, dynamic> j) => Track(
    id: (j['id'] ?? '').toString(),
    title: (j['title'] ?? '').toString(),
    artist: (j['artist'] ?? '').toString(),
    album: (j['album'] ?? '').toString(),
    imageUrl: (j['imageUrl'] ?? '').toString(),
    audioUrl: (j['audioUrl'] ?? '').toString(),
    duration: j['duration'] is num ? (j['duration'] as num).toInt() : int.tryParse((j['duration'] ?? '0').toString()) ?? 0,
    source: (j['source'] ?? 'legacy').toString(),
    downloadUrl: (j['downloadUrl'] ?? '').toString(),
    // Keep old saved tracks compatible; new provider tracks explicitly send this flag.
    downloadable: j['downloadable'] is bool ? j['downloadable'] as bool : false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'artist': artist,
    'album': album,
    'imageUrl': imageUrl,
    'audioUrl': audioUrl,
    'duration': duration,
    'source': source,
    'downloadUrl': downloadUrl,
    'downloadable': downloadable,
  };
}
