import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/music_item.dart';

/// 音乐库管理服务 —— 负责数据库 CRUD 和文件扫描
class MusicLibraryService {
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'local_music.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE music (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            filePath TEXT NOT NULL UNIQUE,
            title TEXT NOT NULL,
            artist TEXT DEFAULT '未知歌手',
            album TEXT DEFAULT '未知专辑',
            durationMs INTEGER DEFAULT 0,
            lyricPath TEXT,
            addedAt TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ==================== 增删改查 ====================

  /// 添加单首歌曲
  Future<int> addMusic(MusicItem item) async {
    final db = await database;
    // 存在则更新
    final existing = await db.query(
      'music',
      where: 'filePath = ?',
      whereArgs: [item.filePath],
    );
    if (existing.isNotEmpty) {
      return existing.first['id'] as int;
    }
    return db.insert('music', item.toMap()..remove('id'));
  }

  /// 批量添加歌曲
  Future<int> addMusicBatch(List<MusicItem> items) async {
    final db = await database;
    int count = 0;
    for (final item in items) {
      try {
        await addMusic(item);
        count++;
      } catch (_) {
        // 跳过重复或无效的
      }
    }
    return count;
  }

  /// 获取所有歌曲，按添加时间倒序
  Future<List<MusicItem>> getAllMusic() async {
    final db = await database;
    final maps = await db.query('music', orderBy: 'addedAt DESC');
    return maps.map(MusicItem.fromMap).toList();
  }

  /// 按标题/歌手/专辑搜索
  Future<List<MusicItem>> search(String query) async {
    final db = await database;
    final maps = await db.query(
      'music',
      where: 'title LIKE ? OR artist LIKE ? OR album LIKE ?',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
      orderBy: 'addedAt DESC',
    );
    return maps.map(MusicItem.fromMap).toList();
  }

  /// 删除歌曲
  Future<int> deleteMusic(int id) async {
    final db = await database;
    return db.delete('music', where: 'id = ?', whereArgs: [id]);
  }

  /// 批量删除
  Future<int> deleteMusicBatch(List<int> ids) async {
    final db = await database;
    int count = 0;
    for (final id in ids) {
      count += await db.delete('music', where: 'id = ?', whereArgs: [id]);
    }
    return count;
  }

  /// 清空音乐库
  Future<int> clearAll() async {
    final db = await database;
    return db.delete('music');
  }

  /// 获取歌曲总数
  Future<int> getMusicCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM music');
    return result.first['count'] as int;
  }

  // ==================== 文件扫描 ====================

  /// 支持的音乐格式
  static const supportedFormats = [
    '.mp3', '.flac', '.wav', '.ogg', '.aac',
    '.m4a', '.wma', '.ape', '.opus',
  ];

  /// 扫描目录，查找音乐文件和同名 .lrc 歌词
  static Future<List<MusicItem>> scanDirectory(String dirPath) async {
    final directory = Directory(dirPath);
    if (!await directory.exists()) return [];

    final List<MusicItem> items = [];

    await for (final entity in directory.list(recursive: true)) {
      if (entity is File) {
        final ext = p.extension(entity.path).toLowerCase();
        if (supportedFormats.contains(ext)) {
          final lrcPath = _findLrcFile(entity.path);
          final title = MusicItem.titleFromPath(entity.path);

          // 尝试从 LRC 获取元数据
          String artist = '未知歌手';
          String album = '未知专辑';
          if (lrcPath != null) {
            try {
              final lrcFile = File(lrcPath);
              final lrcContent = await lrcFile.readAsString();
              // 简单提取元数据
              final arMatch = RegExp(r'\[ar:(.*)\]').firstMatch(lrcContent);
              final alMatch = RegExp(r'\[al:(.*)\]').firstMatch(lrcContent);
              final tiMatch = RegExp(r'\[ti:(.*)\]').firstMatch(lrcContent);
              if (arMatch != null) artist = arMatch.group(1)!.trim();
              if (alMatch != null) album = alMatch.group(1)!.trim();
            } catch (_) {}
          }

          items.add(MusicItem(
            filePath: entity.path,
            title: title,
            artist: artist,
            album: album,
            lyricPath: lrcPath,
          ));
        }
      }
    }

    return items;
  }

  /// 查找同名 .lrc 文件
  static String? _findLrcFile(String musicPath) {
    final basePath = musicPath.replaceAll(RegExp(r'\.[^.]+$'), '');
    final lrcPath = '$basePath.lrc';

    if (File(lrcPath).existsSync()) return lrcPath;

    // 尝试其他常见命名：同目录下同名
    final dir = p.dirname(musicPath);
    final name = p.basenameWithoutExtension(musicPath);

    // 尝试 -.lrc 变体
    for (final variant in ['$name.lrc', '$name-.lrc']) {
      final testPath = p.join(dir, variant);
      if (File(testPath).existsSync()) return testPath;
    }

    return null;
  }

  /// 检查文件是否仍存在
  static Future<bool> fileExists(String path) async {
    return File(path).exists();
  }

  /// 清理数据库中已不存在的文件记录
  Future<int> cleanMissingFiles() async {
    final db = await database;
    final all = await getAllMusic();
    final toRemove = <int>[];

    for (final item in all) {
      if (!await fileExists(item.filePath)) {
        if (item.id != null) toRemove.add(item.id!);
      }
    }

    if (toRemove.isNotEmpty) {
      return deleteMusicBatch(toRemove);
    }
    return 0;
  }
}
