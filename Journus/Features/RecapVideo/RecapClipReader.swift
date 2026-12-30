import AVFoundation
import CoreImage

// Đọc hình của vài giây đầu một video, hết thì quay lại từ đầu
actor RecapClipReader {

    // Đủ nét cho thẻ ảnh lớn nhất, đơn vị pixel
    private let maxSide: CGFloat = 1_000
    private let asset: AVURLAsset
    private let context = CIContext()
    private var track: AVAssetTrack?
    private var transform = CGAffineTransform.identity
    private var length: TimeInterval?
    private var reader: AVAssetReader?
    private var output: AVAssetReaderTrackOutput?
    private var upcoming: CMSampleBuffer?
    private var lastTime: TimeInterval = 0
    private var image: CGImage?

    init(url: URL) {
        asset = AVURLAsset(url: url)
    }

    // Thời điểm phải tăng dần để không phải tìm lại từ đầu
    func image(at time: TimeInterval) async -> CGImage? {
        if length == nil { await prepare() }
        guard let length, length > 0 else { return nil }
        let time = time.truncatingRemainder(dividingBy: length)
        if reader == nil || time < lastTime { restart(length: length) }
        lastTime = time
        var latest: CMSampleBuffer?
        while let sample = upcoming ?? output?.copyNextSampleBuffer() {
            upcoming = nil
            // Tấm đầu tiên sau khi quay lại thì lấy luôn
            if sample.presentationTimeStamp.seconds > time, latest != nil || image != nil {
                upcoming = sample
                break
            }
            latest = sample
        }
        if let latest, let picture = makeImage(from: latest) { image = picture }
        return image
    }

    // MARK: - Reading

    private func prepare() async {
        length = 0
        guard let track = try? await asset.loadTracks(withMediaType: .video).first,
              let (transform, range) = try? await track.load(.preferredTransform, .timeRange)
        else { return }
        self.track = track
        self.transform = transform
        length = min(AppDefaults.recapClipDuration, range.end.seconds)
    }

    private func restart(length: TimeInterval) {
        reader?.cancelReading()
        upcoming = nil
        guard let track, let reader = try? AVAssetReader(asset: asset) else { return }
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ])
        output.alwaysCopiesSampleData = false
        guard reader.canAdd(output) else { return }
        reader.add(output)
        reader.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: length, preferredTimescale: 600))
        reader.startReading()
        self.reader = reader
        self.output = output
    }

    // MARK: - Image

    private func makeImage(from sample: CMSampleBuffer) -> CGImage? {
        guard let buffer = sample.imageBuffer, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let source = CIImage(cvImageBuffer: buffer)
        // Core Image tính từ góc dưới còn video tính từ góc trên, nên lật trước rồi lật lại
        let upright = CGAffineTransform(scaleX: 1, y: -1)
            .concatenating(CGAffineTransform(translationX: 0, y: source.extent.height))
            .concatenating(transform)
            .concatenating(CGAffineTransform(scaleX: 1, y: -1))
        let turned = source.transformed(by: upright)
        let scale = min(1, maxSide / max(turned.extent.width, turned.extent.height, 1))
        let picture = turned.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        return context.createCGImage(picture, from: picture.extent.integral, format: .BGRA8, colorSpace: space)
    }
}
