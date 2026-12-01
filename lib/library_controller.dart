import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:music_player/api_config.dart';
import 'package:music_player/data_types/playlist.dart';
import 'package:music_player/data_types/track.dart';
import 'package:music_player/playlists_controller.dart';
import 'package:music_player/tokens_manager.dart';

class LibraryController extends ChangeNotifier {
  List<Track> _songs = [];
  List<Playlist> _playlists = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Track> get songs => _songs;
  List<Playlist> get playlists => _playlists;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clear() {
    _songs = [];
    _playlists = [];
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> fetchPlaylists() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final token = await getToken();
      final response = await http.get(
        ApiConfig.uri('/playlists'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        _playlists = data
            .whereType<Map<String, dynamic>>()
            .map(Playlist.fromJson)
            .toList();
      } else {
        _errorMessage = 'Failed to fetch playlists (${response.statusCode})';
      }
    } catch (e) {
      _errorMessage = 'Connection error: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Playlist?> createPlaylist(
    String title, {
    List<String> ownerIds = const [],
  }) async {
    try {
      final created = await PlaylistsController.createPlaylist(title, ownerIds);
      if (created != null) {
        _playlists.insert(0, created);
        notifyListeners();
      }
      return created;
    } catch (_) {
      return null;
    }
  }

  Future<bool> renamePlaylist(String playlistId, String newTitle) async {
    try {
      final updated =
          await PlaylistsController.renamePlaylist(playlistId, newTitle);
      if (updated != null) {
        final idx = _playlists.indexWhere((p) => p.id == playlistId);
        if (idx != -1) {
          _playlists[idx] = updated;
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deletePlaylist(String playlistId) async {
    try {
      final ok = await PlaylistsController.deletePlaylist(playlistId);
      if (ok) {
        _playlists.removeWhere((p) => p.id == playlistId);
        notifyListeners();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<bool> uploadSongToPlaylist(
    Track track,
    String playlistId,
    String localFilePath,
  ) async {
    final token = await getToken();
    final request = http.MultipartRequest('POST', ApiConfig.uri('/songs'));
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.fields['title'] = track.title;
    request.fields['duration'] = track.duration.toString();
    if (track.artist != null && track.artist!.isNotEmpty) {
      request.fields['artist'] = track.artist!;
    }
    if (track.album != null && track.album!.isNotEmpty) {
      request.fields['album'] = track.album!;
    }
    request.fields['playlistId'] = playlistId;

    request.files.add(
      await http.MultipartFile.fromPath('audio', localFilePath),
    );

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final uploadedTrack = Track.fromJson(data);
        _songs.add(uploadedTrack);

        final playlistIdx = _playlists.indexWhere((p) => p.id == playlistId);
        if (playlistIdx != -1) {
          _playlists[playlistIdx].tracks = [
            ..._playlists[playlistIdx].tracks,
            uploadedTrack,
          ];
        }

        notifyListeners();
        return true;
      }
      return false;
    } catch (error) {
      debugPrint('Помилка завантаження: $error');
      return false;
    }
  }

  Future<bool> removeSongFromPlaylist(String playlistId, String songId) async {
    try {
      final ok =
          await PlaylistsController.removeSongFromPlaylist(playlistId, songId);
      if (ok) {
        final playlistIdx = _playlists.indexWhere((p) => p.id == playlistId);
        if (playlistIdx != -1) {
          _playlists[playlistIdx].tracks = _playlists[playlistIdx]
              .tracks
              .where((t) => t.id != songId)
              .toList();
          notifyListeners();
        }
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<void> fetchSongs(String playlistId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await getToken();
      final response = await http.get(
        ApiConfig.uri('/playlists/$playlistId/songs'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        final fetched = data
            .whereType<Map<String, dynamic>>()
            .map(Track.fromJson)
            .toList();
        _songs = fetched;

        final playlistIdx = _playlists.indexWhere((p) => p.id == playlistId);
        if (playlistIdx != -1) {
          _playlists[playlistIdx].tracks = fetched;
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch songs: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
