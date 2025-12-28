# VideoEditor

一个类似剪映的视频编辑器，支持 macOS 和 iOS 平台。

## 项目结构

```
VideoEditor/
├── Shared/                     # 共享代码 (macOS & iOS)
│   ├── Models/                 # 数据模型
│   │   ├── Clip.swift          # 片段模型
│   │   ├── Track.swift         # 轨道模型
│   │   └── Project.swift       # 项目模型
│   ├── VideoEngine/            # 视频引擎
│   │   ├── VideoEngine.swift   # 核心引擎
│   │   ├── VideoImporter.swift # 视频导入
│   │   ├── VideoExporter.swift # 视频导出
│   │   └── CompositionBuilder.swift # 合成构建器
│   └── ViewModels/             # 视图模型
│       └── EditorViewModel.swift
├── macOS/                      # macOS 专用代码
│   ├── VideoEditorApp.swift    # App 入口
│   └── Views/
│       ├── MainEditorView.swift
│       ├── PreviewView.swift
│       ├── TimelineView.swift
│       └── MediaLibraryView.swift
├── iOS/                        # iOS 专用代码
│   ├── VideoEditorApp.swift    # App 入口
│   └── Views/
│       ├── iOSEditorView.swift
│       ├── iOSMediaLibraryView.swift
│       └── iOSExportView.swift
└── Resources/                  # 资源文件
```

## 在 Xcode 中设置项目

### 方法一：手动创建项目（推荐）

1. 打开 Xcode，选择 `File > New > Project`
2. 选择 `Multiplatform > App`，点击 `Next`
3. 项目名称填写 `VideoEditor`
4. Organization Identifier 填写你的标识符（如 `com.yourname`）
5. Interface 选择 `SwiftUI`
6. 点击 `Create`
7. 删除 Xcode 自动生成的默认文件
8. 将本目录中的源代码文件拖入 Xcode 项目：
   - `Shared` 文件夹 → 添加到两个 Target
   - `macOS` 文件夹 → 只添加到 macOS Target
   - `iOS` 文件夹 → 只添加到 iOS Target

### 方法二：使用 xcodegen

1. 安装 xcodegen：
   ```bash
   brew install xcodegen
   ```

2. 在项目目录运行：
   ```bash
   xcodegen generate
   ```

3. 打开生成的 `VideoEditor.xcodeproj`

## 功能列表

### MVP 功能 ✅
- [x] 视频导入
- [x] 时间线编辑
- [x] 视频预览
- [x] 片段切割
- [x] 片段删除
- [x] 多轨道支持
- [x] 视频导出

### 计划功能
- [ ] 转场效果
- [ ] 滤镜/调色
- [ ] 文字/字幕
- [ ] 背景音乐
- [ ] 贴纸/表情
- [ ] 变速播放
- [ ] 撤销/重做
- [ ] 项目保存/加载

## 技术栈

- **UI**: SwiftUI
- **视频处理**: AVFoundation
- **合成**: AVComposition
- **导出**: AVAssetExportSession

## 系统要求

- macOS 14.0+ (Sonoma)
- iOS 17.0+
- Xcode 15.0+

## 快捷键 (macOS)

| 快捷键 | 功能 |
|--------|------|
| `Space` | 播放/暂停 |
| `⌘ + B` | 分割片段 |
| `Delete` | 删除片段 |
| `⌘ + I` | 导入媒体 |
| `⌘ + E` | 导出视频 |
| `←` / `→` | 后退/前进 1 秒 |
| `J` / `K` / `L` | 后退/暂停/前进 |

## 许可证

MIT License
