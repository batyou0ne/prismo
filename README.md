# Prismo

An original block puzzle for iOS. Swift 6 + SwiftUI, Apple frameworks only, no external dependencies.

## Open and run

1. Open `Prismo.xcodeproj` in Xcode 16 or later.
2. Select the Prismo target > Signing & Capabilities, pick your Team, and change the bundle ID from `com.example.prismo` to your own.
3. Choose an iPhone simulator or your iPhone and press Run (Cmd+R).

Engine tests: open `PrismoEngine/Package.swift` in Xcode and press Cmd+U, or run `swift test` inside `PrismoEngine`.

If Xcode can't open the project file (it uses the Xcode 16 folder format), create a new iOS App project named Prismo (SwiftUI, iOS 17), delete its generated files, drag the `Prismo` folder in, and add `PrismoEngine` with File > Add Package Dependencies > Add Local.

## Layout

```
Prismo.xcodeproj
Prismo/                 the app (MVVM)
  App/                  PrismoApp, AppModel (navigation + services), RootView
  DesignSystem/         Palette, Typography, Metrics, button styles
  Services/             Haptics (Core Haptics), Sound (synthesized, no audio files),
                        Persistence (JSON + UserDefaults), Settings
  ViewModels/           GameViewModel (drag/drop, outcomes -> feel), TowerSession (tower runs), effect models
  Views/Game/           GameScreen, BoardView, TrayView, GemTile, PrismMeter, ScoreHeader
  Views/Overlays/       PowerPicker, Pause, GameOver
  Views/Home/           HomeScreen, Settings, HowToPlay
  Views/Tower/          TowerScreen, lens pick, floor cleared, run summary, all tower texts
  Views/Effects/        Aurora background, shard bursts, score popups
  Resources/            Assets (app icon, accent color)
PrismoEngine/           Swift package: all rules, no UI, engine + tower tests
```

## What's in the game

- 8×8 board, 3-piece tray, drag to place, rows and columns clear.
- Harmony clears: a line of one color scores 3× and charges the Prism meter.
- Prism meter: when full, pick Turn (rotate a piece), Recast (new tray) or Flare (clear 3×3).
- Keep slot: drag a piece onto Keep to save it.
- Streak multiplier up to ×3, multi-line bonus, perfect-board bonus.
- Fair dealer: every new tray has at least one piece that fits.
- Daily Prism: same starting board and pieces for everyone each day, a target score and a daily streak.
- Game feel: piece floats above the finger, snaps with tolerance, ghost preview, glowing lines that will clear, spring return on a bad drop, glass-shard bursts, line sweeps, score popups, board shake on big clears, haptics for every step, synthesized sounds.
- Saving: the current run is saved after every move and when the app goes to the background; Continue appears on the home screen.
- Settings: sound, haptics, reduce motion. How to play screen.

## Broken Prism Tower

A roguelite mode, started from the home screen.

- 12 floors in 3 acts (Glass Steps, Violet Gallery, Reverse Light). Each floor is a fresh board with a score target and a piece limit. Reach the target to climb; run out of pieces or moves and the climb ends.
- Lenses: before the first floor and after every cleared floor, pick one of three. Lenses bend the rules for the whole run (bonus points per line, Harmony with one off-color gem, longer streak grace, extra pieces, a one-time Glass Shield, and more). 16 lenses; 8 are open at the start.
- Wardens on floors 4, 8 and 12 break a rule: the Column Warden (only columns clear), Heavy Violet (a large violet piece in every tray, violet lines are never Harmony), Reverse Tide (the tray turns after every move, Keep is sealed).
- The tower remembers: every finished climb unlocks a new lens, plus one for each Warden beaten. Beating a Warden for the first time reveals a journal page of the story.
- The run is saved after every move; "Continue climb" appears on the home screen. "Give up climb" is in the pause menu.

Where the code lives:

- Engine: `FloorRules` (a floor's goal and rule changes, stored in `GameState.tower`, so Endless and Daily are unchanged), `Lens`, `Warden`, `TowerPlan` (all floor targets and limits, for balancing), `TowerRun` (one climb, Codable), `TowerProgress` (unlocks between runs). Tests in `TowerTests.swift`.
- App: `TowerSession` runs a climb and creates a `GameViewModel` in `.tower` mode for each floor. Texts are all in `Views/Tower/TowerText.swift`.

## Notes

- The code was written without a Swift compiler available (also the Broken Prism Tower update), so the first build may show a few small errors. Paste them back and they get fixed quickly.
- Two older engine tests expected no perfect-board bonus on a board that emptied; they now leave one gem on the board.
- No ads or in-app purchases yet; there's room for them later.
