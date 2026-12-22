import SwiftUI

/// Draws every live shard burst in one Canvas, so dozens of particles stay smooth.
struct ShardBurstView: View {
    let bursts: [ShardBurst]
    private let gravity: CGFloat = 900

    var body: some View {
        TimelineView(.animation(paused: bursts.isEmpty)) { context in
            Canvas { gc, _ in
                let now = context.date
                for burst in bursts {
                    let t = now.timeIntervalSince(burst.createdAt)
                    guard t >= 0, t < ShardBurst.lifetime else { continue }
                    let progress = t / ShardBurst.lifetime
                    let alpha = 1 - progress * progress
                    for shard in burst.shards {
                        let x = shard.origin.x + shard.velocity.dx * t
                        let y = shard.origin.y + shard.velocity.dy * t + 0.5 * gravity * t * t
                        let size = shard.size * (1 - 0.5 * progress)
                        let rect = CGRect(x: -size / 2, y: -size / 2, width: size, height: size * 0.7)
                        let transform = CGAffineTransform(translationX: x, y: y)
                            .rotated(by: shard.rotation + shard.spin * t)
                        let path = Path(roundedRect: rect, cornerRadius: size * 0.2).applying(transform)
                        gc.fill(path, with: .color(Palette.color(for: shard.color).opacity(alpha)))
                        gc.stroke(path, with: .color(.white.opacity(alpha * 0.6)), lineWidth: 0.8)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}
