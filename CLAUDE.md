# LiftDays — project context

UIKit + Core Data iOS workout logger (iOS 27 target, Swift 5, Xcode 27). No SwiftUI, no third-party deps.
Owner preferences: plan first and explain, then implement; support both Light and Dark mode; keep future
per-set logging (reps/weight) easy to add.

## Build & run
```sh
xcodebuild -project LiftDays.xcodeproj -scheme LiftDays \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' build
xcrun simctl ui booted appearance dark|light   # check both themes
```
- The `LiftDays/` folder is a **file-system synchronized group**: new `.swift` files are picked up automatically — no `project.pbxproj` edits.
- Files using `NSManagedObjectContext` members need `import CoreData` (MemberImportVisibility is on).
- SourceKit "No such module 'UIKit'" diagnostics in the editor are noise; trust `xcodebuild`.
- No test target exists yet.

## Architecture — MVC + Repository (LiftDays/)
UIKit **MVC**: view controllers own screen logic and edit plain value-type models (`WorkoutDraft` …);
`WorkoutRepository` is the only code that touches Core Data. Views are dumb (configured via `configure(...)` + closures).
**Put new files in the matching folder:**

```
LiftDays/
├── App/            AppDelegate (Core Data container), SceneDelegate, Info.plist, LiftDays.entitlements
├── Controllers/    RootViewController (storyboard root/router), Splash, ProfileChooser, Calendar,
│                   WorkoutDay, MusclePicker, ExercisePicker, Celebration,
│                   ProfileSetup, Profile, WeighIn  (all *ViewController.swift)
├── Models/         Muscle, DailyThought, Celebration
│   ├── Workout/    WorkoutDraft (+MuscleSessionDraft), ExerciseDraft, ExerciseMetric, CalorieEstimate, WorkoutDatePolicy
│   ├── ReminderTime (hour/minute as minutes-after-midnight + upcomingFireDates)
│   └── Body/       UnitSystem (metric/imperial + parseDecimal), BMI (+BMICategory), WeighInPolicy, ProfileDraft
├── Persistence/    CoreDataModels (NSManagedObject classes), WorkoutRepository, ProfileRepository, LiftDays.xcdatamodeld
├── Services/       ReminderScheduler (local notifications: weekly weigh-in + daily workout)
├── Views/
│   ├── Cells/      DayCell, MuscleTileCell, MuscleHeaderView, ExerciseCell
│   ├── Components/ PaddedLabel, BMICardView
│   ├── Charts/     WeightChartView (SwiftUI + Swift Charts — the only SwiftUI; hosted via UIHostingConfiguration)
│   └── Splash/     SplashBackgroundView, DumbbellLoaderView
├── Theme/          AppTheme (color tokens, primary button config)
├── Extensions/     UIColor+Hex, UIFont+Traits, UIAlertController+Error, UIViewController+ValueEntry
└── Resources/      Assets.xcassets, Base.lproj (Main + LaunchScreen storyboards)
```
- `project.pbxproj` paths: `INFOPLIST_FILE = LiftDays/App/Info.plist`, `CODE_SIGN_ENTITLEMENTS = LiftDays/App/LiftDays.entitlements`, sync-group exception `App/Info.plist`. Update these if those two files move.

| File | Notes |
|---|---|
| `App/AppDelegate.swift` | Core Data container. `storeSchemaVersion` (currently 2): bumping it **wipes the local store** once on next launch. Load errors go to `storeLoadError` (no fatalError). |
| `App/SceneDelegate.swift` | Sets `window.tintColor = AppTheme.accent`. Storyboard `Main` hosts `RootViewController`. |
| `Controllers/RootViewController.swift` | Installs splash, then routes profile chooser ⇄ calendar via `install(child:)` (crossfade when animated); error screen on store failure. Selected profile in `UserDefaults["selectedProfileID"]`. |
| `Theme/AppTheme.swift` | **Single "Midnight Neon" theme** used in both Light and Dark mode — `SceneDelegate` forces `window.overrideUserInterfaceStyle = .dark` so system UI matches. Tokens: background `#0B1020` navy, surface `#161E36`, surfaceSecondary `#212B4A`, border/divider `#2A3760`, accent/accentFill `#C7F000` lime (primary actions), accentSecondary `#3DE0FF` cyan (chart target, stats, secondary info), onAccent `#0B1020`, primaryText `#EEF2FF`, secondaryText `#8E9AC0`, splash*. `styleCard(_:)` = surface + 1 pt border + rounded corners — use it for custom cards. Never hard-code colours. (`UIColor.dynamic` in Muscle/BMI now always resolves to its dark variant.) |
| `Models/Muscle.swift` | `enum Muscle`: chest, back, biceps, triceps, core, shoulders, legs, **cardio**, other (9, shown 3×3). `metric`: cardio → `.minutes` (1…300, step 5, default 20), others → `.sets` (1…20, default 3). title, shortTitle, SF symbol, dynamic color, alphabetized `exercises` catalog. |
| `Models/Workout/*` | `WorkoutDraft{sessions, calories}`, `MuscleSessionDraft` (+`metric`, `total`), `ExerciseMetric` (`format` → "4 sets" / "25 min" / "1 hr 15 min"), `ExerciseDraft{name, sets, durationMinutes}` with `draft[metric]`, `CalorieDraft` + `CalorieIntensity` (MET), `WorkoutDatePolicy` (future days not editable). |
| `Persistence/CoreDataModels.swift` | `UserProfile ─< WorkoutDay ─< MuscleSession(muscleID, order) ─< ExerciseEntry(name, sets, durationMinutes, order)`. Hand-written classes (no codegen). Plus `UserProfile` body fields (heightCm, targetWeightKg (0 = none), unitSystemID, weighInReminderEnabled) and `UserProfile ─< WeightEntry(date, weightKg)` (one per day). **Model is versioned**: v1, v2 (`ExerciseEntry.durationMinutes`), `LiftDays 3.xcdatamodel` (body metrics), **`LiftDays 4.xcdatamodel` (current: `UserProfile.workoutReminderEnabled` (default NO for migrated profiles), `workoutReminderMinutes` (default 1140 = 7 PM))**. Add a new version for future changes (lightweight migration keeps data) instead of bumping `storeSchemaVersion`. |
| `Persistence/ProfileRepository.swift` | profiles, `createProfile(ProfileDraft)` (also logs first weight), `update`, `setTargetWeight`, `setReminderEnabled`, `weights(for:)`, `logWeight` (replaces same-day), `deleteWeight`. |
| `Persistence/WorkoutRepository.swift` | `days(in:)`, `draft(on:)`, `save(_:on:profile:)` (rewrites the day's graph; empty draft deletes the day), `customExerciseNames(for:profile:)`. |
| `Controllers/CalendarViewController.swift` | Month grid (respects `firstWeekday`), Today button; `DayCell` shows **only muscle tags**. |
| `Controllers/WorkoutDayViewController.swift` | Section per muscle, `ExerciseCell` steppers (sets/minutes), tap row to type exact value, swipe-delete, Edit to reorder within a muscle, "Add muscle or cardio", calories row. **Auto-saves every change**. **Finish Workout** → appreciation card → pop. Empty past day auto-presents the muscle picker. |
| `Controllers/MusclePickerViewController.swift` | Sheet **"What did you train?"**, 3×3 `MuscleTileCell` grid. |
| `Controllers/ExercisePickerViewController.swift` | Only the chosen muscle's exercises + customs; search; bottom bar with metric stepper (tap value to type) + Add. |
| `Controllers/ProfileSetupViewController.swift` | Form (modes `.create` / `.edit` / `.complete` for pre-v3 profiles with "Later"): name, Metric/Imperial (converts typed values), height (cm or ft+in), current weight, optional target, Monday reminder; live `BMICardView` preview; validation via `ProfileDraft`. |
| `Controllers/ProfileViewController.swift` | Opened from the calendar's person icon: BMI card, chart (1M/3M/6M/1Y/All) + stats (Current / Change / To target), Log Weight + history (swipe delete), Edit Profile, Target Weight, Monday Reminder toggle, Switch Profile. Distinct reuse IDs per row kind. |
| `Controllers/WeighInViewController.swift` | Sheet (`.weekly` with "Skip this week", or `.manual`; optional `date:` to log a past day): pre-filled with last weight in profile units, ±0.1 stepper; Save → `CelebrationViewController` with change + target message. |
| `Services/ReminderScheduler.swift` | **Local** notifications (no Push capability / paid account needed). Per enabled profile: weigh-in = next 4 Mondays 17:00 (skip logged/skipped weeks); workout = next 14 days at the chosen time (skip today if a workout is logged). IDs `weighin.<id>.<day>` / `workout.<id>.<day>`; `refresh(using:)` on launch and after weight/profile/toggle/time changes and when today's workout status flips (`WorkoutDayViewController.persist`). Delegate in `SceneDelegate`; foreground banner only if still needed; tapping a workout reminder posts `.openTodaysWorkout` → calendar pushes today's page (pending ID survives cold launch). Window lapses if the app isn't opened for 14 days. |
| `Models/Body/WeighInPolicy.swift` | Weeks start Monday; `isDue` = nothing logged since this Monday and week not skipped (skip stored in UserDefaults `weighInSkippedWeek.<id>`). Calendar shows the weigh-in sheet when due (once per launch/foreground if cancelled) and the `.complete` setup once for profiles without height. |
| `Controllers/CelebrationViewController.swift` | Square card from a `Celebration` (symbol, tint, headline, count-up value + unit, message, detail, button); spring pop-in, confetti, success haptic; Reduce Motion → static. |

## Future: per-set logging (deferred by owner)
Add `SetLog(reps, weightKg, order)` entity under `ExerciseEntry` and `var setLogs: [SetDraft]` on `ExerciseDraft`
(comment marks the spot); `sets` can derive from `setLogs.count`. Bump `storeSchemaVersion` or add a model version.

## History
- **Session 1 (2026-11-27) — done, verified by build + simulator screenshots in both themes:**
  1. Removed workout splits (`WorkoutType`); muscle-first model with the 8 muscles above.
  2. Tap day → muscle picker → muscle sections → exercise list filtered to that muscle, with sets.
  3. Full Light/Dark theming (AppTheme tokens, AccentColor asset light/dark, window tint).
  4. Fixes: calories no longer creates orphan `WorkoutDay`s; no fatalError on store load; entries ordered; split the 560-line ViewController into per-screen files.
  - Old data was intentionally wiped (schema version 2). Nothing committed yet.
  - Not yet hand-tested by tapping: stepper, swipe-delete, reorder.

- **Session 2 (2026-11-27) — Splash screen, done, verified by build + timed simulator screenshots (dark & light):**
  - Tagline **"Show up. Lift. Log it."**; loader = dumbbell that lifts 6pt per rep while its bar fills once (4s) with accent.
  - Two-stage launch: `LaunchScreen.storyboard` uses named color `SplashBackground` (light `F7F8F2` / dark `0B0B0B`) → in-app splash → 0.35s crossfade into the app (no white flash).
  - Not yet checked: the Reduce Motion path, and Dynamic Type at very large sizes.

- **Session 3 (2026-11-27) — done, verified by build + simulator screenshots:** Cardio category; picker title "What did you train?"; calorie result celebration card (count-up kcal, confetti, message scaled by kcal); Finish Workout button with random appreciation ("Great work! 💪", "Beast mode: complete." …) showing strength sets (cardio rounds listed separately) + calories.
  - Simulator demo tip: zsh doesn't word-split unquoted `$var`, so pass launch args separately.

- **Session 5 (2026-11-27):** Reorganized into MVC folders (above). `ViewController` renamed `RootViewController` (storyboard updated); private view classes extracted to `Views/`; three duplicate private `UIFont` helpers merged into `Extensions/UIFont+Traits.swift`; `WorkoutDomain.swift` split into `Models/Workout/*`. Build + launch verified.
- **Session 4 (2026-11-27):** Cardio logs duration (minutes) instead of sets/rounds, everywhere (picker bottom bar, day rows, header totals, finish card "+ 1 hr 40 min of cardio"). Tap an exercise row, or the value in the picker, to type an exact number (`Extensions/UIViewController+ValueEntry.swift` → `presentValueEntry`). Model v2 added; v1→v2 migration verified with a script (old entry kept sets=4, durationMinutes=0).

- **Session 6 (2026-11-27) — Body metrics:** BMI (WHO categories) from height + latest weight; Metric/Imperial per profile; weekly Monday weigh-in (due Mon→Sun) + local Monday 5 PM reminder; Swift Charts progress chart with dashed target line; calorie popup pre-fills weight in profile units. Verified: build, v2→v3 migration script (old profile kept, heightCm=0), 21 logic checks (BMI boundaries, unit round-trips, WeighInPolicy), simulator screenshots (profile dark/imperial, weigh-in light/dark, setup form), permission prompt appears. **Not verified**: actual notification delivery (couldn't tap "Allow" in headless simulator).

- **Session 7 (2026-11-27):** Calendar header: left = initials avatar + "Hi <FirstName> 👋" + date (tap → profile), right = Today capsule; nav bar hidden on the calendar only. Thought of the day now random per launch. Calendar header screenshot-verified in Session 8.
- **Session 8 (2026-11-27):** Backfill weigh-ins: day page "Session" section has a **Body weight** row (shows that day's weight or "Log") → `WeighInViewController(mode: .manual, date:)` which logs for that date (replaces same-day entry; "change" compares to the entry before that date). Cancelling the auto muscle picker no longer pops the day page. Calorie popup pre-fills that day's weight first. Note: an unanswered notification-permission alert persists across reinstalls in the simulator — reboot the sim to clear it.

- **Session 9 (2026-11-27):** Daily workout reminder at a user-chosen time: set in the profile form (REMINDERS section: switch + compact time picker, default on at 7 PM for new profiles) and Profile → "Daily Workout Reminder" + "Time". Model v4. Verified: build, v3→v4 migration script, ReminderTime logic checks, screenshots of form + profile settings. Not verifiable in simulator: actual delivery (simctl can't grant notification permission).

- **Session 10 (2026-11-27):** Day page fixes. (1) Finish Workout button is always visible on editable days, disabled with "Add an exercise to finish" until there's ≥1 exercise (it used to be hidden, which looked broken). (2) A muscle is only added once an exercise is picked (`presentExercisePicker(for: Muscle)` creates the section on Add; cancelling adds nothing). Empty muscles are pruned on load and when leaving the page (`pruneEmptyMuscles`), which also cleans data saved by older versions.

- **Session 11 (2026-11-27):** Midnight Neon theme (one look in Light + Dark), card borders, muscle-coloured header bars on the day page, cyan secondary accent, single-value AccentColor/SplashBackground assets. Verified with paired light/dark screenshots (identical).

- **Session 12 (2026-11-27):** Fixed the Finish Workout / celebration card cropping (seen on iPhone 15 Plus with a long summary). Causes: centre-aligned stack left multi-line labels without a width (they stayed one line and truncated), and the forced-square card could beat the text height. Now: labels pinned to the card width + `preferredMaxLayoutWidth` set in `viewDidLayoutSubviews`; card height fits content (min square), capped to the safe area, content in a `UIScrollView`; text labels have `.required` vertical compression resistance so they scroll instead of squeezing. Verified on an iPhone 15 Plus simulator at Large, AX-Medium and AX-XXXL text sizes. Tip: test layouts with `xcrun simctl ui <udid> content_size accessibility-extra-extra-extra-large`.

## Splash screen (implemented)
| File | Role |
|---|---|
| `Controllers/SplashViewController.swift` | Icon + rounded "LiftDays" wordmark, tagline, "THOUGHT OF THE DAY" card, loader + "Warming up…". Bar fills once over 4s; finishes when ≥4s elapsed AND `prepare` (Core Data load) ran; tap skips once loaded. Single VoiceOver element. |
| `Views/Splash/SplashBackgroundView.swift` | Vertical gradient (`splashTop`→`splashBottom`), two radial lime/olive glows drifting (12–14s), diagonal knurling texture. CGColors refreshed on trait change. |
| `Views/Splash/DumbbellLoaderView.swift` | CAShapeLayer dumbbell; `startAnimating(duration:)` (single bar fill + looping lift & plate pulse), `finish(completion:)` snaps full then scales/fades. |
| `Models/DailyThought.swift` | 40 original lines; `random()` picks one per launch, never repeating the previous launch (last index in UserDefaults `lastThoughtIndex`). |
- Root `RootViewController.viewDidLoad` installs the splash; its `onFinish` → `route(animated: true)`; `install(child:)` crossfades when `currentTransitionAnimated` is set.
- Splash color tokens live in `AppTheme` (`splashTop/Bottom/Glow/Texture/Card`).
- Reduce Motion: no glow drift, lift or plate pulse; bar fill only.
