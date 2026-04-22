import Foundation
import AVFoundation

/// 视频/音频片段模型
struct Clip: Identifiable, Equatable {
    var id: UUID
    let asset: AVAsset?  // 图片类型时可能为 nil
    let sourceURL: URL

    /// 在源素材中的时间范围
    var sourceTimeRange: CMTimeRange

    /// 在时间线上的起始时间
    var startTime: CMTime

    /// 片段类型
    var type: ClipType

    /// 片段名称
    var name: String

    /// 缩略图
    var thumbnail: CGImage?

    /// 音量 (0.0 - 1.0)
    var volume: Float = 1.0

    /// 播放速度
    var speed: Float = 1.0

    /// 滤镜效果
    var filter: VideoFilter?

    /// 变换属性
    var transform: ClipTransform = ClipTransform()

    /// 片段时长（考虑速度）
    var duration: CMTime {
        CMTimeMultiplyByFloat64(sourceTimeRange.duration, multiplier: Float64(1.0 / speed))
    }

    /// 在时间线上的结束时间
    var endTime: CMTime {
        CMTimeAdd(startTime, duration)
    }

    init(
        id: UUID = UUID(),
        asset: AVAsset?,
        sourceURL: URL,
        sourceTimeRange: CMTimeRange,
        startTime: CMTime = .zero,
        type: ClipType,
        name: String
    ) {
        self.id = id
        self.asset = asset
        self.sourceURL = sourceURL
        self.sourceTimeRange = sourceTimeRange
        self.startTime = startTime
        self.type = type
        self.name = name
    }

    /// 异步创建 Clip（自动获取 duration）
    static func create(
        id: UUID = UUID(),
        asset: AVAsset,
        sourceURL: URL,
        sourceTimeRange: CMTimeRange? = nil,
        startTime: CMTime = .zero,
        type: ClipType,
        name: String
    ) async throws -> Clip {
        let duration = try await asset.load(.duration)
        let timeRange = sourceTimeRange ?? CMTimeRange(start: .zero, duration: duration)
        return Clip(
            id: id,
            asset: asset,
            sourceURL: sourceURL,
            sourceTimeRange: timeRange,
            startTime: startTime,
            type: type,
            name: name
        )
    }

    static func == (lhs: Clip, rhs: Clip) -> Bool {
        lhs.id == rhs.id
    }
}

/// 片段类型
enum ClipType: String, Codable {
    case video
    case audio
    case image
}

/// 片段变换属性
struct ClipTransform: Equatable {
    /// 位置偏移 (归一化 0-1)
    var position: CGPoint = CGPoint(x: 0.5, y: 0.5)

    /// 缩放比例
    var scale: CGFloat = 1.0

    /// 旋转角度（度）
    var rotation: CGFloat = 0

    /// 不透明度 (0-1)
    var opacity: CGFloat = 1.0

    /// 是否水平翻转
    var flipHorizontal: Bool = false

    /// 是否垂直翻转
    var flipVertical: Bool = false

    /// 获取 CGAffineTransform
    func affineTransform(for size: CGSize) -> CGAffineTransform {
        var transform = CGAffineTransform.identity

        // 移动到中心
        transform = transform.translatedBy(x: size.width * position.x, y: size.height * position.y)

        // 旋转
        transform = transform.rotated(by: rotation * .pi / 180)

        // 缩放
        var scaleX = scale
        var scaleY = scale
        if flipHorizontal { scaleX *= -1 }
        if flipVertical { scaleY *= -1 }
        transform = transform.scaledBy(x: scaleX, y: scaleY)

        // 移回原点
        transform = transform.translatedBy(x: -size.width / 2, y: -size.height / 2)

        return transform
    }
}

/// 片段编辑操作
extension Clip {
    /// 分割片段
    func split(at time: CMTime) -> (Clip, Clip)? {
        let relativeTime = CMTimeSubtract(time, startTime)

        guard relativeTime > .zero && relativeTime < duration else {
            return nil
        }

        let splitPointInSource = CMTimeAdd(sourceTimeRange.start, relativeTime)

        var firstClip = self
        firstClip.sourceTimeRange = CMTimeRange(
            start: sourceTimeRange.start,
            duration: relativeTime
        )

        var secondClip = self
        secondClip.id = UUID()
        secondClip.startTime = time
        secondClip.sourceTimeRange = CMTimeRange(
            start: splitPointInSource,
            duration: CMTimeSubtract(sourceTimeRange.end, splitPointInSource)
        )

        return (firstClip, secondClip)
    }

    /// 裁剪片段开头
    mutating func trimStart(to newStart: CMTime) {
        let delta = CMTimeSubtract(newStart, startTime)
        sourceTimeRange = CMTimeRange(
            start: CMTimeAdd(sourceTimeRange.start, delta),
            duration: CMTimeSubtract(sourceTimeRange.duration, delta)
        )
        startTime = newStart
    }

    /// 裁剪片段结尾
    mutating func trimEnd(to newEnd: CMTime) {
        let newDuration = CMTimeSubtract(newEnd, startTime)
        sourceTimeRange = CMTimeRange(
            start: sourceTimeRange.start,
            duration: newDuration
        )
    }
}
