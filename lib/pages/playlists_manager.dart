import 'package:flutter/material.dart';
import 'package:music_player/auth_controller.dart';
import 'package:music_player/data_types/playlist.dart';
import 'package:music_player/library_controller.dart';
import 'package:music_player/pages/admin_users_page.dart';
import 'package:music_player/pages/playlist.dart';
import 'package:music_player/wigets/musicBox.dart';
import 'package:music_player/wigets/player_controller.dart';
import 'package:provider/provider.dart';

class PlaylistsManagerPage extends StatelessWidget {
  const PlaylistsManagerPage({super.key});

  Future<void> _showCreatePlaylistDialog(BuildContext context) async {
    final titleController = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Створити плейлист'),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          content: TextField(
            controller: titleController,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Назва плейлиста'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Скасувати'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                final title = titleController.text.trim();
                if (title.isEmpty) return;

                final result = await context
                    .read<LibraryController>()
                    .createPlaylist(title);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(result != null);
                }
              },
              child: const Text('Створити'),
            ),
          ],
        );
      },
    );
    titleController.dispose();

    if (created == false && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не вдалося створити плейлист')),
      );
    }
  }

  Future<void> _showRenamePlaylistDialog(
    BuildContext context,
    Playlist playlist,
  ) async {
    final titleController = TextEditingController(text: playlist.title);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Перейменувати плейлист'),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          content: TextField(
            controller: titleController,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Нова назва'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Скасувати'),
            ),
            ElevatedButton(
              onPressed: () async {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                final ok = await context
                    .read<LibraryController>()
                    .renamePlaylist(playlist.id, title);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Помилка перейменування')),
                  );
                }
              },
              child: const Text('Зберегти'),
            ),
          ],
        );
      },
    );
    titleController.dispose();
  }

  Future<void> _confirmDeletePlaylist(
    BuildContext context,
    Playlist playlist,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Видалити плейлист?'),
        content: Text('Видалити "${playlist.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Видалити', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final ok =
          await context.read<LibraryController>().deletePlaylist(playlist.id);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не вдалося видалити плейлист')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final libraryController = context.watch<LibraryController>();
    final authController = context.watch<AuthController>();
    final playerController = context.watch<PlayerController>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Плейлисти (${authController.currentUser?.username ?? ''})',
        ),
        backgroundColor: Theme.of(context).secondaryHeaderColor,
        foregroundColor: Colors.white,
        actions: [
          if (authController.isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              tooltip: 'Керування користувачами',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminUsersPage()),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Оновити',
            onPressed: () => libraryController.fetchPlaylists(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Вийти',
            onPressed: () async {
              context.read<LibraryController>().clear();
              await context.read<AuthController>().logout();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreatePlaylistDialog(context),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.black,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (libraryController.errorMessage != null)
            MaterialBanner(
              content: Text(libraryController.errorMessage!),
              actions: [
                TextButton(
                  onPressed: () => libraryController.fetchPlaylists(),
                  child: const Text('Повторити'),
                ),
              ],
            ),
          Expanded(
            child: libraryController.isLoading &&
                    libraryController.playlists.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : libraryController.playlists.isEmpty
                    ? const Center(
                        child: Text('У вас ще немає плейлистів. Створіть перший!'),
                      )
                    : ListView.separated(
                        itemCount: libraryController.playlists.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final playlist = libraryController.playlists[index];
                          return ListTile(
                            leading: const Icon(Icons.queue_music),
                            title: Text(playlist.title),
                            subtitle: Text('${playlist.tracks.length} треків'),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'rename') {
                                  _showRenamePlaylistDialog(context, playlist);
                                } else if (value == 'delete') {
                                  _confirmDeletePlaylist(context, playlist);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'rename',
                                  child: Text('Перейменувати'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(
                                    'Видалити',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PlaylistPage(playlist: playlist),
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
          if (playerController.showPanel &&
              playerController.currentTrack != null)
            Container(
              color: Theme.of(context).primaryColor,
              width: double.infinity,
              padding: const EdgeInsets.all(12.0),
              child: MusicBox(track: playerController.currentTrack!),
            ),
        ],
      ),
    );
  }
}
