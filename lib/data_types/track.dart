import 'package:music_player/api_config.dart';

class Track {
  final String? id;
  final String title;
  final String? artist;
  final String? album;
  final int duration; // in seconds
  final String audioUrl;
  final String logoUrl;

  String get fullAudioUrl {
    if (audioUrl.startsWith('http://') || audioUrl.startsWith('https://')) {
      return audioUrl;
    }
    return '${ApiConfig.baseUrl}$audioUrl';
  }

  const Track({
    this.id,
    required this.title,
    this.artist,
    this.album,
    required this.duration,
    required this.audioUrl,
    String? logo,
  }) : logoUrl = logo ?? 'assets/default_track_icon.png';

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'title': title,
      if (artist != null) 'artist': artist,
      if (album != null) 'album': album,
      'duration': duration,
      'audioUrl': audioUrl,
      'logoUrl': logoUrl,
    };
  }

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: json['id']?.toString(),
      title: (json['title'] ?? 'Untitled').toString(),
      artist: json['artist']?.toString(),
      album: json['album']?.toString(),
      duration: (json['duration'] as num?)?.toInt() ?? 0,
      audioUrl: (json['audioUrl'] ?? '').toString(),
      logo: json['logoUrl'] as String?,
    );
  }
}
