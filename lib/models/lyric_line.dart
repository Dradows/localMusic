/// 单行歌词模型，支持 LRC 标准格式和增强格式
class LyricLine {
  /// 时间戳（毫秒）
  final int timestampMs;

  /// 歌词文本
  final String text;

  /// 是否为增强格式（逐字歌词）
  final bool isEnhanced;

  /// 逐字时间数据（增强格式），每个元素为 [startMs, durationMs, word]
  final List<WordTiming>? wordTimings;

  const LyricLine({
    required this.timestampMs,
    required this.text,
    this.isEnhanced = false,
    this.wordTimings,
  });

  factory LyricLine.fromLrcLine(String line) {
    // 匹配时间标签 [mm:ss.xx] 或 [mm:ss.xxx]
    final tagRegex = RegExp(r'\[(\d{1,3}):(\d{2})(?:\.(\d{2,3}))?\]');
    final matches = tagRegex.allMatches(line).toList();

    if (matches.isEmpty) return LyricLine(timestampMs: 0, text: line);

    // 取最后一个时间标签（通常只有一个）
    final lastMatch = matches.last;
    final minutes = int.parse(lastMatch.group(1)!);
    final seconds = int.parse(lastMatch.group(2)!);
    final msStr = lastMatch.group(3) ?? '0';
    final ms = int.parse(msStr.padRight(3, '0'));
    final timestamp = (minutes * 60 + seconds) * 1000 + ms;

    // 提取文本（去除所有时间标签）
    final text = line.replaceAll(tagRegex, '').trim();

    // 检测是否为增强格式（包含 <mm:ss.xx> 逐字标签）
    final wordTagRegex =
        RegExp(r'<(\d{1,3}):(\d{2})(?:\.(\d{2,3}))?>([^<]*)');
    final wordMatches = wordTagRegex.allMatches(line).toList();

    if (wordMatches.isNotEmpty) {
      final wordTimings = wordMatches.map((m) {
        final wMin = int.parse(m.group(1)!);
        final wSec = int.parse(m.group(2)!);
        final wMsStr = m.group(3) ?? '0';
        final wMs = int.parse(wMsStr.padRight(3, '0'));
        return WordTiming(
          startMs: (wMin * 60 + wSec) * 1000 + wMs,
          word: m.group(4) ?? '',
        );
      }).toList();

      return LyricLine(
        timestampMs: timestamp,
        text: text,
        isEnhanced: true,
        wordTimings: wordTimings,
      );
    }

    return LyricLine(timestampMs: timestamp, text: text);
  }

  Map<String, dynamic> toJson() => {
        'timestampMs': timestampMs,
        'text': text,
        'isEnhanced': isEnhanced,
      };

  @override
  String toString() =>
      '[${timestampMs}ms] $text${isEnhanced ? " (enhanced)" : ""}';
}

/// 逐字计时数据
class WordTiming {
  final int startMs;
  final String word;

  const WordTiming({required this.startMs, required this.word});
}
