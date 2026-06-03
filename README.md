# 本地音乐播放器

一个跨平台本地音乐播放器，支持 **Windows**、**Android** 和 **HarmonyOS**。

## 功能特性

- 🎵 本地音乐导入（单文件 / 批量 / 整个目录）
- 🎤 自动识别同名 `.lrc` 歌词文件并同步显示
- 🎨 Material Design 3 精美 UI，支持深色模式
- 🔄 多种播放模式：顺序 / 单曲循环 / 列表循环 / 随机
- 📂 音乐库管理：搜索、删除、批量导入
- 📱 迷你播放器：底部常驻，快速控制
- 🎯 增强 LRC 格式支持（逐字歌词）
- 🔍 智能文件扫描：自动发现目录下所有音频文件

## 支持的音频格式

| 格式 | 扩展名 |
|------|--------|
| MP3  | .mp3   |
| FLAC | .flac  |
| WAV  | .wav   |
| OGG  | .ogg   |
| AAC  | .aac   |
| M4A  | .m4a   |
| WMA  | .wma   |
| APE  | .ape   |
| Opus | .opus  |

## 歌词文件

将 `.lrc` 歌词文件与音乐文件放在**同一目录**且**同名**即可自动识别。

```
📁 Music/
├── 晴天.mp3      ← 音乐文件
├── 晴天.lrc      ← 歌词文件（自动识别）
├── 七里香.flac
└── 七里香.lrc
```

支持标准 LRC 格式和增强格式（逐字歌词）。

## 环境要求

- **Flutter SDK** >= 3.2.0
- **Dart SDK** >= 3.2.0
- Android: **minSdk 21**, **targetSdk 34**
- Windows: **Windows 10** 及以上

## 快速开始

### 1. 安装 Flutter

参考 [Flutter 官方安装文档](https://docs.flutter.dev/get-started/install)

### 2. 克隆项目

```bash
cd d:\Project\localMusic
```

### 3. 安装依赖

```bash
flutter pub get
```

### 4. 运行

```bash
# Windows
flutter run -d windows

# Android（需连接设备或模拟器）
flutter run -d android

# 构建 APK
flutter build apk --release

# 构建 Windows 应用
flutter build windows --release
```

## 项目结构

```
lib/
├── main.dart                    # 应用入口
├── models/
│   ├── music_item.dart          # 音乐曲目数据模型
│   └── lyric_line.dart          # 歌词行数据模型
├── services/
│   ├── music_player_service.dart # 音乐播放服务
│   ├── music_library_service.dart# 音乐库管理服务（SQLite）
│   └── lyric_parser.dart        # LRC 歌词解析器
├── screens/
│   ├── home_screen.dart         # 主页面（含 MiniPlayer）
│   ├── player_screen.dart       # 全屏播放器
│   ├── library_screen.dart      # 音乐库列表
│   └── import_screen.dart       # 导入页面
├── widgets/
│   └── mini_player.dart         # 底部迷你播放器
└── utils/
    └── file_utils.dart          # 文件工具类
```

## 依赖库

| 库名 | 用途 |
|------|------|
| `just_audio` | 音频播放引擎 |
| `file_picker` | 文件/目录选择 |
| `sqflite` | SQLite 本地数据库 |
| `provider` | 状态管理 |
| `permission_handler` | 权限管理 |
| `path_provider` | 路径获取 |
