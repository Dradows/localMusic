import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';

import '../models/music_item.dart';
import '../models/lyric_line.dart';
import 'lyric_parser.dart';

/// 播放模式
enum PlayMode {
  /// 顺序播放
  sequential,

  /// 单曲循环
  singleLoop,

  /// 列表循环
  listLoop,

  /// 随机播放
  shuffle,
}

/// 音乐播放状态管理服务
class MusicPlayerService {
  final AudioPlayer _player = AudioPlayer();

  /// 当前播放列表
  List<MusicItem> _playlist = [];

  /// 当前播放索引
  int _currentIndex = -1;

  /// 播放模式
  PlayMode _playMode = PlayMode.sequential;

  /// 歌词解析结果
  LyricParser? _lyricParser;

  /// 当前歌词行索引
  int _currentLyricIndex = -1;

  // ==================== Getters ====================

  AudioPlayer get player => _player;
  List<MusicItem> get playlist => List.unmodifiable(_playlist);
  int get currentIndex => _currentIndex;
  PlayMode get playMode => _playMode;

  MusicItem? get currentItem =>
      _currentIndex >= 0 && _currentIndex < _playlist.length
          ? _playlist[_currentIndex]
          : null;

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<SequenceState?> get sequenceStream => _player.sequenceStateStream;
  Stream<bool> get playingStream =>
      _player.playingStream.asBroadcastStream();

  LyricParser? get lyricParser => _lyricParser;
  int get currentLyricIndex => _currentLyricIndex;

  bool get isPlaying => _player.playing;
  bool get hasPrev => _currentIndex > 0;
  bool get hasNext => _currentIndex < _playlist.length - 1;

  /// 播放位置变化流（带歌词索引）
  Stream<int> get onLyricIndexChanged =>
      _player.positionStream.map((pos) {
        if (_lyricParser == null) return -1;
        final newIdx = _lyricParser!.findCurrentLineIndex(pos.inMilliseconds);
        if (newIdx != _currentLyricIndex) {
          _currentLyricIndex = newIdx;
        }
        return _currentLyricIndex;
      }).distinct();

  // ==================== 初始化 ====================

  MusicPlayerService() {
    _player.playerStateStream.listen(_onPlayerStateChanged);
  }

  void _onPlayerStateChanged(PlayerState state) {
    if (state.processingState == ProcessingState.completed) {
      _onTrackCompleted();
    }
  }

  /// 曲目播放完毕
  void _onTrackCompleted() {
    switch (_playMode) {
      case PlayMode.singleLoop:
        _player.seek(Duration.zero);
        _player.play();
        break;
      case PlayMode.sequential:
        if (hasNext) {
          next();
        } else {
          _player.pause();
          _player.seek(Duration.zero);
        }
        break;
      case PlayMode.listLoop:
        if (hasNext) {
          next();
        } else {
          skipTo(0);
        }
        break;
      case PlayMode.shuffle:
        final randomList = List<int>.generate(
          _playlist.length,
          (i) => i,
        )..shuffle();
        final nextIdx = randomList.firstWhere(
          (i) => i != _currentIndex,
          orElse: () => 0,
        );
        skipTo(nextIdx);
        break;
    }
  }

  // ==================== 播放控制 ====================

  /// 设置播放列表并播放指定索引
  Future<void> setPlaylist(List<MusicItem> items, {int startIndex = 0}) async {
    if (items.isEmpty) return;

    _playlist = List.from(items);
    _currentIndex = startIndex.clamp(0, items.length - 1);
    await _playCurrent();
  }

  /// 播放当前曲目
  Future<void> _playCurrent() async {
    final item = currentItem;
    if (item == null) return;

    // 检查文件是否存在
    final file = File(item.filePath);
    if (!await file.exists()) {
      throw Exception('文件不存在: ${item.filePath}');
    }

    // 加载音频
    await _player.setFilePath(item.filePath);

    // 加载歌词
    await _loadLyric(item);

    // 开始播放
    await _player.play();
  }

  /// 加载歌词
  Future<void> _loadLyric(MusicItem item) async {
    _lyricParser = null;
    _currentLyricIndex = -1;

    if (item.lyricPath != null) {
      try {
        _lyricParser = await LyricParser.fromFile(item.lyricPath!);
      } catch (e) {
        // 歌词加载失败，继续无歌词播放
        _lyricParser = null;
      }
    }
  }

  /// 播放 / 暂停
  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      if (_player.processingState == ProcessingState.idle && currentItem != null) {
        await _playCurrent();
      } else {
        await _player.play();
      }
    }
  }

  /// 播放
  Future<void> play() async {
    if (_player.processingState == ProcessingState.idle && currentItem != null) {
      await _playCurrent();
    } else {
      await _player.play();
    }
  }

  /// 暂停
  Future<void> pause() async => _player.pause();

  /// 下一曲
  Future<void> next() async {
    if (_playlist.isEmpty) return;

    switch (_playMode) {
      case PlayMode.shuffle:
        final remaining = List<int>.generate(
          _playlist.length,
          (i) => i,
        )..shuffle();
        final nextIdx = remaining.firstWhere(
          (i) => i != _currentIndex,
          orElse: () => 0,
        );
        _currentIndex = nextIdx;
        break;
      default:
        _currentIndex = (_currentIndex + 1) % _playlist.length;
    }
    await _playCurrent();
  }

  /// 上一曲
  Future<void> previous() async {
    if (_playlist.isEmpty) return;

    // 如果播放超过 3 秒，重播当前曲目
    final position = _player.position;
    if (position.inSeconds > 3) {
      await _player.seek(Duration.zero);
      return;
    }

    _currentIndex = (_currentIndex - 1 + _playlist.length) % _playlist.length;
    await _playCurrent();
  }

  /// 跳转到指定索引
  Future<void> skipTo(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    _currentIndex = index;
    await _playCurrent();
  }

  /// 跳转到指定位置
  Future<void> seekTo(Duration position) async {
    await _player.seek(position);
  }

  /// 切换播放模式
  void togglePlayMode() {
    const modes = PlayMode.values;
    _playMode = modes[(_playMode.index + 1) % modes.length];
  }

  /// 播放模式名称
  String get playModeName {
    switch (_playMode) {
      case PlayMode.sequential:
        return '顺序播放';
      case PlayMode.singleLoop:
        return '单曲循环';
      case PlayMode.listLoop:
        return '列表循环';
      case PlayMode.shuffle:
        return '随机播放';
    }
  }

  /// 播放模式图标
  String get playModeIcon {
    switch (_playMode) {
      case PlayMode.sequential:
        return '→';
      case PlayMode.singleLoop:
        return '↻₁';
      case PlayMode.listLoop:
        return '↻';
      case PlayMode.shuffle:
        return '⇄';
    }
  }

  /// 从列表中移除曲目
  void removeFromPlaylist(int index) {
    if (index < 0 || index >= _playlist.length) return;
    _playlist.removeAt(index);

    if (_playlist.isEmpty) {
      _currentIndex = -1;
      _player.stop();
    } else if (index <= _currentIndex) {
      _currentIndex = (_currentIndex - 1).clamp(0, _playlist.length - 1);
    }
  }

  /// 释放资源
  Future<void> dispose() async {
    await _player.dispose();
  }
}
