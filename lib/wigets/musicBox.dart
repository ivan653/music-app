import 'package:flutter/material.dart';
import 'package:music_player/data_types/track.dart';
import 'package:music_player/wigets/player_controller.dart';
import 'package:provider/provider.dart';

class MusicBox extends StatelessWidget {
  final Track track;

  const MusicBox({super.key, required this.track});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PlayerController>();
    return Row(
      children: [
        const Icon(Icons.music_note, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                track.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
              Text(
                track.artist != null && track.artist!.isNotEmpty
                    ? '${track.artist} • ${track.duration} sec'
                    : '${track.duration} sec',
                style: const TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
          ),
        ),
        IconButton(
          icon: Icon(controller.isPlaying ? Icons.pause : Icons.play_arrow),
          iconSize: 32,
          onPressed: () => controller.togglePlayPause(),
        ),
      ],
    );
  }
}
