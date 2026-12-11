<p align="center">
  <img src="docs/images/app-icon.png" width="128" height="128" alt="LiftDays app icon">
</p>

<h1 align="center">LiftDays</h1>

<p align="center">
  <strong>Show up. Lift. Log it.</strong><br>
  A simple workout log for iPhone, built around a calendar.
</p>

<p align="center">
  <img alt="iOS 27 or later" src="https://img.shields.io/badge/iOS-27%2B-0B1020?logo=apple&logoColor=white">
  <img alt="Swift 5" src="https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white">
  <img alt="Built with UIKit and Core Data" src="https://img.shields.io/badge/built%20with-UIKit%20%2B%20Core%20Data-2396F3">
  <img alt="No third-party dependencies" src="https://img.shields.io/badge/dependencies-none-C7F000">
  <img alt="Apache 2.0 license" src="https://img.shields.io/badge/license-Apache%202.0-blue">
</p>

<p align="center">
  <img src="docs/images/store-1-calendar.png" width="19%" alt="Your whole month, at a glance">
  <img src="docs/images/store-2-log.png" width="19%" alt="Log a workout in a few taps">
  <img src="docs/images/store-3-day.png" width="19%" alt="Every exercise. Every set.">
  <img src="docs/images/store-4-calories.png" width="19%" alt="See the calories you burned">
  <img src="docs/images/store-5-progress.png" width="19%" alt="Track your weight and BMI">
</p>

<p align="center">
  <a href="#see-it-in-action">See it in action</a> ·
  <a href="#features">Features</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="#run-it">Run it</a> ·
  <a href="#how-its-built">How it's built</a>
</p>

## What is LiftDays?

LiftDays is a workout log that's quick enough to use every day, even the busy ones.

Open it and you see your month. Every day you trained is tagged with the muscles you worked, so you can tell at a glance what you did and what you skipped. Tap a day, pick what you trained, and you're done. Once a week it asks for your weight, so you can watch yourself get closer to your goal.

This repository has the app's full source code. It's an iPhone app written in Swift with UIKit and Core Data. It uses no third-party libraries and needs no account or server.

**Highlights**

- 📅 **Calendar first.** Your whole month of training on one screen.
- 💪 **Fast logging.** Pick a muscle, then an exercise, then the number of sets. 104 exercises are built in, and you can add your own.
- 🔥 **Calories burned.** A quick estimate based on how hard and how long you trained.
- ⚖️ **Weekly weigh-in.** A check-in every Monday, plus your BMI and a progress chart.
- 🔔 **Smart reminders.** A daily nudge that stays quiet once you've logged your workout.
- 👥 **Profiles.** Several people can share one phone, in kilograms or pounds.
- 🔒 **Private.** No account, no internet, no ads. Everything stays on your phone.

<p align="center"><sub>Screenshots and recordings use a demo profile with made-up data.</sub></p>

## See it in action

<table>
  <tr>
    <td align="center" width="33%"><img src="docs/images/demo-browse.gif" width="220" alt="Browsing the calendar and opening a past workout"></td>
    <td align="center" width="33%"><img src="docs/images/demo-log-workout.gif" width="220" alt="Logging a workout from start to finish"></td>
    <td align="center" width="33%"><img src="docs/images/demo-weigh-in.gif" width="220" alt="Saving a weekly weigh-in and opening the progress chart"></td>
  </tr>
  <tr>
    <td align="center"><b>Browse your month</b><br><sub>Go back through past months, jump to today and open a past workout.</sub></td>
    <td align="center"><b>Log a workout</b><br><sub>Pick muscles, exercises and sets, add cardio, estimate calories, then finish.</sub></td>
    <td align="center"><b>Weekly weigh-in</b><br><sub>Save this week's weight, see what changed, then check your progress.</sub></td>
  </tr>
</table>

<sub>The first two clips play faster than real time.</sub>

## Features

### 📅 Your month at a glance

The calendar is the first thing you see. Each day shows colored tags for the muscles you trained, such as Chest, Back, Legs or Cardio. That makes gaps and patterns easy to spot.

- Use the arrows to go back to earlier months, or tap **Today** to come back.
- Tap any day to see the whole workout: every exercise, every set, and the calories you burned.
- Future days are dimmed. You can log a day's workout once that day arrives.

### 💪 Log a workout in a few taps

1. Tap a day and answer **What did you train?** Choose Chest, Back, Biceps, Triceps, Shoulders, Legs, Core, Cardio or Other.
2. Pick an exercise. Each muscle has its own list (104 exercises in total). You can search the list or add your own exercise.
3. Set how many sets you did and tap **Add**. Cardio is logged in minutes instead of sets.

Fixing a mistake is just as quick:

- Change sets with **+** and **−**, or tap an exercise to type an exact number.
- Swipe left to delete an exercise, or tap **Edit** to drag exercises into a new order.
- Exercises you already added that day are marked, so you don't add one twice.
- Every change saves by itself. There's no Save button to forget.

When you're done, tap **Finish Workout** for a quick recap of your sets, cardio time and calories, with a burst of confetti.

<p align="center">
  <img src="docs/images/screen-pick-exercise.png" width="23%" alt="Chest exercise list with a sets counter">
  <img src="docs/images/screen-custom-exercise.png" width="23%" alt="A custom exercise listed under Your exercises">
  <img src="docs/images/screen-todays-workout.png" width="23%" alt="Today's workout with chest, triceps and cardio">
  <img src="docs/images/screen-workout-logged.png" width="23%" alt="Workout Logged recap card showing 12 sets">
</p>

### 🔥 Calories burned

Tap **Active calories** on any day. Pick how hard you trained (general weight training, big compound lifts, or hard bodybuilding work) and for how long. LiftDays uses your body weight to estimate the calories you burned. See [how the estimate works](#how-calories-are-estimated).

### ⚖️ Weekly weigh-in, BMI and progress

- **Every Monday**, LiftDays asks for your weight. Type it, nudge it with **+** and **−** (0.1 at a time), or tap **Skip this week**.
- After you save, it shows how much your weight changed since last time and how far you are from your target.
- The **BMI card** shows where you sit on the healthy range for your height. BMI is only a rough guide, because it doesn't account for muscle.
- The **progress chart** shows your weight over 1 month, 3 months, 6 months, 1 year or all time. Your target is the dashed line.
- Forgot to weigh in? Open any past day and log your weight for that date.
- Typed the wrong number? Swipe to delete any weigh-in from your history.

<p align="center">
  <img src="docs/images/screen-weigh-in.png" width="30%" alt="Weekly weigh-in screen">
  <img src="docs/images/screen-weigh-in-saved.png" width="30%" alt="Weigh-in saved card with the change and the distance to the target">
  <img src="docs/images/screen-imperial-progress.png" width="30%" alt="Profile with BMI and a weight chart in pounds">
</p>

### 🔔 Reminders that know you've trained

- **Daily workout reminder** at a time you choose (7 PM unless you change it). If you've already logged today's workout, it stays quiet.
- **Monday weigh-in reminder** at 5 PM.
- Tap the workout reminder to go straight to today's page.
- The phone schedules the reminders itself, so they work without internet.

<p align="center">
  <img src="docs/images/screen-reminder.png" width="30%" alt="Workout reminder on the home screen">
  <img src="docs/images/screen-reminder-settings.png" width="30%" alt="Reminder and profile settings">
</p>

### 👥 Profiles for everyone at home

- Several people can share one phone. Each profile has its own workouts, weight, goal and reminders.
- Each profile uses **Metric** (kg and cm) or **Imperial** (lb, feet and inches).
- When you create a profile, the BMI card fills in as you type.
- Profiles keep people's data apart, but they have no password. Anyone holding the phone can open any profile.

<p align="center">
  <img src="docs/images/screen-welcome.png" width="30%" alt="Welcome screen on first launch">
  <img src="docs/images/screen-new-profile.png" width="30%" alt="New profile form with a live BMI card">
  <img src="docs/images/screen-profiles.png" width="30%" alt="Profile chooser with two people">
</p>

### ✨ Little touches

- A **thought of the day** on the launch screen. There are 40 original lines, and you never see the same one twice in a row.
- A dumbbell animation that lifts while the app loads. Tap to skip it.
- One bold dark look, "Midnight Neon", with its own color for each muscle group.
- Haptic taps, and confetti when you finish something.
- Works with bigger text sizes and with the **Reduce Motion** setting.

<p align="center">
  <img src="docs/images/screen-splash.png" width="30%" alt="Launch screen with the thought of the day">
</p>

## Privacy

> **🔒 Data Not Collected**
>
> LiftDays has no accounts, no servers, no analytics and no ads. The app never connects to the internet.

- Workouts, weights and profiles are saved in a database on your phone.
- Reminders are scheduled on the phone itself, not sent from a server.

## Information

<table>
  <tr><td><b>Category</b></td><td>Health &amp; Fitness</td></tr>
  <tr><td><b>Made for</b></td><td>iPhone with iOS 27 or later</td></tr>
  <tr><td><b>Version</b></td><td>1.0</td></tr>
  <tr><td><b>Account</b></td><td>Not needed</td></tr>
  <tr><td><b>Internet</b></td><td>Not needed</td></tr>
  <tr><td><b>Data collected</b></td><td>None</td></tr>
  <tr><td><b>Language</b></td><td>English</td></tr>
  <tr><td><b>License</b></td><td>Free and open source (Apache 2.0)</td></tr>
</table>

## For developers

### Run it

You need a Mac with **Xcode 27 or later**. There's nothing else to install: no packages and no API keys.

```bash
git clone https://github.com/ShubhamNaidu/LiftDays.git
cd LiftDays
open LiftDays.xcodeproj
```

Pick an iPhone simulator and press **⌘R**. On first launch, create a profile, then tap today's date to log a workout.

**On your own iPhone:** select the **LiftDays** target, open **Signing & Capabilities**, choose your team and change the bundle identifier to one of your own. The app only uses local notifications, so a free Apple account is enough.

**From the terminal:**

```bash
xcodebuild -project LiftDays.xcodeproj -scheme LiftDays \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' build
```

### How it's built

| Part | Built with |
|---|---|
| Screens | UIKit, built in code |
| Saved data | Core Data, with 4 model versions that upgrade automatically and keep your data |
| Weight chart | Swift Charts, shown inside UIKit (the only SwiftUI in the app) |
| Reminders | Local notifications (UserNotifications) |
| Animations | Core Animation, with `CAEmitterLayer` for the confetti |
| Language | Swift 5, with code on the main actor by default |
| Libraries | None besides Apple's own |

The code follows **MVC with a repository layer**:

- **View controllers** run each screen. They edit plain Swift values such as `WorkoutDraft` and `ProfileDraft`.
- **Repositories** (`WorkoutRepository` and `ProfileRepository`) are the only code that reads or writes Core Data.
- **Views** only display things. They're set up with `configure(...)` and report taps back through closures.

```text
LiftDays/
├── App/           App and scene delegates, Core Data setup, Info.plist
├── Controllers/   One view controller per screen (calendar, day, pickers, profile…)
├── Models/        Plain Swift types: workouts, muscles, calories, BMI, units, reminders
├── Persistence/   Core Data model (4 versions) and the two repositories
├── Services/      ReminderScheduler for the daily workout and Monday weigh-in reminders
├── Views/         Cells, the BMI card, the weight chart and the splash animation
├── Theme/         Midnight Neon colors and button styles
├── Extensions/    Small UIKit helpers
└── Resources/     Asset catalog and storyboards
```

### Data model

```mermaid
erDiagram
    UserProfile ||--o{ WorkoutDay : "trains on"
    UserProfile ||--o{ WeightEntry : "weighs in"
    WorkoutDay ||--o{ MuscleSession : "covers"
    MuscleSession ||--o{ ExerciseEntry : "includes"

    UserProfile {
        string displayName
        double heightCm
        double targetWeightKg
        string unitSystemID
        bool workoutReminderEnabled
        int workoutReminderMinutes
        bool weighInReminderEnabled
    }
    WorkoutDay {
        date date
        int durationMinutes
        string calorieIntensityCategoryID
        double estimatedActiveCalories
    }
    MuscleSession {
        string muscleID
        int order
    }
    ExerciseEntry {
        string name
        int sets
        int durationMinutes
        int order
    }
    WeightEntry {
        date date
        double weightKg
    }
```

Weights are always saved in kilograms and heights in centimeters. The app converts them for profiles that use pounds and feet.

### How calories are estimated

LiftDays uses the standard MET formula. It counts only the calories burned above what your body uses at rest:

```text
active calories = (MET − 1) × 3.5 × body weight in kg ÷ 200 × minutes
```

| Intensity you pick | MET |
|---|---|
| General resistance training | 3.5 |
| Compound lifts / moderate-hard effort | 5 |
| Vigorous weightlifting / bodybuilding | 6 |

For example, 75 minutes of compound lifts at 77.4 kg gives (5 − 1) × 3.5 × 77.4 ÷ 200 × 75 ≈ 406 calories. It's an estimate, not a measurement.

## Roadmap

- [ ] Log the reps and weight for each set.

## License

LiftDays is released under the [Apache License 2.0](LICENSE).
