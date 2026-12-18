# Calloud

<img src="assets/branding/calloud_logo.svg" width="72" alt="Calloud logo" align="right">

**Calloud** (call + aloud) is a phone dialer for Android that says who is calling.
When a call comes in, it announces the caller's name out loud, for phone calls
and WhatsApp calls alike. You know who is calling without looking at the screen.

| Start-up | Recents (light) | Recents (dark) | Keypad | Incoming call | Contacts (dark) | Settings (dark) |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/light_startup.png" width="120" alt="Start-up screen with the Calloud logo"> | <img src="docs/screenshots/light_recents.png" width="120" alt="Recents in the light theme"> | <img src="docs/screenshots/dark_recents.png" width="120" alt="Recents in the dark theme"> | <img src="docs/screenshots/light_keypad.png" width="120" alt="Keypad with contact suggestions"> | <img src="docs/screenshots/incoming_call.png" width="120" alt="Incoming call screen"> | <img src="docs/screenshots/dark_contacts.png" width="120" alt="Contacts in the dark theme"> | <img src="docs/screenshots/dark_settings.png" width="120" alt="Settings with the dark theme switch"> |

## Download and install the APK

Calloud is not on the Play Store yet, so you install it from an APK file.

**Download:** [Calloud-v1.2.0.apk](https://github.com/flameXpriyanshu/calloud/releases/latest)
from the **Releases** page (on the right side of this repository page). It needs
Android 8.0 or newer.

### How to open (install) the APK on your phone

1. Open the Releases link above **on your Android phone** and tap
   `Calloud-v1.2.0.apk` to download it.
   (Downloaded it on a computer? Copy it to the phone by USB cable, Google
   Drive, or WhatsApp "Message yourself" with *Document*.)
2. Open the downloaded file: pull down the notification bar and tap the
   finished download, or open the **Files** / **My Files** app > **Downloads** >
   `Calloud-v1.2.0.apk`.
3. Android asks to allow apps from this source. Tap **Settings**, turn on
   **Allow from this source** (or **Install unknown apps**) for your browser or
   Files app, then press back.
4. Tap **Install**, then **Open**.
5. If **Google Play Protect** shows "App not scanned" or "Unsafe app blocked",
   tap **More details** > **Install anyway**. This appears for apps that are
   not on the Play Store.

Is the install blocked with "App not installed"? See [Troubleshooting](#troubleshooting).

### First start: set it up (about one minute)

The app shows a setup screen. Tap **Allow** on each step:

| Step | Needed? | Why |
|---|---|---|
| Phone, contacts, call history & notifications | Required | Make calls, show names, list your call history |
| Default Phone app | Required | Lets Calloud show and control calls; pick **Calloud** when Android asks |
| Show call screens over other apps | Recommended | WhatsApp calls and the missed-call summary open full screen |
| Full-screen call alerts | Recommended | The call screen appears on the lock screen |
| WhatsApp call detection (Notification access) | Recommended | WhatsApp calls are announced and can be answered here |

**Android 13 and newer:** for an app installed from an APK, Android may say
Notification access is a *restricted setting*. Open **Settings > Apps >
Calloud**, tap **⋮** (top right) > **Allow restricted settings**, then go back
to Calloud and tap **Allow** again.

To go back to your old dialer later: **Settings > Apps > Default apps > Phone
app**.

## Features

- **Caller announcement:** "Phone call from Rahul Sharma." or "WhatsApp call
  from Asha.", spoken twice, loud and clear. You can choose whether it also
  speaks in silent or vibrate mode, and play a test announcement.
- **Full call screen:** swipe or press Volume Up to answer; reject; reply with
  a quick message; mute, speaker, keypad, hold, add call, merge and swap; SIM
  choice on dual-SIM phones; screen turns off at your ear.
- **WhatsApp calls:** WhatsApp calls ring on the same screen, are announced,
  and can be answered or declined from Calloud.
- **Recents:** phone and WhatsApp call history with the same filters (All,
  Missed, Incoming, Outgoing), Call Back, Block and call details.
- **Missed-call summary:** missed calls are grouped per person, with a count
  and the times of each call.
- **Contacts:** favourites, A-Z list and search; the keypad suggests contacts
  as you type.
- **Blocking:** block or unblock numbers from Recents, call details or
  Settings (it uses Android's own block list).
- **Light and dark themes:** a **Dark theme** switch in Settings. Until you
  use it, the app follows your phone's dark mode. The dark theme takes its
  deep navy and bright violet from the app icon.
- **Live updates:** lists change the moment the call history, contacts or block
  list change. No pull-to-refresh needed.
- **Splash screen and start-up loader:** the Calloud logo on the page colour
  (light or dark), then the name and a small loader while the app checks its
  permissions.
- **Privacy and licences:** Settings > About shows a short privacy summary and
  the open-source licences (Poppins font, Flutter and its packages).

## Branding and licences

- **Logo and icon:** original, drawn only from basic shapes (an arc, rounded
  lines and a gradient) in `tool/make_brand_icons.py` and
  `lib/core/widgets/app_logo.dart`. No icon set or other artwork is used.
- **Font:** Poppins, SIL Open Font License 1.1. Its licence ships in
  `assets/fonts/OFL.txt` and appears in the app's Open-source licenses page.
- **In-app icons:** Flutter's Material Icons (Apache 2.0).

Details, colours and file list: [docs/BRANDING.md](docs/BRANDING.md).

## Tech stack and versions

**Tools**

| Tool | Version |
|---|---|
| Flutter | 3.38.7 (stable) |
| Dart | 3.10.7 |
| Kotlin (Android code) | 2.2.20 |
| Android Gradle Plugin | 8.11.1 |
| Gradle | 8.14 |
| Java (for Gradle) | JDK 17 |
| Android | minSdk 26 (Android 8.0), compile and target SDK 36 |
| CI | GitHub Actions |

**Flutter packages (plugins)**

| Package | Version | Used for |
|---|---|---|
| [flutter_bloc](https://pub.dev/packages/flutter_bloc) | 9.1.2 | State management (Cubits) |
| [equatable](https://pub.dev/packages/equatable) | 3.0.0 | Value equality for states and models |
| [flutter_tts](https://pub.dev/packages/flutter_tts) | 4.2.5 | Speaking the caller's name (the phone's text-to-speech) |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | 2.5.5 | Saving settings (announcement options, theme) |
| [intl](https://pub.dev/packages/intl) | 0.20.3 | Dates and times in call history |
| [flutter_lints](https://pub.dev/packages/flutter_lints) | 6.0.0 | Lint rules (dev) |
| [bloc_test](https://pub.dev/packages/bloc_test) | 10.0.1 | Cubit tests (dev) |
| [mocktail](https://pub.dev/packages/mocktail) | 1.0.5 | Mocks in tests (dev) |

**Android libraries:** `androidx.core:core-ktx` 1.13.1. Everything telephony
related (calls, call log, contacts, blocking, WhatsApp detection) uses
Android's own APIs in Kotlin, with no third-party plugin.

**Font:** Poppins, bundled in `assets/fonts` so it works offline.

## Run the project on your computer

### What you need

- **Flutter 3.38 or newer** ([install guide](https://docs.flutter.dev/get-started/install)).
  Run `flutter doctor` and fix anything it marks for Android.
- **Android Studio** or the Android SDK command-line tools, with **JDK 17**.
- A **real Android phone** (8.0 or newer) with **USB debugging** on:
  Settings > About phone > tap *Build number* 7 times, then Settings >
  Developer options > **USB debugging**. An emulator can open the app, but it
  cannot make or receive real calls.

No API keys or accounts are needed.

### Steps

```bash
git clone https://github.com/flameXpriyanshu/calloud.git
cd calloud
flutter pub get
flutter devices          # your phone should be listed
flutter run              # builds, installs and opens the app on the phone
```

On the phone, finish the setup screen (see [First start](#first-start-set-it-up-about-one-minute)).
Calloud handles calls only while it is the **default Phone app**.

### Build your own APK

```bash
flutter build apk --release --split-debug-info=build/symbols -P compressNativeLibs=true
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.
`compressNativeLibs=true` makes the file about half the size, which helps when
sharing it directly. The release build is signed with the debug key so it
installs directly. Use your own upload key before publishing to Google Play.

## Tests

```bash
flutter analyze
flutter test
```

About 160 tests cover the Cubits, helpers and screens (call screen buttons,
Recents filters, blocking, missed calls, contacts, theme, start-up screen). GitHub Actions runs
the format check, `flutter analyze` and `flutter test` on every push
(`.github/workflows/ci.yml`).

## How it works

```
Flutter (Dart)                                        Android (Kotlin)
┌─────────────────────────────────┐                   ┌───────────────────────────────────┐
│ Screens + Cubits (flutter_bloc) │   MethodChannel   │ PhoneInCallService (Telecom)      │
│ Repositories                    │ ───── actions ──▶ │ CallLog, Contacts, BlockedNumbers │
│ flutter_tts (announcement)      │ ◀──── events ──── │ WhatsAppListenerService           │
└─────────────────────────────────┘   + EventChannel  └───────────────────────────────────┘
```

- Android hands every call to `PhoneInCallService` once Calloud is the default
  Phone app. The Kotlin side sends call updates to Flutter over an
  EventChannel, and Flutter sends actions (answer, hold, mute…) back over a
  MethodChannel.
- WhatsApp calls are detected from WhatsApp's call notification, using
  Notification access rather than accessibility. Their Answer and Decline
  buttons are pressed for you.
- Every colour that changes between light and dark lives in `AppPalette`
  (`lib/core/theme/app_palette.dart`). Widgets read it with `context.palette`
  and text styles with `context.text`, so switching the theme repaints every
  screen at once without closing any of them, even during a call.

## Project structure

```
lib/
  app/            App start, dependency setup, root gate, app shell
  core/           Theme (colours, palette, fonts, text styles), strings,
                  responsive sizing, shared widgets, utilities
  data/           Models, platform channels, repositories
  features/       One folder per feature: dialer, call, incoming_call,
                  call_logs, call_details, contacts, missed_calls,
                  blocking, settings, setup, home
android/app/src/main/kotlin/com/visioapps/calloud/
  telecom/        InCallService, call manager, call actions, proximity
  whatsapp/       WhatsApp call detection and call log
  bridge/         Method / event channel handlers
  data/ missed/ util/
test/             unit/, bloc/ and widget/ tests
tool/             make_brand_icons.py: writes the app icon, splash and notification icons
assets/           fonts/ (Poppins + licence), branding/ (logo SVGs, Play Store icon)
docs/             Privacy policy, BRANDING.md and screenshots
```

## Troubleshooting

| Problem | Fix |
|---|---|
| "App not installed" | An older build signed with a different key is on the phone. Uninstall it, then install again. |
| Play Protect blocks the install | Tap **More details > Install anyway**. It appears because the app is not on the Play Store. |
| Notification access cannot be turned on | Android 13+: Settings > Apps > Calloud > **⋮ > Allow restricted settings**. |
| Calls still open in the old dialer | Make Calloud the default: Settings > Apps > Default apps > **Phone app**. |
| No announcement is heard | Settings > **Test announcement**. If it says there is no speech engine, install *Speech Services by Google* from the Play Store. |
| Call screen does not appear (vivo, iQOO, Xiaomi, Oppo) | Settings > Apps > Calloud: allow **Display pop-up windows** and **Show on lock screen**. |
| `flutter test` fails with `Error: Expected ',' before this.` | The project path contains an apostrophe (for example `Priyanshu's Data`), which breaks Flutter's test runner. Clone into a folder without one. |

## Privacy

Calloud has no server and no tracking. Call history, contacts and settings stay
on the phone. See [docs/privacy_policy.html](docs/privacy_policy.html).

---

Made by Visio Apps.
