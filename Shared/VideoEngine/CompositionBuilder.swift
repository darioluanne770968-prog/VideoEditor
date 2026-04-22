import Foundation
import AVFoundation

/// 合成构建器 - 将项目转换为 AVComposition
class CompositionBuilder {

    /// 构建合成
    static func buildComposition(from project: Project) async throws -> CompositionResult {
        let composition = AVMutableComposition()
        let videoComposition = AVMutableVideoComposition()

        // 创建合成轨道
        var compositionVideoTracks: [AVMutableCompositionTrack] = []
        var compositionAudioTracks: [AVMutableCompositionTrack] = []
        // 存储每个片段的原始视频信息用于变换计算
        var clipVideoInfos: [(clip: Clip, compositionTrack: AVMutableCompositionTrack, naturalSize: CGSize, preferredTransform: CGAffineTransform)] = []

        // 处理视频轨道
        for track in project.videoTracks where !track.isMuted && track.isVisible {
            guard let compositionTrack = composition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
            ) else { continue }

            compositionVideoTracks.append(compositionTrack)

            for clip in track.clips {
                // 获取视频的原始尺寸和变换
                if let asset = clip.asset {
                    let videoTracks = try await asset.loadTracks(withMediaType: .video)
                    if let videoTrack = videoTracks.first {
                        let naturalSize = try await videoTrack.load(.naturalSize)
                        let preferredTransform = try await videoTrack.load(.preferredTransform)
                        clipVideoInfos.append((clip, compositionTrack, naturalSize, preferredTransform))
                    }
                }
                try await insertClip(clip, into: compositionTrack, mediaType: .video)
            }
        }

        // 处理音频轨道
        for track in project.audioTracks where !track.isMuted {
            guard let compositionTrack = composition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
            ) else { continue }

            compositionAudioTracks.append(compositionTrack)

            for clip in track.clips {
                try await insertClip(clip, into: compositionTrack, mediaType: .audio)
            }

            // 处理视频片段中的音频
            for videoTrack in project.videoTracks where !videoTrack.isMuted {
                for clip in videoTrack.clips where clip.type == .video {
                    try await insertClip(clip, into: compositionTrack, mediaType: .audio)
                }
            }
        }

        // 配置视频合成
        let renderSize = project.settings.resolution.size
        videoComposition.renderSize = renderSize
        videoComposition.frameDuration = CMTime(value: 1, timescale: CMTimeScale(project.settings.frameRate))

        // 只有在有视频轨道时才创建视频指令
        if !compositionVideoTracks.isEmpty {
            var instructions: [AVMutableVideoCompositionInstruction] = []

            // 为每个片段创建单独的指令，以便应用不同的变换
            for info in clipVideoInfos {
                let instruction = AVMutableVideoCompositionInstruction()
                instruction.timeRange = CMTimeRange(start: info.clip.startTime, duration: info.clip.duration)

                let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: info.compositionTrack)

                // 计算变换：缩放并居中视频
                let transform = calculateTransform(
                    naturalSize: info.naturalSize,
                    preferredTransform: info.preferredTransform,
                    renderSize: renderSize
                )
                layerInstruction.setTransform(transform, at: info.clip.startTime)

                instruction.layerInstructions = [layerInstruction]
                instructions.append(instruction)
            }

            // 如果没有片段信息，使用默认指令
            if instructions.isEmpty {
                let instruction = AVMutableVideoCompositionInstruction()
                instruction.timeRange = CMTimeRange(start: .zero, duration: project.duration)
                var layerInstructions: [AVMutableVideoCompositionLayerInstruction] = []
                for track in compositionVideoTracks {
                    let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
                    layerInstructions.append(layerInstruction)
                }
                instruction.layerInstructions = layerInstructions
                instructions.append(instruction)
            }

            videoComposition.instructions = instructions
        }

        return CompositionResult(
            composition: composition,
            videoComposition: compositionVideoTracks.isEmpty ? nil : videoComposition
        )
    }

    /// 计算视频变换以适应渲染尺寸（缩放并居中）
    private static func calculateTransform(
        naturalSize: CGSize,
        preferredTransform: CGAffineTransform,
        renderSize: CGSize
    ) -> CGAffineTransform {
        // 考虑视频的原始方向，计算实际尺寸
        var videoSize = naturalSize

        // 检查视频是否被旋转（竖屏视频通常有 90 度旋转）
        let isRotated = preferredTransform.b != 0 || preferredTransform.c != 0
        if isRotated {
            videoSize = CGSize(width: naturalSize.height, height: naturalSize.width)
        }

        // 计算缩放比例（适应渲染尺寸，保持宽高比）
        let scaleX = renderSize.width / videoSize.width
        let scaleY = renderSize.height / videoSize.height
        let scale = min(scaleX, scaleY)  // 使用较小的缩放比保持完整视频

        // 计算缩放后的尺寸
        let scaledWidth = videoSize.width * scale
        let scaledHeight = videoSize.height * scale

        // 计算居中偏移
        let offsetX = (renderSize.width - scaledWidth) / 2
        let offsetY = (renderSize.height - scaledHeight) / 2

        // 构建变换矩阵
        var transform = CGAffineTransform.identity

        if isRotated {
            // 对于旋转的视频，先应用原始变换，然后缩放和平移
            transform = preferredTransform
            // 调整原始变换的平移部分
            let tx = preferredTransform.tx * scale
            let ty = preferredTransform.ty * scale
            transform = CGAffineTransform(a: preferredTransform.a, b: preferredTransform.b,
                                          c: preferredTransform.c, d: preferredTransform.d,
                                          tx: tx, ty: ty)
            transform = transform.scaledBy(x: scale, y: scale)
            transform = transform.translatedBy(x: offsetX / scale, y: offsetY / scale)
        } else {
            // 非旋转视频：先缩放，再平移居中
            transform = transform.scaledBy(x: scale, y: scale)
            transform = transform.translatedBy(x: offsetX / scale, y: offsetY / scale)
        }

        return transform
    }

    /// 插入片段到轨道
    private static func insertClip(
        _ clip: Clip,
        into track: AVMutableCompositionTrack,
        mediaType: AVMediaType
    ) async throws {
        // 图片类型没有 AVAsset，需要特殊处理
        guard let asset = clip.asset else {
            // 图片类型跳过，需要在视频合成时单独处理
            return
        }

        let assetTracks = try await asset.loadTracks(withMediaType: mediaType)

        guard let assetTrack = assetTracks.first else {
            // 如果是音频轨道但没有音频，跳过
            return
        }

        try track.insertTimeRange(
            clip.sourceTimeRange,
            of: assetTrack,
            at: clip.startTime
        )

        // 应用速度变化
        if clip.speed != 1.0 {
            let scaledDuration = CMTimeMultiplyByFloat64(
                clip.sourceTimeRange.duration,
                multiplier: Float64(1.0 / clip.speed)
            )
            track.scaleTimeRange(
                CMTimeRange(start: clip.startTime, duration: clip.sourceTimeRange.duration),
                toDuration: scaledDuration
            )
        }
    }

    /// 构建仅用于预览的合成（可能是部分片段）
    static func buildPreviewComposition(
        from project: Project,
        timeRange: CMTimeRange? = nil
    ) async throws -> CompositionResult {
        // 对于预览，使用完整构建
        // 后续可以优化为只构建需要的时间范围
        return try await buildComposition(from: project)
    }
}

/// 合成结果
struct CompositionResult {
    let composition: AVMutableComposition
    let videoComposition: AVMutableVideoComposition?

    /// 获取用于导出的 AVAssetExportSession
    func makeExportSession(preset: String = AVAssetExportPresetHighestQuality) -> AVAssetExportSession? {
        let session = AVAssetExportSession(asset: composition, presetName: preset)
        if let videoComposition = videoComposition {
            session?.videoComposition = videoComposition
        }
        return session
    }

    /// 获取用于播放的 AVPlayerItem
    func makePlayerItem() -> AVPlayerItem {
        let item = AVPlayerItem(asset: composition)
        if let videoComposition = videoComposition {
            item.videoComposition = videoComposition
        }
        return item
    }
}
