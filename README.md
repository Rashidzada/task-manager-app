# task-manager-app

A ready-to-use offline-first Task Manager app built with Flutter.

This project helps users create, organize, and track daily tasks with local storage, filtering, calendar view, and reminder notifications (including Android reminder sound/vibration support).

## Overview

- App name in UI: `Daily Task Manager`
- Repository name: `task-manager-app`
- Platforms:
  - Android (APK build supported)
  - Windows desktop (debug run supported)
- Storage:
  - Local database using `Isar` (offline-first)
- State management:
  - `Riverpod`

## Features

- Create, edit, and delete tasks
- Mark tasks as completed / pending
- Organize tasks by:
  - Due date
  - Due time
  - Priority (`Low`, `Medium`, `High`)
  - Category/tag
  - Repeat type (`None`, `Daily`, `Weekly`, `Monthly`)
- Views / tabs:
  - `Today`
  - `Upcoming`
  - `Month` (calendar view)
  - `Completed`
- Search and filter tasks
- Dashboard summary card
- Reminder notifications (Android)
  - Local notifications
  - Sound enabled
  - Vibration enabled
  - Exact alarm support (when permission is available)
- Dark mode toggle
- About screen with developer contact actions
  - Tap email to open email app
  - Tap WhatsApp to open WhatsApp chat link

## Tech Stack

- `Flutter`
- `Dart`
- `flutter_riverpod`
- `isar` + `isar_generator`
- `flutter_local_notifications`
- `timezone`
- `shared_preferences`
- `table_calendar`
- `url_launcher`

## Project Structure

High-level structure inside `lib/`:

- `lib/main.dart`
  - App startup, dependency initialization, provider overrides
- `lib/app.dart`
  - `MaterialApp`, theme, routing entry
- `lib/application/`
  - Controllers, providers, app-level services
- `lib/domain/`
  - Entities, enums, repository interfaces
- `lib/data/`
  - Isar datasource, models, mappers, repository implementation, notifications
- `lib/presentation/`
  - Screens, widgets, router
- `lib/core/`
  - Theme, constants, utilities

## End User Guide (How to Use the App)

### 1. Add a Task

1. Open the app.
2. Tap `Add Task`.
3. Enter a task title (required).
4. Optionally add:
   - Description
   - Category/tag
   - Due time
   - Priority
   - Repeat type

### 2. Set a Reminder (with sound)

1. In the task form, turn on `Set Reminder`.
2. Select reminder date and time.
3. Save the task.

Notes:

- If a task has a `Due Time`, the reminder defaults to that same time.
- Reminder notifications on Android are configured with sound + vibration.
- You must allow notification permission (and on some devices exact alarm permission) for best results.

### 3. Manage Tasks

- `Today` tab:
  - Today tasks + dashboard summary
- `Upcoming` tab:
  - Future tasks
- `Month` tab:
  - Calendar view with task markers by date
- `Completed` tab:
  - Finished tasks

You can:

- Search tasks
- Open filter sheet
- Edit task
- Delete task
- Toggle complete/incomplete

### 4. Settings

In `Settings`, you can:

- Toggle dark mode
- Request notification / reminder permissions (Android)
- Delete all completed tasks
- Open About dialog and contact links

## Android Reminder Sound Notes

If reminders are not making sound on Android:

1. Open app `Settings` and tap `Notification Permission`
2. Allow notifications
3. Allow exact alarms if Android requests it
4. Check Android system settings:
   - App notifications are enabled
   - `Task Reminders` notification channel is not muted
   - Sound and vibration are enabled for the channel

Device-specific battery savers may delay reminders. If reminders arrive late, disable battery optimization for the app (varies by phone brand).

## APK Build and Share

### Build APK

Run from project root:

```powershell
flutter build apk --release
```

Generated file:

`build/app/outputs/flutter-apk/app-release.apk`

### Share APK with Friends

You can share the APK via:

- WhatsApp
- Telegram
- Google Drive
- Email
- USB

How your friend installs it (Android only):

1. Open the APK file on the phone
2. Allow `Install unknown apps` if asked
3. Tap `Install`

Important:

- APK works on Android phones only (not iPhone)
- Current release build is configured for testing and may use debug signing unless you set up your own release keystore

## Developer Setup

### Requirements

- Flutter SDK (stable)
- Android Studio / Android SDK (for Android builds)
- Windows desktop toolchain (for Windows builds)
- JDK 17 or JDK 21 recommended for Android/Gradle compatibility

### Clone and Run

```powershell
git clone https://github.com/Rashidzada/task-manager-app.git
cd task-manager-app
flutter pub get
```

Run on Android:

```powershell
flutter run -d android
```

Run on Windows:

```powershell
flutter run -d windows
```

## Code Generation (Isar)

This project uses generated Isar model code (`task_entity.g.dart`).

If you change Isar models (for example `lib/data/models/task_entity.dart`), regenerate code:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

## Build Notes / Compatibility Notes

This project includes compatibility updates for newer Android Gradle Plugin versions, but some environments may still need adjustments.

### Java / Gradle

If Android build fails due to Java version parsing or Gradle plugin issues:

- Use JDK 17 or JDK 21
- Update `android/gradle.properties` `org.gradle.java.home` to your local JDK path (if needed)

### Legacy `isar_flutter_libs` Android plugin

In some environments, `isar_flutter_libs` (older version) may fail due to:

- Missing Android `namespace`
- Old `compileSdkVersion`

If that happens, either:

- Upgrade the dependency/tooling combination, or
- Patch the local pub cache copy of `isar_flutter_libs` Android `build.gradle`

## Troubleshooting

### "Save failed: PlatformException(... Missing type parameter ...)"

Cause:

- Old cached scheduled notifications from a previous plugin version on Android

Status:

- This app now includes automatic recovery that clears legacy notification cache and retries scheduling

If you still see it on an older install:

1. Install the latest APK
2. If issue persists, uninstall the app and reinstall

### Reminder does not fire at task time

Check:

- Reminder toggle is enabled for that task
- Reminder date/time is not in the past
- Notification permission is granted
- Android alarm permission is granted (if requested)
- Battery saver is not blocking background alarms

### No sound when reminder appears

Check Android notification channel settings for this app:

- Channel: `Task Reminders`
- Sound: enabled
- Vibration: enabled

If channel settings were changed manually on device, Android may keep those settings. Reinstalling the app can reset them.

## Developer / Contact

About screen contact details configured in app:

- `Rashid Zada`
- `Software Eng`
- Email: `rashidzada6@gmail.com`
- WhatsApp: `03470983567`

## Repository Tips

Useful commands:

```powershell
git status
git add .
git commit -m "Your message"
git push
```

## License

No license file is currently included in this repository.
Add a `LICENSE` file if you want others to reuse or modify the project under specific terms.
