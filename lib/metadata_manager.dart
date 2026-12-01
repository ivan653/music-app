import 'dart:io';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:music_player/data_types/track.dart';

class MetadataManager {
  static Track? createTrackFromMetadata(String filePath) {
    final file = File(filePath);

    if (!file.existsSync()) {
      return null;
    }

    final metadata = readMetadata(file, getImage: false);

    final title = (metadata.title?.trim().isNotEmpty ?? false)
        ? metadata.title!.trim()
        : file.uri.pathSegments.last;
    final artist = (metadata.artist?.trim().isNotEmpty ?? false)
        ? metadata.artist!.trim()
        : null;
    final album = (metadata.album?.trim().isNotEmpty ?? false)
        ? metadata.album!.trim()
        : null;
    final duration = metadata.duration?.inSeconds ?? 0;

    return Track(
      title: title,
      artist: artist,
      album: album,
      duration: duration,
      audioUrl: filePath,
    );
  }
}
