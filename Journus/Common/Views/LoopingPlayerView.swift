import AVFoundation
import UIKit

final class LoopingPlayerView: UIView {

    override static var layerClass: AnyClass { AVPlayerLayer.self }

    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?

    // Chỉ lặp vài giây đầu nếu có truyền số giây
    func play(_ url: URL, seconds: Double? = nil, isMuted: Bool = false) {
        let player = AVQueuePlayer()
        player.isMuted = isMuted
        let item = AVPlayerItem(url: url)
        if let seconds { item.forwardPlaybackEndTime = CMTime(seconds: seconds, preferredTimescale: 600) }
        looper = AVPlayerLooper(player: player, templateItem: item)
        self.player = player
        (layer as? AVPlayerLayer)?.player = player
        (layer as? AVPlayerLayer)?.videoGravity = .resizeAspectFill
        player.play()
    }

    func resume() {
        player?.play()
    }

    func stop() {
        player?.pause()
    }
}
