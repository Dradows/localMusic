import 'dart:io';

/// 文件工具类
class FileUtils {
  /// 获取文件大小（人类可读）
  static String getFileSize(String path) {
    try {
      final file = File(path);
      final bytes = file.lengthSync();
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
      if (bytes < 1024 * 1024 * 1024) {
        return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
      }
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    } catch (_) {
      return '未知';
    }
  }

  /// 格式化时长 ms -> mm:ss
  static String formatDuration(int ms) {
    final totalSec = ms ~/ 1000;
    final min = totalSec ~/ 60;
    final sec = totalSec % 60;
    return '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  /// 格式化时长 ms -> HH:mm:ss（如果需要）
  static String formatDurationLong(int ms) {
    final totalSec = ms ~/ 1000;
    final hours = totalSec ~/ 3600;
    final min = (totalSec % 3600) ~/ 60;
    final sec = totalSec % 60;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${min.toString().padLeft(2, '0')}:'
          '${sec.toString().padLeft(2, '0')}';
    }
    return '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  /// 文件名（不含扩展名）
  static String fileNameWithoutExt(String path) {
    final name = path.split('/').last.split('\\').last;
    final dotIdx = name.lastIndexOf('.');
    return dotIdx > 0 ? name.substring(0, dotIdx) : name;
  }

  /// 文件扩展名（小写）
  static String fileExtension(String path) {
    final dotIdx = path.lastIndexOf('.');
    return dotIdx > 0 ? path.substring(dotIdx).toLowerCase() : '';
  }
}
