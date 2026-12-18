# Calloud branding

## Name

**Calloud** = *call* + *aloud*: the app says who is calling. Before choosing it (December 2026), web
searches found no app, dialer or brand called "Calloud" on Google Play or elsewhere. "Fast Call" was
dropped because apps with very close names already exist ("Fast Calls", "FastCaller", "Fast Dialer").

This is not a trademark search. Before a big launch, run a check in the trademark office of each
country where you will sell, for example [IP India](https://ipindiaonline.gov.in/eregister/) or
[WIPO Global Brand Database](https://branddb.wipo.int).

## Logo and app icon

<img src="../assets/branding/calloud_logo.svg" width="96" alt="Calloud logo">

A white phone handset with three voice bars (the name being spoken) on a "Nebula" gradient that runs
from magenta through violet to blue.

**It is original.** It is built only from basic shapes: one quarter-circle arc, five rounded lines and a
three-colour gradient. No icon set, font glyph, stock image, AI image or other artwork went into it. The
earlier logo used Google's Material "call" icon, and has been replaced.

| | |
|---|---|
| Gradient | `#D84DF2` magenta (top left), `#7B4DFF` violet (middle), `#2F6BFF` blue (bottom right) |
| Mark | White; on Android 13+ themed icons, one colour chosen by the phone |
| Grid | Android's 108-unit adaptive-icon grid; the mark is scaled to 0.72 and centred |

**Where the shapes live** (change them together):

- `tool/make_brand_icons.py` writes every Android icon file and the SVGs below. Run
  `python tool/make_brand_icons.py` after changing it.
- `lib/core/widgets/app_logo.dart` (`CalloudLogoPainter`) draws the same shapes inside the app
  (keypad welcome, setup screen, start-up screen, Settings > About, licences page).

| File | Used for |
|---|---|
| `android/app/src/main/res/drawable/ic_launcher_background.xml` | App icon back layer (gradient) |
| `android/app/src/main/res/drawable/ic_launcher_foreground.xml` | App icon front layer (white mark) |
| `android/app/src/main/res/drawable/ic_launcher_monochrome.xml` | Android 13+ themed icon |
| `android/app/src/main/res/drawable/splash_logo.xml` | Splash screen logo |
| `android/app/src/main/res/drawable/ic_stat_call.xml` | Status-bar icon of call notifications |
| `assets/branding/calloud_icon.svg` | Square icon, full bleed |
| `assets/branding/calloud_logo.svg` | Round logo |
| `assets/branding/calloud_play_store_512.png` | Google Play listing icon (512 × 512) |

## Splash screen and start-up

- **Android 12 and newer:** the system splash screen shows the round logo on the page colour
  (`values-v31/styles.xml`, and `values-night-v31` for dark mode).
- **Android 8 to 11:** the same logo and colour come from `drawable-v21/launch_background.xml`.
- **Then, in Flutter:** `lib/app/startup_view.dart` shows the same logo at the same size and place, with
  the name, the tagline "Hear who's calling" and a loader, while the app checks its permissions. It never
  waits on purpose.

Page colours: `#F7F5FC` (light) and `#0A0C18` (dark), the same as the app's backgrounds.

## App colours

- **Light theme:** white cards on `#F7F5FC`, purple `#6A2BD9` accents (unchanged).
- **Dark theme ("Nebula night"):** taken from the logo. Deep navy page `#0A0C18`, navy cards `#151829`,
  bright violet accents `#A08AFF`, and switches in the logo's violet `#7B4DFF`.
- **Always:** green `#1FAF5A` means call, red `#E5484D` means reject or block, in both themes.

All theme colours are in `lib/core/theme/app_palette.dart`; fixed ones are in `app_colors.dart`.

## Font

**Poppins** (Regular, Medium, SemiBold, Bold), © 2020 The Poppins Project Authors, under the
**SIL Open Font License 1.1**. Bundled with the app and free to use in commercial apps. The licence
requires the copyright notice and licence text to ship with the font: they are in `assets/fonts/OFL.txt`
and shown in the app under **Settings > Open-source licenses**.

## Other icons inside the app

Screen icons (dial pad, settings, and so on) come from Flutter's **Material Icons**, licensed under the
Apache License 2.0. Their licence, and those of every Flutter and Dart package in the app, are listed
automatically on the same Open-source licenses page.

## Platforms

Only the Android app is built and shared. The `ios/`, `web/`, `macos/`, `windows/` and `linux/` folders
still hold Flutter's template icons. They are never shipped, because a phone dialer works only on
Android. Replace them before ever building for those platforms.
