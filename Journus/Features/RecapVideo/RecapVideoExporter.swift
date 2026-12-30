import AVFoundation
import UIKit

// Vẽ từng khung hình của hồi ức rồi ghi thành video dọc
struct RecapVideoExporter {

    enum Failure: Error {
        case cannotDraw
        case cannotWrite
    }

    static let size = CGSize(width: 1080, height: 1920)
    var frameRate: Int32 = 30

    func export(_ scene: RecapScene, cover: UIImage?, to url: URL, onProgress: (Double) -> Void) async throws {
        let view = RecapVideoView(scene: scene)
        await view.showAmbient(of: cover)
        guard let renderer = RecapLayerRenderer(view: view, size: Self.size) else { throw Failure.cannotDraw }

        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: Self.videoSettings)
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: Self.bufferAttributes)
        writer.add(input)
        writer.shouldOptimizeForNetworkUse = true
        guard writer.startWriting() else { throw writer.error ?? Failure.cannotWrite }
        writer.startSession(atSourceTime: .zero)
        do {
            try await writeFrames(of: scene, view: view, renderer: renderer, writer: writer, input: input, adaptor: adaptor, onProgress: onProgress)
        } catch {
            writer.cancelWriting()
            throw error
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(seconds: scene.director.duration, preferredTimescale: 600))
        await Self.finish(writer)
        guard writer.status == .completed else { throw writer.error ?? Failure.cannotWrite }
    }

    // Bản async có sẵn của finishWriting làm app văng lúc ghi xong (thử trên iOS 27), nên tự chờ
    private static func finish(_ writer: AVAssetWriter) async {
        await withCheckedContinuation { continuation in
            writer.finishWriting { @Sendable in continuation.resume() }
        }
    }

    private func writeFrames(
        of scene: RecapScene,
        view: RecapVideoView,
        renderer: RecapLayerRenderer,
        writer: AVAssetWriter,
        input: AVAssetWriterInput,
        adaptor: AVAssetWriterInputPixelBufferAdaptor,
        onProgress: (Double) -> Void
    ) async throws {
        let count = Int(scene.director.duration * Double(frameRate))
        var clips = RecapClips(scene: scene)
        for index in 0..<count {
            try Task.checkCancellation()
            while !input.isReadyForMoreMediaData {
                guard writer.status == .writing else { throw writer.error ?? Failure.cannotWrite }
                try await Task.sleep(for: .milliseconds(2))
            }
            let frame = scene.director.frame(at: Double(index) / Double(frameRate))
            for (photoID, image) in await clips.images(at: frame) {
                view.showVideoFrame(image, of: photoID)
            }
            view.show(frame, progress: CGFloat(index) / CGFloat(max(1, count - 1)))
            guard let pool = adaptor.pixelBufferPool else { throw Failure.cannotWrite }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer, await renderer.draw(into: buffer) else { throw Failure.cannotDraw }
            guard adaptor.append(buffer, withPresentationTime: CMTime(value: Int64(index), timescale: frameRate)) else {
                throw writer.error ?? Failure.cannotWrite
            }
            onProgress(Double(index + 1) / Double(count))
        }
    }

    // MARK: - Settings

    // H.264 để máy nào nhận cũng mở được
    private static var videoSettings: [String: Any] {
        [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(size.width),
            AVVideoHeightKey: Int(size.height),
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2
            ],
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 8_000_000,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ]
    }

    private static var bufferAttributes: [String: Any] {
        [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Int(size.width),
            kCVPixelBufferHeightKey as String: Int(size.height),
            kCVPixelBufferMetalCompatibilityKey as String: true,
            kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any]()
        ]
    }
}

// MARK: - RecapClips

// Chỉ mở video của nơi đang đứng, qua nơi khác thì bỏ
private struct RecapClips {

    let scene: RecapScene
    private var stop: Int?
    private var readers: [UUID: RecapClipReader] = [:]

    init(scene: RecapScene) {
        self.scene = scene
    }

    mutating func images(at frame: RecapFrame) async -> [UUID: CGImage] {
        guard case .hold(let index) = frame.step else { return [:] }
        if index != stop {
            stop = index
            readers = scene.recap.stops[index].shots.reduce(into: [:]) { readers, photo in
                readers[photo.id] = scene.videos[photo.id].map(RecapClipReader.init)
            }
        }
        var images: [UUID: CGImage] = [:]
        for (photoID, reader) in readers {
            images[photoID] = await reader.image(at: Double(frame.elapsed))
        }
        return images
    }
}
