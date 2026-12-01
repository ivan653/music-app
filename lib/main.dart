import 'package:flutter/material.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:music_player/auth_controller.dart';
import 'package:music_player/library_controller.dart';
import 'package:music_player/pages/authorization_page.dart';
import 'package:music_player/pages/playlists_manager.dart';
import 'package:music_player/wigets/player_controller.dart';
import 'package:provider/provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  JustAudioMediaKit.ensureInitialized(
    linux: true,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlayerController()),
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProxyProvider<AuthController, LibraryController>(
          create: (_) => LibraryController(),
          update: (_, auth, library) {
            final lib = library!;
            if (auth.isLoggedIn && lib.playlists.isEmpty && !lib.isLoading) {
              lib.fetchPlaylists();
            }
            return lib;
          },
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    return MaterialApp(
      title: 'Music Player',
      theme: ThemeData(
        primaryColor: const Color.fromARGB(255, 173, 226, 93),
        secondaryHeaderColor: const Color.fromARGB(255, 58, 87, 67),
        scaffoldBackgroundColor: const Color.fromARGB(255, 207, 255, 179),
      ),
      home: auth.isInitializing
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : auth.isLoggedIn
              ? const PlaylistsManagerPage()
              : const AuthorizationPage(),
    );
  }
}
