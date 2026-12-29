import AVFoundation
import UIKit

final class LoopingPlayerView: UIView {

    override static var layerClass: AnyClass { AVPlayerLayer.self }

    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?

    func play(_ url: URL) {
        let player = AVQueuePlayer()
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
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
