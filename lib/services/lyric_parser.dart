import 'dart:io';

import '../models/lyric_line.dart';

/// LRC 歌词文件解析器
/// 支持标准格式 [mm:ss.xx] 和增强格式 <mm:ss.xx>
class LyricParser {
  /// 歌词元数据标签
  static final _metaRegex = RegExp(r'\[(\w+):(.*)\]');

  /// 解析后的结果
  final List<LyricLine> lines;
  final Map<String, String> metadata;

  const LyricParser({
    required this.lines,
    this.metadata = const {},
  });

  /// 从 LRC 文件路径加载并解析
  static Future<LyricParser> fromFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return const LyricParser(lines: []);
    }

    final content = await file.readAsString(encoding: _detectEncoding(content: ''));
    return parse(content);
  }

  /// 从字符串解析 LRC 内容
  static LyricParser parse(String content) {
    final Map<String, String> metadata = {};
    final List<LyricLine> lines = [];

    for (var rawLine in content.split('\n')) {
      rawLine = rawLine.trim();
      if (rawLine.isEmpty) continue;

      // 解析元数据标签 [ti:xxx] [ar:xxx] [al:xxx] 等
      final metaMatch = _metaRegex.firstMatch(rawLine);
      if (metaMatch != null && !rawLine.contains(RegExp(r'\[\d'))) {
        final key = metaMatch.group(1)!.toLowerCase();
        final value = metaMatch.group(2)!.trim();
        metadata[key] = value;
        continue;
      }

      // 解析歌词行 [mm:ss.xx]text 或 [mm:ss.xx]<mm:ss.xx>word
      if (rawLine.contains(RegExp(r'\[\d{1,3}:\d{2}'))) {
        final lyricLine = LyricLine.fromLrcLine(rawLine);
        if (lyricLine.text.isNotEmpty) {
          lines.add(lyricLine);
        }
      }
    }

    // 按时间排序
    lines.sort((a, b) => a.timestampMs.compareTo(b.timestampMs));

    return LyricParser(lines: lines, metadata: metadata);
  }

  /// 根据当前播放位置（毫秒）获取当前歌词行索引
  int findCurrentLineIndex(int positionMs) {
    if (lines.isEmpty) return -1;

    for (int i = lines.length - 1; i >= 0; i--) {
      if (positionMs >= lines[i].timestampMs) {
        return i;
      }
    }
    return 0;
  }

  /// 获取当前播放位置的歌词行
  LyricLine? getCurrentLine(int positionMs) {
    final idx = findCurrentLineIndex(positionMs);
    return idx >= 0 && idx < lines.length ? lines[idx] : null;
  }

  /// 是否有歌词
  bool get hasLyrics => lines.isNotEmpty;

  /// 歌曲标题
  String? get title => metadata['ti'];

  /// 歌手
  String? get artist => metadata['ar'];

  /// 专辑
  String? get album => metadata['al'];

  /// 歌词制作者
  String? get by => metadata['by'];

  /// 偏移量（毫秒），用于微调歌词时间
  int get offset {
    final offsetStr = metadata['offset'];
    if (offsetStr == null) return 0;
    return int.tryParse(offsetStr) ?? 0;
  }

  /// 歌词总时长（最后一行的时间戳）
  int get totalDuration =>
      lines.isNotEmpty ? lines.last.timestampMs : 0;

  @override
  String toString() =>
      'LyricParser(lines: ${lines.length}, title: $title, artist: $artist)';
}

/// 检测文件编码（简化版，默认 UTF-8）
String _detectEncoding({required String content}) {
  // 简化处理，实际项目中可引入 charset 包检测 GBK/GB2312
  return 'utf-8';
}
