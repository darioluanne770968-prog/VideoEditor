import Foundation
import AVFoundation

/// 轨道模型
struct Track: Identifiable, Equatable {
    let id: UUID
    var name: String
    var type: TrackType
    var clips: [Clip]

    /// 轨道是否静音
    var isMuted: Bool = false

    /// 轨道是否锁定
    var isLocked: Bool = false

    /// 轨道是否可见（仅视频轨道）
    var isVisible: Bool = true

    /// 轨道音量
    var volume: Float = 1.0

    /// 轨道总时长
    var duration: CMTime {
        clips.map { $0.endTime }.max() ?? .zero
    }

    init(
        id: UUID = UUID(),
        name: String,
        type: TrackType,
        clips: [Clip] = []
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.clips = clips
    }

    static func == (lhs: Track, rhs: Track) -> Bool {
        lhs.id == rhs.id
    }
}

/// 轨道类型
enum TrackType: String, Codable {
    case video      // 视频轨道
    case audio      // 音频轨道
    case subtitle   // 字幕轨道
    case effect     // 特效轨道
}

/// 轨道操作
extension Track {
    /// 添加片段
    mutating func addClip(_ clip: Clip) {
        clips.append(clip)
        sortClips()
    }

    /// 移除片段
    mutating func removeClip(id: UUID) {
        clips.removeAll { $0.id == id }
    }

    /// 按起始时间排序片段
    mutating func sortClips() {
        clips.sort { CMTimeCompare($0.startTime, $1.startTime) < 0 }
    }

    /// 查找指定时间点的片段
    func clip(at time: CMTime) -> Clip? {
        clips.first { clip in
            CMTimeCompare(time, clip.startTime) >= 0 &&
            CMTimeCompare(time, clip.endTime) < 0
        }
    }

    /// 检查时间范围是否有冲突
    func hasConflict(for timeRange: CMTimeRange, excluding clipId: UUID? = nil) -> Bool {
        clips.filter { $0.id != clipId }.contains { clip in
            let clipRange = CMTimeRange(start: clip.startTime, duration: clip.duration)
            return CMTimeRangeContainsTimeRange(clipRange, otherRange: timeRange) ||
                   CMTimeRangeContainsTimeRange(timeRange, otherRange: clipRange) ||
                   clipRange.intersection(timeRange).duration > .zero
        }
    }

    /// 获取下一个可用的起始时间
    func nextAvailableStartTime() -> CMTime {
        duration
    }
}
