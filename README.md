# Trance138 — Trance Rhythm Tapper (SwiftUI)

A casual rhythm game: notes fall along 4 lanes; tap in time to the beat at 138 BPM.
The music (kick drum, offbeat bass, hi-hats, and Am–F–C–G synth stabs) is synthesized at runtime.

## Getting Started (Xcode 26.5)
1. New Project → iOS → App. Name: `Trance138`, Interface: SwiftUI, min iOS 17.0.
2. Project → Info → Localizations → click "+" and add Russian.
3. Build Settings → Swift Language Version → **Swift 5** (with strict concurrency disabled).
4. File → Add Package Dependencies → `https://github.com/groue/GRDB.swift` (version 7.0.0 or later); add the GRDB product to your target.
5. Delete `ContentView.swift`. Drag in the folders `App/Models/Services/Game/ViewModels/Views`
   and the `Localizable.xcstrings` file (ensure "Copy items if needed" is selected, "Create groups" is checked, and the target is selected).
6. Signing → select your Team (a free Apple ID works fine); run the app on an iPhone. Note: Audio will only play on a physical device.

## Controls
Tap the lanes (supports multitouch) · use keyboard keys D, F, J, and K · Spacebar to pause.

## Structure
App/ — entry point, DI, scenePhase
Models/ — Note, Chart, Level, Judgment, Draft, Record, settings
Services/ — GRDB, Preferences (UserDefaults), localization, theme + schedule, audio clock, synthesis
Game/ — chart generator (seeded), engine (judgments, combo, gauge)
ViewModels/ — Router (navigation), Game/Select/Records/Settings VMs
Views/ — screens + neon-style components

## Alignment with Technical Requirements (MAUI → Swift)
| Requirement | Implementation |
|---|---|
| Real-time field, collisions, scoring, win/lose, pause, restart | GameEngine + Canvas/TimelineView, hit windows ±50/100/150 ms |
| Results screen + session-best score | ResultsView + SessionStore |
| Shell: 3 levels, parameters, no returning to intermediate states | NavigationStack: Sets → Game → Results (path replacement) |
| Modal page | Pause — .sheet |
| Flyout/TabBar | TabView: Game / Records / Settings |
| Light/dark/system themes (no restart required) | preferredColorScheme + ThemeService |
| Theme scheduling | ThemeService (interval + 30-second timer) |
| Preferences | UserDefaults (theme, language, sound, schedule) |
| Localization (RU/EN, no restart required) | LocalizationService (bundle switching) + String Catalog |
| Image localization | `UIImage(named:in:bundle)` + programmatic fallback for banners |
| CultureInfo | `Locale` + `FormatStyle` for records/dates |
| SQLite: records, drafts, game settings | GRDB: record / draft / gameSetting, migration on startup |
| Autosave on exit/backgrounding | `onDisappear` + `scenePhase` + every 8 seconds |
| Layered architecture, minimal code-behind | Models/ViewModels/Views/Services, commands in the VM |
