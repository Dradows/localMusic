/// 音乐曲目数据模型
class MusicItem {
  final int? id;
  final String filePath;
  final String title;
  final String artist;
  final String album;
  final int durationMs;
  final String? lyricPath;
  final DateTime addedAt;

  const MusicItem({
    this.id,
    required this.filePath,
    required this.title,
    this.artist = '未知歌手',
    this.album = '未知专辑',
    this.durationMs = 0,
    this.lyricPath,
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime.now();

  MusicItem copyWith({
    int? id,
    String? filePath,
    String? title,
    String? artist,
    String? album,
    int? durationMs,
    String? lyricPath,
    DateTime? addedAt,
  }) {
    return MusicItem(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      durationMs: durationMs ?? this.durationMs,
      lyricPath: lyricPath ?? this.lyricPath,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'filePath': filePath,
        'title': title,
        'artist': artist,
        'album': album,
        'durationMs': durationMs,
        'lyricPath': lyricPath,
        'addedAt': addedAt.toIso8601String(),
      };

  factory MusicItem.fromMap(Map<String, dynamic> map) => MusicItem(
        id: map['id'] as int?,
        filePath: map['filePath'] as String,
        title: map['title'] as String,
        artist: (map['artist'] as String?) ?? '未知歌手',
        album: (map['album'] as String?) ?? '未知专辑',
        durationMs: (map['durationMs'] as int?) ?? 0,
        lyricPath: map['lyricPath'] as String?,
        addedAt: map['addedAt'] != null
            ? DateTime.parse(map['addedAt'] as String)
            : DateTime.now(),
      );

  /// 从文件名提取标题（去除扩展名）
  static String titleFromPath(String filePath) {
    final name = filePath.split('/').last.split('\\').last;
    final dotIndex = name.lastIndexOf('.');
    return dotIndex > 0 ? name.substring(0, dotIndex) : name;
  }

  /// 格式化时长为 mm:ss
  String get formattedDuration {
    final totalSec = durationMs ~/ 1000;
    final min = totalSec ~/ 60;
    final sec = totalSec % 60;
    return '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MusicItem && filePath == other.filePath;

  @override
  int get hashCode => filePath.hashCode;

  @override
  String toString() => '$title - $artist';
}
