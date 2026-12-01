import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:music_player/data_types/playlist.dart';
import 'package:music_player/data_types/track.dart';
import 'package:music_player/library_controller.dart';
import 'package:music_player/metadata_manager.dart';
import 'package:music_player/wigets/musicBox.dart';
import 'package:music_player/wigets/music_container.dart';
import 'package:music_player/wigets/player_buttons.dart';
import 'package:music_player/wigets/player_controller.dart';
import 'package:provider/provider.dart';

class PlaylistPage extends StatefulWidget {
  final Playlist playlist;

  const PlaylistPage({super.key, required this.playlist});

  @override
  State<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends State<PlaylistPage> {
  bool _isUploading = false;

  Future<void> _pickAndUploadSong(Playlist playlist) async {
    final file = await FilePicker.pickFile();
    if (file == null || file.path == null) return;

    final track = MetadataManager.createTrackFromMetadata(file.path!);
    if (track == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не вдалося прочитати аудіофайл')),
      );
      return;
    }

    setState(() => _isUploading = true);
    final success = await context
        .read<LibraryController>()
        .uploadSongToPlaylist(track, playlist.id, file.path!);
    if (!mounted) return;
    setState(() => _isUploading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Трек "${track.title}" додано до плейлиста'
              : 'Помилка завантаження треку на сервер',
        ),
      ),
    );
  }

  void _openPlayerSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Consumer<PlayerController>(
          builder: (context, playerController, child) {
            final current = playerController.currentTrack;
            final maxSeconds =
                (current?.duration ?? 0) > 0 ? current!.duration.toDouble() : 1.0;
            final currentSeconds = playerController.trackPosition.inSeconds
                .toDouble()
                .clamp(0.0, maxSeconds);

            return Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              width: double.infinity,
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.music_note, size: 48),
                  const SizedBox(height: 8),
                  Text(
                    current?.title ?? '',
                    style: const TextStyle(fontSize: 22),
                    textAlign: TextAlign.center,
                  ),
                  if (current?.artist != null && current!.artist!.isNotEmpty)
                    Text(
                      current.artist!,
                      style: const TextStyle(fontSize: 14, color: Colors.black54),
                    ),
                  const SizedBox(height: 12),
                  const PlayerButtons(),
                  Slider(
                    min: 0,
                    max: maxSeconds,
                    value: currentSeconds,
                    onChanged: (value) {
                      playerController.player.seek(
                        Duration(seconds: value.toInt()),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final playerController = context.watch<PlayerController>();
    final libraryController = context.watch<LibraryController>();
    final playlist = libraryController.playlists.firstWhere(
      (p) => p.id == widget.playlist.id,
      orElse: () => widget.playlist,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.title),
        backgroundColor: Theme.of(context).secondaryHeaderColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Оновити треки',
            onPressed: () => libraryController.fetchSongs(playlist.id),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(
                  onPressed:
                      _isUploading ? null : () => _pickAndUploadSong(playlist),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.black,
                  ),
                  icon: _isUploading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add),
                  label: Text(
                    _isUploading ? 'Завантаження...' : 'Додати трек',
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: playlist.tracks.isEmpty
                ? const Center(
                    child: Text('У цьому плейлисті ще немає треків'),
                  )
                : ListView.builder(
                    itemCount: playlist.tracks.length,
                    itemBuilder: (context, index) {
                      final track = playlist.tracks[index];
                      return MusicContainer(
                        track: track,
                        playlistTracks: playlist.tracks,
                        onRemove: track.id == null
                            ? null
                            : () async {
                                final ok = await libraryController
                                    .removeSongFromPlaylist(
                                  playlist.id,
                                  track.id!,
                                );
                                if (!context.mounted) return;
                                if (!ok) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Не вдалося видалити трек з плейлиста',
                                      ),
                                    ),
                                  );
                                }
                              },
                      );
                    },
                  ),
          ),
          if (playerController.showPanel &&
              playerController.currentTrack != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openPlayerSheet(context),
              child: Container(
                color: Theme.of(context).primaryColor,
                width: double.infinity,
                padding: const EdgeInsets.all(12.0),
                child: MusicBox(track: playerController.currentTrack!),
              ),
            ),
        ],
      ),
    );
  }
}
