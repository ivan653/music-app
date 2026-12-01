import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_player/data_types/track.dart';

class PlayerController extends ChangeNotifier {
  final _player = AudioPlayer();
  List<Track> _queue = [];
  int _currentIndex = -1;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  bool get isPlaying => _player.playing;
  AudioPlayer get player => _player;
  Duration trackPosition = Duration.zero;

  bool _isInitialized = false;
  bool _isLoading = false;
  bool _showPanel = false;
  bool get showPanel => _showPanel;

  late final StreamSubscription<Duration> _positionSubscription;
  late final StreamSubscription<PlayerState> _playerStateSubscription;

  PlayerController() {
    _positionSubscription = _player.positionStream.listen((position) {
      trackPosition = position;
      notifyListeners();
    });

    _playerStateSubscription = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        playNext();
      } else {
        notifyListeners();
      }
    });
  }

  Track? get currentTrack => _currentIndex >= 0 && _currentIndex < _queue.length
      ? _queue[_currentIndex]
      : null;

  void setQueue(List<Track> tracks, {int startIndex = 0}) {
    _queue = List.of(tracks);
    if (_queue.isEmpty) {
      _currentIndex = -1;
    } else {
      _currentIndex = startIndex.clamp(0, _queue.length - 1);
    }
    notifyListeners();
  }

  Future<void> playNext() async {
    if (_currentIndex < _queue.length - 1) {
      _currentIndex++;
      await playTrack(_queue[_currentIndex]);
    }
  }

  Future<void> playPrevious() async {
    if (_currentIndex > 0) {
      _currentIndex--;
      await playTrack(_queue[_currentIndex]);
    }
  }

  Future<void> playTrack(Track track, {List<Track>? queue}) async {
    if (_isLoading) return;
    _isLoading = true;
    _showPanel = true;

    if (queue != null) {
      _queue = List.of(queue);
    }

    final foundIndex = _queue.indexWhere(
      (t) =>
          (t.id != null && track.id != null && t.id == track.id) ||
          t.audioUrl == track.audioUrl,
    );
    if (foundIndex != -1) {
      _currentIndex = foundIndex;
    } else {
      _queue = [track];
      _currentIndex = 0;
    }

    notifyListeners();

    try {
      await _player.setUrl(track.fullAudioUrl);
      await _player.play();
    } on PlayerInterruptedException catch (_) {
      // Interrupted by a newer play request
    } catch (e) {
      debugPrint('Playback error: $e');
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    if (!_isInitialized && currentTrack != null) {
      try {
        await _player.setUrl(currentTrack!.fullAudioUrl);
        _isInitialized = true;
      } on PlayerInterruptedException catch (_) {
        return;
      }
    }
    _player.playing ? await _player.pause() : await _player.play();
    notifyListeners();
  }

  void showMiniPlayer() {
    if (!_showPanel) {
      _showPanel = true;
      notifyListeners();
    }
  }

  void togglePanel() {
    _showPanel = !_showPanel;
    notifyListeners();
  }

  @override
  void dispose() {
    _positionSubscription.cancel();
    _playerStateSubscription.cancel();
    _player.dispose();
    super.dispose();
  }
}
