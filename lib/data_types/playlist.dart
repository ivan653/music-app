import 'package:flutter/material.dart';
import 'package:music_player/data_types/track.dart';
import 'package:music_player/data_types/user.dart';

class Playlist {
  final String id;
  String title;
  List<Track> tracks;
  List<User> owners;
  final Image logo;

  Playlist({
    required this.id,
    required this.title,
    required this.tracks,
    this.owners = const [],
    Image? logo,
  }) : logo = logo ?? Image.asset('assets/default_playlist_icon.png');

  factory Playlist.fromJson(Map<String, dynamic> json) {
    final rawSongs = json['songs'] as List? ?? const [];
    final parsedTracks = rawSongs.map((item) {
      final map = item as Map<String, dynamic>;
      final songMap = map['song'] is Map<String, dynamic>
          ? map['song'] as Map<String, dynamic>
          : map;
      return Track.fromJson(songMap);
    }).toList();

    final rawOwners = json['owners'] as List? ?? const [];
    final parsedOwners = rawOwners
        .whereType<Map<String, dynamic>>()
        .map(User.fromJson)
        .toList();

    return Playlist(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled Playlist').toString(),
      tracks: parsedTracks,
      owners: parsedOwners,
      logo: json['logo'] != null
          ? Image.network(json['logo'].toString())
          : Image.asset('assets/default_playlist_icon.png'),
    );
  }
}
