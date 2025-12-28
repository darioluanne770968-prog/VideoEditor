import Foundation
import AVFoundation

/// 视频项目模型
struct Project: Identifiable {
    let id: UUID
    var name: String
    var createdAt: Date
    var modifiedAt: Date

    /// 所有轨道
    var tracks: [Track]

    /// 项目设置
    var settings: ProjectSettings

    /// 文字覆盖层
    var textOverlays: [TextOverlay] = []

    /// 转场效果
    var transitions: [Transition] = []

    /// 全局滤镜（应用到整个项目）
    var globalFilter: VideoFilter?

    /// 项目总时长
    var duration: CMTime {
        tracks.map { $0.duration }.max() ?? .zero
    }

    /// 视频轨道
    var videoTracks: [Track] {
        tracks.filter { $0.type == .video }
    }

    /// 音频轨道
    var audioTracks: [Track] {
        tracks.filter { $0.type == .audio }
    }

    /// 字幕轨道
    var subtitleTracks: [Track] {
        tracks.filter { $0.type == .subtitle }
    }

    init(
        id: UUID = UUID(),
        name: String = "未命名项目",
        settings: ProjectSettings = ProjectSettings()
    ) {
        self.id = id
        self.name = name
        self.createdAt = Date()
        self.modifiedAt = Date()
        self.settings = settings

        // 默认创建一个视频轨道和一个音频轨道
        self.tracks = [
            Track(name: "视频轨道 1", type: .video),
            Track(name: "音频轨道 1", type: .audio)
        ]
    }
}

/// 项目设置
struct ProjectSettings: Codable {
    /// 分辨率
    var resolution: VideoResolution

    /// 帧率
    var frameRate: Double

    /// 色彩空间
    var colorSpace: String

    init(
        resolution: VideoResolution = .hd1080p,
        frameRate: Double = 30.0,
        colorSpace: String = "Rec.709 SDR"
    ) {
        self.resolution = resolution
        self.frameRate = frameRate
        self.colorSpace = colorSpace
    }
}

/// 视频分辨率预设
enum VideoResolution: String, Codable, CaseIterable {
    case hd720p = "720p"
    case hd1080p = "1080p"
    case uhd4k = "4K"
    case vertical1080x1920 = "1080x1920"  // 竖屏

    var width: Int {
        switch self {
        case .hd720p: return 1280
        case .hd1080p: return 1920
        case .uhd4k: return 3840
        case .vertical1080x1920: return 1080
        }
    }

    var height: Int {
        switch self {
        case .hd720p: return 720
        case .hd1080p: return 1080
        case .uhd4k: return 2160
        case .vertical1080x1920: return 1920
        }
    }

    var size: CGSize {
        CGSize(width: width, height: height)
    }

    var displayName: String {
        switch self {
        case .hd720p: return "720p (1280×720)"
        case .hd1080p: return "1080p (1920×1080)"
        case .uhd4k: return "4K (3840×2160)"
        case .vertical1080x1920: return "竖屏 (1080×1920)"
        }
    }
}

/// 项目操作
extension Project {
    /// 添加轨道
    mutating func addTrack(type: TrackType) {
        let count = tracks.filter { $0.type == type }.count + 1
        let name: String
        switch type {
        case .video: name = "视频轨道 \(count)"
        case .audio: name = "音频轨道 \(count)"
        case .subtitle: name = "字幕轨道 \(count)"
        case .effect: name = "特效轨道 \(count)"
        }
        tracks.append(Track(name: name, type: type))
        modifiedAt = Date()
    }

    /// 删除轨道
    mutating func removeTrack(id: UUID) {
        tracks.removeAll { $0.id == id }
        modifiedAt = Date()
    }

    /// 查找包含指定片段的轨道
    func track(containingClip clipId: UUID) -> Track? {
        tracks.first { track in
            track.clips.contains { $0.id == clipId }
        }
    }

    /// 更新轨道
    mutating func updateTrack(_ track: Track) {
        if let index = tracks.firstIndex(where: { $0.id == track.id }) {
            tracks[index] = track
            modifiedAt = Date()
        }
    }
}

// MARK: - 文字操作
extension Project {
    /// 添加文字覆盖层
    mutating func addTextOverlay(_ overlay: TextOverlay) {
        textOverlays.append(overlay)
        modifiedAt = Date()
    }

    /// 删除文字覆盖层
    mutating func removeTextOverlay(id: UUID) {
        textOverlays.removeAll { $0.id == id }
        modifiedAt = Date()
    }

    /// 更新文字覆盖层
    mutating func updateTextOverlay(_ overlay: TextOverlay) {
        if let index = textOverlays.firstIndex(where: { $0.id == overlay.id }) {
            textOverlays[index] = overlay
            modifiedAt = Date()
        }
    }

    /// 获取指定时间点的文字覆盖层
    func textOverlays(at time: CMTime) -> [TextOverlay] {
        textOverlays.filter { overlay in
            CMTimeRangeContainsTime(overlay.timeRange, time: time)
        }
    }
}

// MARK: - 转场操作
extension Project {
    /// 添加转场效果
    mutating func addTransition(_ transition: Transition) {
        transitions.append(transition)
        modifiedAt = Date()
    }

    /// 删除转场效果
    mutating func removeTransition(id: UUID) {
        transitions.removeAll { $0.id == id }
        modifiedAt = Date()
    }

    /// 更新转场效果
    mutating func updateTransition(_ transition: Transition) {
        if let index = transitions.firstIndex(where: { $0.id == transition.id }) {
            transitions[index] = transition
            modifiedAt = Date()
        }
    }

    /// 获取两个片段之间的转场
    func transition(from clipId: UUID, to nextClipId: UUID) -> Transition? {
        transitions.first { $0.fromClipId == clipId && $0.toClipId == nextClipId }
    }
}

// MARK: - 滤镜操作
extension Project {
    /// 设置全局滤镜
    mutating func setGlobalFilter(_ filter: VideoFilter?) {
        globalFilter = filter
        modifiedAt = Date()
    }
}
