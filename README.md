# NegLife

**English** | [Türkçe](README.tr.md)

An Android app for tracking your daily water goal, with a sea that rises and comes to life as you drink.

![Version](https://img.shields.io/badge/version-1.3.1-0A4F78)
![Platform](https://img.shields.io/badge/platform-Android%207.0%2B-2E9E6B)
![License](https://img.shields.io/badge/license-MIT-F2A541)
![Flutter](https://img.shields.io/badge/Flutter-3.38-02569B?logo=flutter&logoColor=white)

<img src="assets/icon/icon.png" alt="NegLife app icon" width="140">

Every glass raises the water on screen and brings new creatures into the sea. Reach your goal and a whale shows up. The app sends a reminder every hour between the times you choose. There is no account to create, and your records are kept on the phone.

> The app's interface is in Turkish only. Where this document names a button or screen, the Turkish label is given in bold with its English meaning next to it.

## Contents

- [Screenshots](#screenshots)
- [Features](#features)
- [Getting started](#getting-started)
- [Tests](#tests)
- [Project structure](#project-structure)
- [How it works](#how-it-works)
- [Permissions and privacy](#permissions-and-privacy)
- [Troubleshooting](#troubleshooting)
- [Known limitations](#known-limitations)
- [Licenses](#licenses)

## Screenshots

<p align="center">
  <img src="docs/screenshots/bugun.png" alt="Today screen: a sea with fish, jellyfish and a turtle at 2,050 of 2,500 ml" width="240">
  <img src="docs/screenshots/gecmis.png" alt="History screen: a 15-day streak and a chart of the last 7 days" width="240">
  <img src="docs/screenshots/akvaryum.png" alt="Aquarium screen: 4 of 7 creatures earned" width="240">
</p>
<p align="center">
  <img src="docs/screenshots/widget.png" alt="Home screen widget with the sea and three glass buttons" width="480">
</p>
<p align="center"><sub>Today, History and Aquarium screens, and the home screen widget below. The screenshots use sample data.</sub></p>

## Features

### Today: a living sea

The sea shows how much of your goal you have reached. The sky follows the time of day.

| Goal reached | Arrives in the sea |
| ---: | --- |
| 20% | A school of fish |
| 40% | Clownfish |
| 60% | Jellyfish |
| 80% | A turtle |
| 100% | A whale |

- **Quick add:** Tap one of three preset glasses. They start at 200, 330 and 500 ml. Long-press a glass to change its amount.
- **Other amounts:** **Diğer** (Other) lets you fill a glass with your finger or type the amount.
- **Pace:** Shows whether you are behind for the time of day, and how much is left until the next creature.
- **Undo:** Removes the last entry with one tap.

### Aquarium: creatures earned with streaks

Meeting your goal on consecutive days earns new creatures. A creature you have earned stays yours even if the streak breaks. You can hide any of them from your sea.

| Streak | Creature |
| ---: | --- |
| 1 day | Starfish |
| 3 days | Seahorse |
| 7 days | Octopus |
| 14 days | Ray |
| 30 days | Shark |
| 60 days | Dolphin |
| 100 days | Narwhal |

### History

- A chart of the last 7 days and a monthly calendar
- The average of days with entries, the current streak and the longest streak
- The entries for a chosen day, each of which can be deleted

Each day's goal is stored separately, so changing your goal does not change the results of past days.

### Reminders

- A notification arrives every hour within your chosen range. The default range is 09:00 to 22:00.
- Buttons on the notification add water or snooze the reminder for 15 minutes without opening the app.
- Once you reach your goal, the rest of the day's reminders are silenced.

### Home screen widget

Shows a small version of your sea on the home screen. Its glass buttons add water without opening the app and play a rising-water animation. The widget is not added automatically. Add it in one of two ways:

- **From the app:** Tap **Ayarlar > Ana ekrana widget ekle** (Settings > Add widget to home screen) and confirm in the window your phone opens.
- **From the home screen:** Long-press an empty spot, open **Widgets** and drag the "NegLife denizi" (NegLife sea) widget onto the home screen.

Removing the widget does not delete any records. When you add it again, today's total appears as before. Drag its edges to resize it.

### Settings

- A daily goal between 500 and 5,000 ml
- A goal suggestion based on body weight (weight × 33 ml, rounded to 100 ml)
- Glass sizes, reminder hours and a test notification
- Light, dark or system appearance

The app shows a warning if the goal is above 4,000 ml or if more than 1,000 ml was drunk in the last hour.

> NegLife is not a medical app. The goal suggestion is only a starting point. If you have a kidney or heart condition, or are pregnant, ask your doctor what your goal should be.

## Getting started

### Requirements

- Flutter 3.38 or later (Dart 3.10.7+)
- Android SDK 36 and JDK 17 or later
- A phone or emulator running Android 7.0 (API 24) or later

Run `flutter doctor` to check your setup.

### Run

From the project folder:

```bash
flutter pub get
flutter run
```

### Build an APK

```bash
flutter build apk --release
```

The file is created at `build/app/outputs/flutter-apk/app-release.apk`. To install it on a connected phone:

```bash
flutter install --release
```

> Release builds are currently signed with the debug key, which is fine for personal use. An APK built on another computer is signed with a different key, so it will not install over an existing copy. Uninstalling the app deletes its records.

## Tests

```bash
flutter analyze
flutter test
```

The tests cover:

- The reminder plan, and silencing once the goal is reached
- Persistence of records, day changes and streak calculation
- Water added from notifications and the widget reaching the records
- The new-creature celebration and the first-run flow
- Screens opening without overflow at several sizes and with large text

## Project structure

```text
lib/
├── main.dart          App entry point, theme and bottom navigation
├── store.dart         Records, goal, streaks and settings
├── reminders.dart     Reminder plan and notifications
├── background.dart    Background work for notifications and the widget
├── creatures.dart     Aquarium creatures and their drawings
├── theme.dart         Colors, fonts and number formats
├── screens/           Onboarding, Today, History, Aquarium, Settings
└── widgets/           Sea scene, charts, glasses, editors

android/app/src/main/kotlin/com/sercanmertyuz/neglife/
├── MainActivity.kt    Android entry activity
├── WaterWidget.kt     Home screen widget and its animation
├── SeaPainter.kt      Draws the sea in the widget
└── Inbox.kt           Stores and processes widget taps

test/                  Unit and widget tests
assets/                App icon and fonts
```

### Packages

| Package | Purpose |
| --- | --- |
| `shared_preferences` | Stores records and settings on the phone |
| `flutter_local_notifications` | Schedules and shows reminders |
| `timezone`, `flutter_timezone` | Schedules notifications in local time |
| `home_widget` | Passes data between the app and the widget |
| `intl`, `flutter_localizations` | Turkish dates, numbers and interface text |

## How it works

**State:** All state lives in `AppStore`, a `ChangeNotifier`. No other state-management package is used.

**Drawing:** The sea and creatures are drawn in code rather than loaded from image files. If animations are turned off on the phone, the scene is shown still.

**Reminder plan:** One daily repeating notification is scheduled for each hour, so reminders keep coming even if the app is not opened for a long time. When the goal is reached, the rest of that day's hours are cancelled and one-off notifications are scheduled for the following days. The daily schedule is restored the next time the app opens.

**Widget entries:** A tap is handled in this order:

1. The amount is written to disk right away (`Inbox.kt`).
2. The widget shows the new total.
3. A Flutter engine started in the background adds the entry to the app's records.

If step 3 fails, nothing is lost: the entry is processed on the next tap or when the app opens.

> **Developer note:** The WorkManager path of the `home_widget` package is disabled on purpose. When WorkManager turned an app component on and off, Android reset the widget, and taps opened the app instead of adding water. Do not remove the related `tools:node="remove"` line in `AndroidManifest.xml`.

## Permissions and privacy

| Permission | Why it is needed |
| --- | --- |
| Post notifications | To show water reminders |
| Exact alarms | To send reminders on the hour |
| Run at startup | To restore reminders after the phone restarts |

The packages used add a few more permissions, such as vibration and viewing network state. The release build has no internet permission. The app has no accounts, ads or analytics.

Android's own backup feature has not been turned off. If Google backup is on for your phone, the app's data may be included in the backup in your Google account.

## Troubleshooting

**No reminders arrive.** If the Settings screen shows **Bildirim izni kapalı** (Notification permission is off), grant the permission, then send a test notification.

**Reminders arrive late.** Remove battery restrictions for NegLife in your phone's battery settings. Some manufacturers restrict background work by default.

**The APK will not install.** The copy on the phone may be signed with a different key. Uninstalling the old copy fixes this, but it also deletes your records.

## Known limitations

- Android is the only target. The `ios/` folder is present, but the iOS app has not been built or tested.
- The interface is in Turkish only.
- There is no in-app backup or restore.
- Only water is tracked. Drinks such as tea and coffee are not counted separately.

## Licenses

The Baloo 2 and Nunito fonts are licensed under the SIL Open Font License 1.1. The license texts are in [OFL-Baloo2.txt](assets/fonts/OFL-Baloo2.txt) and [OFL-Nunito.txt](assets/fonts/OFL-Nunito.txt).

The project code is released under the [MIT License](LICENSE).
