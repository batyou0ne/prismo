import AVFoundation

/// Tiny synthesizer: every sound is generated in code at launch,
/// so the game ships with no audio files and no dependencies.
@MainActor
final class SoundService {
    enum Effect: CaseIterable {
        case pickUp, place, clear, multiClear, harmony, power, gameOver, newBest
    }

    var isEnabled = true

    private let engine = AVAudioEngine()
    private let mixer = AVAudioMixerNode()
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayer = 0
    private var buffers: [Effect: AVAudioPCMBuffer] = [:]
    private let format: AVAudioFormat
    private var started = false

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        engine.attach(mixer)
        engine.connect(mixer, to: engine.mainMixerNode, format: format)
        mixer.outputVolume = 0.55
        for _ in 0..<6 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: mixer, format: format)
            players.append(p)
        }
        for effect in Effect.allCases {
            buffers[effect] = makeBuffer(for: effect)
        }
    }

    func play(_ effect: Effect) {
        guard isEnabled, let buffer = buffers[effect] else { return }
        if !started || !engine.isRunning {
            do { try engine.start(); started = true } catch { return }
        }
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: [])
        player.play()
    }

    // MARK: Synthesis

    /// One note: frequency in Hz, start and length in seconds, loudness 0…1.
    private struct Note {
        var freq: Double
        var start: Double
        var length: Double
        var gain: Double = 0.5
        var bright: Bool = false
    }

    private func notes(for effect: Effect) -> [Note] {
        switch effect {
        case .pickUp:
            return [Note(freq: 880, start: 0, length: 0.05, gain: 0.25)]
        case .place:
            return [Note(freq: 220, start: 0, length: 0.09, gain: 0.55),
                    Note(freq: 440, start: 0, length: 0.05, gain: 0.2)]
        case .clear:
            return [Note(freq: 659.3, start: 0, length: 0.18, bright: true),
                    Note(freq: 987.8, start: 0.06, length: 0.22, bright: true)]
        case .multiClear:
            return [Note(freq: 523.3, start: 0, length: 0.2, bright: true),
                    Note(freq: 659.3, start: 0.06, length: 0.2, bright: true),
                    Note(freq: 784.0, start: 0.12, length: 0.24, bright: true),
                    Note(freq: 1046.5, start: 0.18, length: 0.3, bright: true)]
        case .harmony:
            let scale = [523.3, 659.3, 784.0, 987.8, 1174.7, 1568.0]
            return scale.enumerated().map { i, f in
                Note(freq: f, start: Double(i) * 0.05, length: 0.35, gain: 0.35, bright: true)
            }
        case .power:
            return [Note(freq: 392, start: 0, length: 0.15, gain: 0.4),
                    Note(freq: 784, start: 0.08, length: 0.3, gain: 0.4, bright: true)]
        case .gameOver:
            return [Note(freq: 392, start: 0, length: 0.3, gain: 0.4),
                    Note(freq: 311.1, start: 0.2, length: 0.3, gain: 0.4),
                    Note(freq: 261.6, start: 0.4, length: 0.6, gain: 0.4)]
        case .newBest:
            return [Note(freq: 784, start: 0, length: 0.15, bright: true),
                    Note(freq: 1046.5, start: 0.1, length: 0.15, bright: true),
                    Note(freq: 1568, start: 0.2, length: 0.4, bright: true)]
        }
    }

    private func makeBuffer(for effect: Effect) -> AVAudioPCMBuffer? {
        let notes = notes(for: effect)
        let duration = (notes.map { $0.start + $0.length }.max() ?? 0.1) + 0.02
        let sampleRate = format.sampleRate
        let frames = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames
        for i in 0..<Int(frames) { data[i] = 0 }

        for note in notes {
            let startFrame = Int(note.start * sampleRate)
            let count = Int(note.length * sampleRate)
            for n in 0..<count {
                let idx = startFrame + n
                guard idx < Int(frames) else { break }
                let t = Double(n) / sampleRate
                // Fast attack, exponential decay: a soft "glass" pluck.
                let attack = min(1, t / 0.004)
                let decay = exp(-t * (note.bright ? 9 : 22))
                var s = sin(2 * .pi * note.freq * t)
                if note.bright { s += 0.3 * sin(2 * .pi * note.freq * 2.01 * t) }
                data[idx] += Float(s * attack * decay * note.gain * 0.6)
            }
        }
        // Soft clip so stacked notes never crackle.
        for i in 0..<Int(frames) { data[i] = Float(tanh(Double(data[i]))) }
        return buffer
    }
}
