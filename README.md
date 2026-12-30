# Block Grid

**Block Grid** is an offline, ad-free 8×8 block puzzle game for Android, written in Flutter. Place three-piece trays on the board, clear full rows and columns, build combos, and chase your best score.

[Download the Android APK](https://github.com/asqwed872-afk/block_grid_app/releases/latest/download/app-release.apk) · [Release notes](https://github.com/asqwed872-afk/block_grid_app/releases/latest) · [Русский](README.ru.md)

## Block Grid 0.2.0

Light mode now uses brighter blocks with contrasting edges. Tap the music note during play to toggle the soundtrack. Points appear near cleared lines and a trophy celebrates a new best. Open **Settings → Data → Statistics** to see your completed games.

<p align="center">
  <a href="docs/screenshots/menu.png"><img src="docs/screenshots/menu.png" width="32%" alt="Main menu with Continue"></a>
  <a href="docs/screenshots/gameplay.png"><img src="docs/screenshots/gameplay.png" width="32%" alt="Board and tray"></a>
  <a href="docs/screenshots/gameover.png"><img src="docs/screenshots/gameover.png" width="32%" alt="Run summary"></a>
</p>

[Dark theme](docs/screenshots/dark.png) · [Statistics](docs/screenshots/stats.png) · [0.2.0 release notes](RELEASE_NOTES_v0.2.0.md)

## Rules

- The board is 8×8 and the tray always holds three pieces.
- Pieces cannot be rotated, reflected, or undone.
- Drag a piece onto empty cells. A placement is valid only when every cell of the piece fits inside the board and does not overlap existing blocks.
- When all three pieces from a tray are placed, a new tray of three is dealt.
- Complete rows and columns clear at the same time. A row and a column count as two lines. Their shared cell clears once.
- A run ends immediately when none of the remaining tray pieces can be placed anywhere on the board. There is no redraw or rescue.

## Fair random

- The deal is board-blind: the generator never inspects the board and never picks a piece to fit or sabotage the current position.
- Base class odds are 50% easy, 35% medium, 15% hard. The first two trays of a run contain no hard pieces.
- Adaptive difficulty can be changed in Settings: **Off** (default) keeps fixed 50/35/15 odds; **Weak**, **Medium**, and **Strong** scale the same bounded correction based on the current run's score, recent clearing form (the last 12 placements), and board occupancy when the window is evaluated, capped at +20/-10 percentage points. The generator itself still never sees the board layout, picks a specific shape, or reacts to your identity, device, time, or history.
- There is no forced loss, timer, energy system, or paid advantage. Game over is strict: if no remaining piece fits, the run ends.

## Privacy and offline play

- No ads, ad SDKs, analytics, Firebase, accounts, servers, leaderboards, or in-app purchases.
- The app does not request the `INTERNET` permission and works fully offline (including airplane mode).
- The best score, unfinished run, statistics and settings stay on the device in `shared_preferences` under `best_score_v1`, `saved_game_v1`, `completed_runs_v1` and `settings_*`. Imported sounds and backgrounds are copied to the private app folder. Finishing a game or starting a new one clears the saved position.
- The optional "Support the author" button opens the Ko-fi page in your phone's external browser. No payment form or payment processing happens inside the app.

## Saving, resuming, and run summary

- The game saves the board, remaining tray, score, combo, hand index, difficulty counters, elapsed time and run statistics after each valid move, on return to the menu and when the app goes into the background. Use **Menu** or Android Back to pause. Time spent in the menu or in the background is excluded.
- If an unfinished run is saved, the main menu offers **Continue** next to **Play**. **Play** starts a fresh run and clears the saved one.
- When no remaining tray piece fits, the run ends and a dark **Run summary** screen shows final score, best score, lines cleared, max combo, run time, and pieces placed, with **Play again** and **Menu** buttons. Finished runs are never auto-resumed.

## Settings

Open **Settings** from the main menu to change:

- **Vibration** — short haptic feedback on placement, line clear, and game over.
- **Animations** — placement pop, clear flash, tray dealing, invalid-return animation, and game-over transitions.
- **Line highlight** — whole-row/column preview during a drag when a line would clear. Piece validity preview still works when off.
- **Sound effects** — on/off and volume (0–100%). Built-in placement, line-clear, combo, game-over, and click sounds are generated locally for the project. Sound effects are on by default.
- **Music** — on/off and volume (0–100%), with a calm built-in looping track. Music is off by default so the first launch stays quiet.
- **Statistics** — games finished since 0.2.0, active time in those games, lines cleared and best combo. Resetting the high score leaves these totals intact.
- **Custom sounds** — choose local MP3, WAV, OGG, or M4A files (up to 5 MB) for placement, line clear, and game over; preview them and reset any action to the standard sound. Files are copied to private app storage; broken files show an error and keep the previous sound.
- **Difficulty** — Off (default, base odds only), Weak, Medium, or Strong adaptive class-probability correction. The selected level is saved locally.
- **Language** — System (follow the phone), Russian, English, Spanish, Portuguese, Brazilian Portuguese, German, or French. Changes apply immediately.
- **Appearance** — Dark (default), Light, or Gradient theme, plus an optional custom background image chosen from JPG, PNG, or WebP (up to 10 MB). The image is resized, copied to private app storage, scaled without distortion with a dark readability overlay, and can be removed to return to the selected built-in theme. Choosing a built-in theme also returns to that theme and removes the custom background.
- **Reset best score** — asks for confirmation and clears only the best score; settings, theme, and custom files are kept.

The About section shows version `0.2.0`. All settings persist locally. Run `python tool/generate_audio.py` to recreate the built-in audio files in `assets/audio/`.

## Languages

By default the interface follows the phone's system language; you can override it in Settings:

- English (default and fallback)
- Russian
- Spanish
- Portuguese (Brazil and generic `pt`)
- German
- French

If the system language is not supported, the app uses English. Scores and best scores are shown as plain integers.

## Support the author

Support is completely optional: [ko-fi.com/asqwed872_afk](https://ko-fi.com/asqwed872_afk)

## Run and build

Requirements: Flutter 3.47+ (Dart 3.13+), Android SDK, and Android 7.0+ (API 24). The release APK includes `arm64-v8a`, `armeabi-v7a`, and `x86_64` native code.

From the project root:

```bash
flutter pub get
flutter test
flutter analyze
flutter build apk --release
```

If Flutter is not on your `PATH` on Windows, use `C:\flutter\bin\flutter.bat` or the full path to your Flutter installation.

The release APK is written to:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Requires an installed Android SDK and a configured `android/local.properties` for your machine (not committed to git).

## Release signing

Release builds read signing data from `key.properties` (checked in the project root first, then in `android/`). Real keystores and passwords are local secrets and are excluded by `.gitignore`.

Use the existing signing key for updates. If the keystore and `key.properties` are already configured, skip to step 3. Build `0.2.0+5` keeps the package ID `com.asqwed872.blockgrid`.

1. Only for a first independent build without an existing key, create the `android/app/keystore` directory and run the following command from the project root.

   ```powershell
   keytool -genkeypair -v -storetype JKS -keystore android/app/keystore/block_grid_upload.keystore -alias block_grid_key -keyalg RSA -keysize 2048 -validity 10000
   ```

2. Copy `android/key.properties.template` to `key.properties` in the project root. Fill in `storePassword` and `keyPassword`. For the key in step 1, keep `keyAlias=block_grid_key` and `storeFile=keystore/block_grid_upload.keystore`. The old path `../keystore/block_grid_upload.keystore` also works.
3. Run `flutter build apk --release` from the project root. The APK is signed with the configured release key. See [SIGNING_INSTRUCTIONS.md](SIGNING_INSTRUCTIONS.md) for a short checklist.
4. Back up the keystore and `key.properties`; never commit them or send them in chat. If they are lost, updates under the same application ID become impossible and the app must be reinstalled with data loss.

## Installing the APK

Install 0.2.0 directly over 0.1.1, 0.1.2 or the 0.1.3 test build. Version 0.1.0 remains a separate app. Uninstalling the game removes local progress. Android automatic backup is disabled.

1. Copy `app-release.apk` to your Android phone.
2. Allow installation from unknown sources for the file manager or browser you use.
3. Open the APK and install it.

### Play Protect warning

Because Early Access APKs are distributed directly and are not published on Google Play, Android Play Protect may still show a warning about an unknown or unverified app even when the APK is signed with your local release key. Only install APKs from a trusted source or a build you made yourself, and verify the source before bypassing the warning.

## Known limitations (Early Access)

- Android only, portrait orientation.
- Pieces cannot be rotated, reflected, or undone.
- Custom backgrounds and sounds are local-only imports with size limits (10 MB images, 5 MB audio); animated GIF backgrounds are not supported.
- Direct APK builds are not published on Google Play; Play Protect may show a sideloading warning.
- Unfinished runs are saved locally, but a finished run's summary is not reopened after the app is closed.

## Reporting bugs

Please report bugs and suggest improvements through [GitHub Issues](https://github.com/asqwed872-afk/block_grid_app/issues). Include your phone model, Android version, app version from Settings, system language, and steps to reproduce the issue.

## Future vision

These are possible directions, not promises and not tied to any dates:

- Polish based on GitHub feedback.
- More built-in themes and additional sound packs.
- Possible release on Google Play after separate signing setup and a privacy policy.

The GitHub version currently has no built-in ads, subscriptions, or paid gameplay advantages.

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE). The license was chosen for this Early Access preparation and can still be changed by the project owner before publishing.
