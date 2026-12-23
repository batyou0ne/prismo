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

    // MARK: Broken Prism Tower

    private var towerRunURL: URL { folder.appendingPathComponent("tower-run.json") }

    func saveTowerRun(_ run: TowerRun) {
        guard let data = try? JSONEncoder().encode(run) else { return }
        try? data.write(to: towerRunURL, options: .atomic)
    }

    func loadTowerRun() -> TowerRun? {
        guard let data = try? Data(contentsOf: towerRunURL) else { return nil }
        return try? JSONDecoder().decode(TowerRun.self, from: data)
    }

    func deleteTowerRun() {
        try? FileManager.default.removeItem(at: towerRunURL)
    }

    /// Unlocked lenses, journal pages and records, kept between runs.
    var towerProgress: TowerProgress {
        get {
            guard let data = defaults.data(forKey: "tower.progress"),
                  let progress = try? JSONDecoder().decode(TowerProgress.self, from: data) else { return TowerProgress() }
            return progress
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) { defaults.set(data, forKey: "tower.progress") }
        }
    }
}
