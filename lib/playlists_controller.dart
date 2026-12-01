import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:music_player/api_config.dart';
import 'package:music_player/data_types/playlist.dart';
import 'package:music_player/tokens_manager.dart';

class PlaylistsController {
  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Playlist?> createPlaylist(
    String playlistName,
    List<String> ownerIds,
  ) async {
    final response = await http.post(
      ApiConfig.uri('/playlists'),
      headers: await _headers(),
      body: jsonEncode({
        'title': playlistName.trim(),
        'ownerIds': ownerIds,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return Playlist.fromJson(data);
    }
    return null;
  }

  static Future<Playlist?> renamePlaylist(
    String playlistId,
    String newTitle,
  ) async {
    final response = await http.patch(
      ApiConfig.uri('/playlists/$playlistId'),
      headers: await _headers(),
      body: jsonEncode({'title': newTitle.trim()}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return Playlist.fromJson(data);
    }
    return null;
  }

  static Future<bool> deletePlaylist(String playlistId) async {
    final response = await http.delete(
      ApiConfig.uri('/playlists/$playlistId'),
      headers: await _headers(),
    );
    return response.statusCode == 204 || response.statusCode == 200;
  }

  static Future<bool> addSongToPlaylist(
    String playlistId,
    String songId,
  ) async {
    final response = await http.post(
      ApiConfig.uri('/playlists/$playlistId/songs'),
      headers: await _headers(),
      body: jsonEncode({'songId': songId}),
    );
    return response.statusCode == 201 || response.statusCode == 200;
  }

  static Future<bool> removeSongFromPlaylist(
    String playlistId,
    String songId,
  ) async {
    final response = await http.delete(
      ApiConfig.uri('/playlists/$playlistId/songs/$songId'),
      headers: await _headers(),
    );
    return response.statusCode == 204 || response.statusCode == 200;
  }
}
