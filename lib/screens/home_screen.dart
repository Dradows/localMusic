import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/music_library_service.dart';
import '../services/music_player_service.dart';
import '../screens/library_screen.dart';
import '../screens/import_screen.dart';
import '../screens/player_screen.dart';
import '../widgets/mini_player.dart';

/// 应用主页面 —— 底部导航 + MiniPlayer
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<MusicPlayerService>();
    final hasCurrent = player.currentItem != null;

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: 0, // 单页面，通过导航切换
              children: const [
                LibraryScreen(),
              ],
            ),
          ),
          // 底部迷你播放器
          AnimatedSlide(
            duration: const Duration(milliseconds: 300),
            offset: hasCurrent ? Offset.zero : const Offset(0, 1),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: hasCurrent ? 1.0 : 0.0,
              child: MiniPlayer(
                onTap: () => _openPlayer(context),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openImport(context),
        icon: const Icon(Icons.add),
        label: const Text('导入音乐'),
      ),
    );
  }

  void _openImport(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ImportScreen()),
    ).then((_) {
      // 返回后刷新音乐库
      if (context.mounted) {
        // 触发 library screen 刷新
      }
    });
  }

  void _openPlayer(BuildContext context) {
    final player = context.read<MusicPlayerService>();
    final item = player.currentItem;
    if (item == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _buildPlayerScreen(player),
      ),
    );
  }

  Widget _buildPlayerScreen(MusicPlayerService player) {
    return StreamBuilder<PlayerState>(
      stream: player.playerStateStream,
      builder: (context, _) {
        return StreamBuilder<Duration>(
          stream: player.positionStream,
          builder: (context, posSnapshot) {
            return StreamBuilder<Duration?>(
              stream: player.durationStream,
              builder: (context, durSnapshot) {
                final item = player.currentItem;
                if (item == null) {
                  return const Scaffold(
                    body: Center(child: Text('无播放内容')),
                  );
                }

                return PlayerScreen(
                  item: item,
                  playlist: player.playlist,
                  currentIndex: player.currentIndex,
                  onTogglePlayPause: player.togglePlayPause,
                  onNext: player.next,
                  onPrevious: player.previous,
                  onSkipTo: player.skipTo,
                  onSeekTo: player.seekTo,
                  onTogglePlayMode: player.togglePlayMode,
                  isPlaying: player.isPlaying,
                  position: posSnapshot.data ?? Duration.zero,
                  duration: durSnapshot.data,
                  playModeName: player.playModeName,
                  lyrics: player.lyricParser?.lines,
                  currentLyricIndex: player.currentLyricIndex,
                  lyricIndexStream: player.onLyricIndexChanged,
                );
              },
            );
          },
        );
      },
    );
  }
}
