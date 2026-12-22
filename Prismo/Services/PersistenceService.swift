import Foundation
import PrismoEngine

/// Saves runs as JSON in Application Support, and scores in UserDefaults.
@MainActor
final class PersistenceService {
    private let defaults: UserDefaults
    private let folder: URL

    init(defaults: UserDefaults = .standard, fileManager: FileManager = .default) {
        self.defaults = defaults
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        folder = base.appendingPathComponent("Prismo", isDirectory: true)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    // MARK: Best scores

    var bestScore: Int {
        get { defaults.integer(forKey: "best.endless") }
        set { defaults.set(newValue, forKey: "best.endless") }
    }

    func dailyBest(for id: String) -> Int {
        defaults.integer(forKey: "best.daily.\(id)")
    }

    func setDailyBest(_ score: Int, for id: String) {
        if score > dailyBest(for: id) { defaults.set(score, forKey: "best.daily.\(id)") }
    }

    /// Consecutive days the daily target was reached.
    var dailyStreak: Int {
        get { defaults.integer(forKey: "daily.streak") }
        set { defaults.set(newValue, forKey: "daily.streak") }
    }

    var lastDailyWin: String? {
        get { defaults.string(forKey: "daily.lastWin") }
        set { defaults.set(newValue, forKey: "daily.lastWin") }
    }

    // MARK: Runs

    func saveRun(_ state: GameState, slot: String) {
        let url = folder.appendingPathComponent("\(slot).json")
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: url, options: .atomic)
    }

    func loadRun(slot: String) -> GameState? {
        let url = folder.appendingPathComponent("\(slot).json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(GameState.self, from: data)
    }

    func deleteRun(slot: String) {
        try? FileManager.default.removeItem(at: folder.appendingPathComponent("\(slot).json"))
    }
}
