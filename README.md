# Luncheon Crawler

**No dragons. Just middle management.**

A Flutter narrative comedy RPG about surviving your first year at Synergent
Solutions. This initial build is a complete, replayable Monday: create an
employee, meet Marlene, Gary and Judy, navigate nine possible choices, and receive
a performance report based on what actually happened.

## Run

Developed with Flutter **3.47.5 stable** / Dart **3.13.4**. Install Flutter, then:

```sh
flutter pub get
flutter run -d chrome
```

The browser target is a convenient preview of the same Flutter app. For a local
server without launching a browser:

```sh
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357
```

For an Android device/emulator, use `flutter devices`, then `flutter run -d <id>`.
For iOS, open this checkout on a Mac with Xcode and run the same commands against
an iOS simulator/device. The generated iOS project is included; signing and
native iOS builds must be configured and verified on macOS. Android is scaffolded
but is not the initial release target.

## Play

Enter a name and distribute four points among Wits, Charm, Composure and Grit.
Choose your way through the three encounters. After each outcome, Continue
advances to the next scene. Open **Personnel file** to review the consequences;
the **Employee menu** contains the handbook and a confirmed restart action.

Progress saves locally after creation and each action, including the exact dice
result before Continue. Reopening resumes that outcome. There is no account,
backend, timer, energy purchase, or payment integration. Browser saves belong to
the current browser and origin; a different port/profile has a separate save.

The Monday prototype ends with a personalized report. Tuesday–Friday and the
full-year campaign are future content, not hidden behind a working paywall.

## Validate

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```

The tests cover the narrative engine, 19 valid starting builds and 2,052 complete
branch/extreme-roll combinations, persistence and error recovery, and the main
phone/desktop UI flow. GitHub Actions runs formatting, analysis, tests and the
web build. Native platform builds and device storage still need device testing.

In debug builds, **Employee menu → Developer inspector** shows flags and roll
calculations and lets you force the next D20 or change energy/reputation. Release
builds exclude these controls.

## Project notes

- [Product baseline and roadmap](docs/product.md)
- [Architecture, save behavior and story format](docs/architecture.md)
- [Personnel interface visual system](docs/visual-system.md)
- [Authored Monday encounters](assets/story/monday.json)

Narrative JSON, game rules, storage and UI are separate. Scene/portrait artwork
is code-drawn cut paper with light puppet animation (it stops under reduced
motion); launcher icons are still generated
Flutter placeholders. Local JSON storage uses SharedPreferencesAsync for this
prototype; durable save migration/backup and purchase entitlements are required
before a paid release. The original concept conversation and personal content
are not copied into the repository.
