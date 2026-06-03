import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/music_item.dart';
import '../services/music_library_service.dart';

/// 音乐导入页面 —— 支持导入单文件、多文件、整个目录
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  final MusicLibraryService _libraryService = MusicLibraryService();
  bool _isScanning = false;
  String _statusText = '';
  List<MusicItem> _foundItems = [];
  List<MusicItem> _selectedItems = [];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('导入音乐'),
        actions: [
          if (_foundItems.isNotEmpty)
            TextButton.icon(
              onPressed: _importSelected,
              icon: const Icon(Icons.save_alt),
              label: Text('导入(${_selectedItems.length})'),
            ),
        ],
      ),
      body: Column(
        children: [
          // 导入方式选择
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _ImportCard(
                    icon: Icons.audio_file,
                    title: '选择文件',
                    subtitle: '选择音频文件导入',
                    onTap: _pickFiles,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ImportCard(
                    icon: Icons.folder_open,
                    title: '选择目录',
                    subtitle: '扫描目录下所有音乐',
                    onTap: _pickDirectory,
                  ),
                ),
              ],
            ),
          ),

          // 状态提示
          if (_statusText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  if (_isScanning)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      _statusText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const Divider(),

          // 扫描结果
          Expanded(
            child: _foundItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.library_music_outlined,
                          size: 80,
                          color: theme.colorScheme.onSurfaceVariant
                              .withOpacity(0.4),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _isScanning ? '正在扫描...' : '选择文件或目录开始导入',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Text(
                              '找到 ${_foundItems.length} 首歌曲',
                              style: theme.textTheme.titleSmall,
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _foundItems.length ==
                                      _selectedItems.length
                                  ? () => setState(() => _selectedItems.clear())
                                  : () => setState(
                                      () => _selectedItems =
                                          List.from(_foundItems)),
                              child: Text(
                                _foundItems.length == _selectedItems.length
                                    ? '取消全选'
                                    : '全选',
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          itemCount: _foundItems.length,
                          itemBuilder: (context, index) {
                            final item = _foundItems[index];
                            final isSelected =
                                _selectedItems.contains(item);

                            return CheckboxListTile(
                              value: isSelected,
                              onChanged: (v) {
                                setState(() {
                                  if (v == true) {
                                    _selectedItems.add(item);
                                  } else {
                                    _selectedItems.remove(item);
                                  }
                                });
                              },
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${item.artist} · ${item.filePath.split('/').last.split('\\').last}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                              secondary: Icon(
                                item.lyricPath != null
                                    ? Icons.closed_caption
                                    : Icons.music_note,
                                color: item.lyricPath != null
                                    ? theme.colorScheme.primary
                                    : null,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// 选择单个/多个文件
  Future<void> _pickFiles() async {
    try {
      setState(() => _isScanning = true);

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'mp3', 'flac', 'wav', 'ogg', 'aac', 'm4a', 'wma', 'ape', 'opus',
        ],
        allowMultiple: true,
      );

      if (result == null || result.files.isEmpty) {
        setState(() {
          _isScanning = false;
          _statusText = '未选择任何文件';
        });
        return;
      }

      final items = <MusicItem>[];
      for (final file in result.files) {
        if (file.path == null) continue;
        final ext = file.path!.split('.').last.toLowerCase();
        if (MusicLibraryService.supportedFormats.contains('.$ext')) {
          final lrcPath = _findLrc(file.path!);
          items.add(MusicItem(
            filePath: file.path!,
            title: MusicItem.titleFromPath(file.path!),
            lyricPath: lrcPath,
          ));
        }
      }

      setState(() {
        _foundItems = items;
        _selectedItems = List.from(items);
        _isScanning = false;
        _statusText = '已选择 ${items.length} 个文件';
      });
    } catch (e) {
      setState(() {
        _isScanning = false;
        _statusText = '选择文件失败: $e';
      });
    }
  }

  /// 选择目录并扫描
  Future<void> _pickDirectory() async {
    try {
      setState(() {
        _isScanning = true;
        _statusText = '正在扫描目录...';
      });

      final result = await FilePicker.platform.getDirectoryPath();
      if (result == null) {
        setState(() {
          _isScanning = false;
          _statusText = '未选择目录';
        });
        return;
      }

      final items = await MusicLibraryService.scanDirectory(result);

      setState(() {
        _foundItems = items;
        _selectedItems = List.from(items);
        _isScanning = false;
        _statusText = '扫描完成，找到 ${items.length} 首歌曲';
      });
    } catch (e) {
      setState(() {
        _isScanning = false;
        _statusText = '扫描失败: $e';
      });
    }
  }

  /// 导入选中的歌曲
  Future<void> _importSelected() async {
    if (_selectedItems.isEmpty) return;

    setState(() {
      _isScanning = true;
      _statusText = '正在导入...';
    });

    final count = await _libraryService.addMusicBatch(_selectedItems);

    if (!mounted) return;

    setState(() {
      _isScanning = false;
      _statusText = '成功导入 $count 首歌曲';
      _foundItems = [];
      _selectedItems = [];
    });

    // 刷新主界面
    if (context.mounted) {
      context.read<MusicLibraryService>();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('成功导入 $count 首歌曲')),
      );
    }
  }

  /// 查找同名 lrc 文件
  String? _findLrc(String musicPath) {
    final basePath = musicPath.replaceAll(RegExp(r'\.[^.]+$'), '');
    final lrcPath = '$basePath.lrc';
    if (File(lrcPath).existsSync()) return lrcPath;
    return null;
  }
}

/// 导入方式卡片
class _ImportCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ImportCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
