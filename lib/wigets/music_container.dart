import 'package:flutter/material.dart';
import 'package:music_player/data_types/track.dart';
import 'package:music_player/wigets/player_controller.dart';
import 'package:provider/provider.dart';

class MusicContainer extends StatelessWidget {
  final Track track;
  final List<Track>? playlistTracks;
  final VoidCallback? onRemove;

  const MusicContainer({
    super.key,
    required this.track,
    this.playlistTracks,
    this.onRemove,
  });

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PlayerController>();
    final isCurrent = controller.currentTrack != null &&
        ((controller.currentTrack!.id != null &&
                controller.currentTrack!.id == track.id) ||
            controller.currentTrack!.audioUrl == track.audioUrl);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        controller.playTrack(track, queue: playlistTracks);
      },
      child: Container(
        color: isCurrent
            ? Theme.of(context).primaryColor.withValues(alpha: 0.35)
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            Image.asset(track.logoUrl, height: 48, width: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  Text(
                    [
                      if (track.artist != null && track.artist!.isNotEmpty)
                        track.artist!,
                      _formatDuration(track.duration),
                    ].join(' • '),
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            if (onRemove != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Прибрати з плейлиста',
                onPressed: onRemove,
              ),
          ],
        ),
      ),
    );
  }
}
