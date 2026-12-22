import UIKit
import CoreHaptics

/// All haptics in one place. Generators are prepared ahead so there is no lag.
@MainActor
final class HapticsService {
    var isEnabled = true

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let selection = UISelectionFeedbackGenerator()
    private let notification = UINotificationFeedbackGenerator()
    private var engine: CHHapticEngine?

    init() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        engine?.isAutoShutdownEnabled = true
        try? engine?.start()
    }

    func prepare() {
        guard isEnabled else { return }
        light.prepare(); medium.prepare(); selection.prepare()
    }

    func pickUp() { guard isEnabled else { return }; light.impactOccurred(intensity: 0.7) }
    func targetChanged() { guard isEnabled else { return }; selection.selectionChanged(); selection.prepare() }
    func place() { guard isEnabled else { return }; medium.impactOccurred() }
    func invalidDrop() { guard isEnabled else { return }; soft.impactOccurred(intensity: 0.5) }
    func power() { guard isEnabled else { return }; notification.notificationOccurred(.success) }

    /// Grows with the number of lines cleared.
    func clear(lines: Int) {
        guard isEnabled else { return }
        guard lines > 1, let engine else { rigid.impactOccurred(); return }
        var events: [CHHapticEvent] = []
        for i in 0..<min(lines, 5) {
            let intensity = Float(0.6 + 0.1 * Double(i))
            events.append(CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.7)
                ],
                relativeTime: Double(i) * 0.07))
        }
        play(events, on: engine)
    }

    /// The signature feel: a rising buzz that ends in a sharp tick.
    func harmony() {
        guard isEnabled else { return }
        guard let engine else { notification.notificationOccurred(.success); return }
        let rise = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.3),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
            ],
            relativeTime: 0, duration: 0.32)
        let curve = CHHapticParameterCurve(
            parameterID: .hapticIntensityControl,
            controlPoints: [
                .init(relativeTime: 0, value: 0.3),
                .init(relativeTime: 0.32, value: 1.0)
            ],
            relativeTime: 0)
        let tick = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 1)
            ],
            relativeTime: 0.34)
        do {
            let pattern = try CHHapticPattern(events: [rise, tick], parameterCurves: [curve])
            try engine.start()
            try engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        } catch {
            notification.notificationOccurred(.success)
        }
    }

    func gameOver() {
        guard isEnabled else { return }
        guard let engine else { notification.notificationOccurred(.error); return }
        let thud = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
            ],
            relativeTime: 0, duration: 0.45)
        play([thud], on: engine)
    }

    private func play(_ events: [CHHapticEvent], on engine: CHHapticEngine) {
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            try engine.start()
            try engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        } catch {
            rigid.impactOccurred()
        }
    }
}
