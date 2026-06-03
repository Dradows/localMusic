import 'package:flutter/material.dart';

import '../models/music_item.dart';
import '../models/lyric_line.dart';
import 'mini_player.dart';

/// 全屏播放器页面 —— 展示歌曲信息、进度条、歌词、控制按钮
class PlayerScreen extends StatefulWidget {
  final MusicItem item;
  final List<MusicItem> playlist;
  final int currentIndex;

  /// 播放控制回调
  final VoidCallback onTogglePlayPause;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final void Function(int index) onSkipTo;
  final void Function(Duration position) onSeekTo;
  final VoidCallback onTogglePlayMode;

  /// 状态获取
  final bool isPlaying;
  final Duration position;
  final Duration? duration;
  final String playModeName;

  /// 歌词
  final List<LyricLine>? lyrics;
  final int currentLyricIndex;
  final Stream<int>? lyricIndexStream;

  const PlayerScreen({
    super.key,
    required this.item,
    required this.playlist,
    required this.currentIndex,
    required this.onTogglePlayPause,
    required this.onNext,
    required this.onPrevious,
    required this.onSkipTo,
    required this.onSeekTo,
    required this.onTogglePlayMode,
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.playModeName,
    this.lyrics,
    this.currentLyricIndex = -1,
    this.lyricIndexStream,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showLyrics = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasLyrics = widget.lyrics != null && widget.lyrics!.isNotEmpty;
    final progress = widget.duration != null && widget.duration!.inMilliseconds > 0
        ? widget.position.inMilliseconds / widget.duration!.inMilliseconds
        : 0.0;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.primaryContainer.withOpacity(0.6),
              theme.colorScheme.surface,
              theme.colorScheme.surfaceContainerHighest.withOpacity(0.4),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 顶部栏
              _buildTopBar(theme),
              // 中间内容（歌词 / 播放列表切换）
              Expanded(
                child: _showLyrics && hasLyrics
                    ? _buildLyricView(theme)
                    : _buildPlaylistView(theme),
              ),
              // 进度条
              _buildProgressBar(theme, progress),
              // 控制按钮
              _buildControls(theme),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down, size: 32),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.item.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                Text(
                  widget.item.artist,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          // 歌词/列表切换
          IconButton(
            icon: Icon(
              _showLyrics ? Icons.lyrics : Icons.list,
              color: theme.colorScheme.primary,
            ),
            tooltip: _showLyrics ? '显示播放列表' : '显示歌词',
            onPressed: () => setState(() => _showLyrics = !_showLyrics),
          ),
        ],
      ),
    );
  }

  /// 歌词视图
  Widget _buildLyricView(ThemeData theme) {
    final lyrics = widget.lyrics!;

    return StreamBuilder<int>(
      stream: widget.lyricIndexStream,
      initialData: widget.currentLyricIndex,
      builder: (context, snapshot) {
        final currentIdx = snapshot.data ?? -1;

        return ListView.builder(
          padding: EdgeInsets.symmetric(
            vertical: MediaQuery.of(context).size.height * 0.15,
          ),
          itemCount: lyrics.length + 4, // 前后各留空 2 行
          itemBuilder: (context, index) {
            final realIdx = index - 2;
            final isCurrent = realIdx == currentIdx;

            if (realIdx < 0 || realIdx >= lyrics.length) {
              return const SizedBox(height: 42);
            }

            final line = lyrics[realIdx];

            return AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 300),
              style: TextStyle(
                fontSize: isCurrent ? 20 : 16,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                color: isCurrent
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withOpacity(0.5),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 4),
                child: Text(
                  line.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// 播放列表视图
  Widget _buildPlaylistView(ThemeData theme) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: widget.playlist.length,
      itemBuilder: (context, index) {
        final item = widget.playlist[index];
        final isCurrent = index == widget.currentIndex;

        return ListTile(
          leading: Icon(
            isCurrent ? Icons.play_circle_filled : Icons.music_note,
            color: isCurrent ? theme.colorScheme.primary : null,
          ),
          title: Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isCurrent ? theme.colorScheme.primary : null,
              fontWeight: isCurrent ? FontWeight.bold : null,
            ),
          ),
          subtitle: Text(
            item.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text(
            item.formattedDuration,
            style: theme.textTheme.bodySmall,
          ),
          onTap: () => widget.onSkipTo(index),
        );
      },
    );
  }

  /// 进度条
  Widget _buildProgressBar(ThemeData theme, double progress) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              activeTrackColor: theme.colorScheme.primary,
              inactiveTrackColor: theme.colorScheme.primary.withOpacity(0.2),
              thumbColor: theme.colorScheme.primary,
            ),
            child: Slider(
              value: progress.clamp(0.0, 1.0),
              onChanged: (v) {
                final dur = widget.duration ?? Duration.zero;
                widget.onSeekTo(Duration(
                  milliseconds: (dur.inMilliseconds * v).round(),
                ));
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDuration(widget.position),
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  _formatDuration(widget.duration ?? Duration.zero),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 播放控制按钮
  Widget _buildControls(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // 播放模式
          IconButton(
            icon: Icon(
              _playModeIcon(),
              color: theme.colorScheme.onSurfaceVariant,
            ),
            tooltip: widget.playModeName,
            onPressed: widget.onTogglePlayMode,
          ),
          // 上一曲
          IconButton(
            iconSize: 40,
            icon: const Icon(Icons.skip_previous_rounded),
            onPressed: widget.onPrevious,
          ),
          // 播放/暂停
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.colorScheme.primary,
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.4),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: IconButton(
              iconSize: 48,
              icon: Icon(
                widget.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
              ),
              color: theme.colorScheme.onPrimary,
              onPressed: widget.onTogglePlayPause,
            ),
          ),
          // 下一曲
          IconButton(
            iconSize: 40,
            icon: const Icon(Icons.skip_next_rounded),
            onPressed: widget.onNext,
          ),
          // 占位
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  IconData _playModeIcon() {
    switch (widget.playModeName) {
      case '单曲循环':
        return Icons.repeat_one_rounded;
      case '列表循环':
        return Icons.repeat_rounded;
      case '随机播放':
        return Icons.shuffle_rounded;
      default:
        return Icons.repeat_rounded;
    }
  }

  String _formatDuration(Duration d) {
    final min = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final sec = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$min:$sec';
  }
}
