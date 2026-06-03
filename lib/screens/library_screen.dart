import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/music_item.dart';
import '../services/music_library_service.dart';
import '../services/music_player_service.dart';
import '../utils/file_utils.dart';
import 'player_screen.dart';

/// 音乐库页面 —— 展示所有已导入的音乐
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('我的音乐'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearch(context),
          ),
        ],
      ),
      body: FutureBuilder<List<MusicItem>>(
        future: _loadMusic(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('加载失败: ${snapshot.error}'));
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return _buildEmptyState(theme);
          }

          return _buildMusicList(theme, items);
        },
      ),
    );
  }

  Future<List<MusicItem>> _loadMusic() async {
    final service = context.read<MusicLibraryService>();
    if (_searchQuery.isEmpty) {
      return service.getAllMusic();
    }
    return service.search(_searchQuery);
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.library_music_outlined,
            size: 100,
            color: theme.colorScheme.onSurfaceVariant.withOpacity(0.3),
          ),
          const SizedBox(height: 24),
          Text(
            '音乐库为空',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '点击右下角 + 导入本地音乐',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMusicList(ThemeData theme, List<MusicItem> items) {
    return RefreshIndicator(
      onRefresh: () async => setState(() {}),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80), // 为 mini player 留空间
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return _MusicListTile(
            item: item,
            onTap: () => _playMusic(items, index),
            onDelete: () => _deleteMusic(item),
          );
        },
      ),
    );
  }

  /// 播放选中的音乐
  void _playMusic(List<MusicItem> items, int index) async {
    final player = context.read<MusicPlayerService>();
    await player.setPlaylist(items, startIndex: index);

    if (!mounted) return;
    _navigateToPlayer();
  }

  /// 删除音乐
  Future<void> _deleteMusic(MusicItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除歌曲'),
        content: Text('确定要从音乐库中移除「${item.title}」吗？\n\n（不会删除原始文件）'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed == true && item.id != null) {
      await context.read<MusicLibraryService>().deleteMusic(item.id!);
      setState(() {});
    }
  }

  void _navigateToPlayer() {
    final player = context.read<MusicPlayerService>();
    final item = player.currentItem;
    if (item == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _PlayerScreenWrapper(),
      ),
    );
  }

  void _showSearch(BuildContext context) {
    showSearch(
      context: context,
      delegate: _MusicSearchDelegate(
        onQueryChanged: (query) {
          setState(() {
            _searchQuery = query;
          });
        },
      ),
    );
  }
}

/// 播放器页面包装 —— 监听播放器状态
class _PlayerScreenWrapper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final player = context.watch<MusicPlayerService>();

    return StreamBuilder<PlayerState>(
      stream: player.playerStateStream,
      builder: (context, snapshot) {
        return StreamBuilder<Duration>(
          stream: player.positionStream,
          builder: (context, posSnapshot) {
            return StreamBuilder<Duration?>(
              stream: player.durationStream,
              builder: (context, durSnapshot) {
                final item = player.currentItem;
                if (item == null) {
                  return const Scaffold(
                    body: Center(child: Text('没有正在播放的音乐')),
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

/// 音乐列表项
class _MusicListTile extends StatelessWidget {
  final MusicItem item;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const _MusicListTile({
    required this.item,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dismissible(
      key: Key(item.filePath),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        onDelete?.call();
        return false; // 手动处理删除
      },
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.music_note,
            color: theme.colorScheme.primary,
          ),
        ),
        title: Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${item.artist} · ${item.album}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.lyricPath != null)
              Icon(
                Icons.closed_caption,
                size: 16,
                color: theme.colorScheme.primary,
              ),
            const SizedBox(width: 8),
            Text(
              item.formattedDuration,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// 搜索代理
class _MusicSearchDelegate extends SearchDelegate<String> {
  final void Function(String) onQueryChanged;

  _MusicSearchDelegate({required this.onQueryChanged});

  @override
  String get searchFieldLabel => '搜索歌曲、歌手、专辑...';

  @override
  List<Widget>? buildActions(BuildContext context) => [
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            query = '';
            onQueryChanged('');
          },
        ),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => close(context, ''),
      );

  @override
  Widget buildResults(BuildContext context) {
    onQueryChanged(query);
    return const SizedBox.shrink();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    onQueryChanged(query);
    return const SizedBox.shrink();
  }
}
