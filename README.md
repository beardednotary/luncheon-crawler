# Luncheon Crawler

**No dragons. Just middle management.**

A Flutter narrative comedy RPG about surviving your first year at Synergent
Solutions. This build plays Monday to Wednesday: create an employee, meet
Marlene, Gary and Judy, get your badge, computer and supplies, spend Tuesday
working out what “the Henderson thing” is, then survive Wednesday's Mandatory
Voluntary Luncheon with Priya from Strategy and, at last, a glimpse of Keith.
Each day ends with a performance report based on what actually happened, and
an invitation to tomorrow's trouble.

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

## Play online

**https://luncheon-crawler.sendoff-web.workers.dev** — the web build, served as a
static Cloudflare Worker ([wrangler.jsonc](wrangler.jsonc)). Anyone with the
link can play; saves stay in each player's browser.

Every push to `main` that passes CI deploys automatically (the last step of
[flutter.yml](.github/workflows/flutter.yml)). It needs two repository secrets:
`CLOUDFLARE_ACCOUNT_ID` and `CLOUDFLARE_API_TOKEN` (a Cloudflare API token made
from the **Edit Cloudflare Workers** template). Until the token exists, CI skips
the deploy step. To deploy by hand: `flutter build web --release`, then
`npx wrangler deploy`. On Windows, build from a `C:\` path, not `c:\`; see the
note below.

## Play

Enter a name and distribute four points among Wits, Charm, Composure and Grit.
Choose your way through the three encounters. After each outcome, Continue
advances to the next scene. Open **Personnel file** to review the consequences;
the **Employee menu** contains the handbook and a confirmed restart action.

Progress saves locally after creation and each action, including the exact dice
result before Continue. Reopening resumes that outcome. There is no account,
backend, timer, energy purchase, or payment integration. Browser saves belong to
the current browser and origin; a different port/profile has a separate save.

Each day ends with a personalized report; starting the next day restores Energy
and keeps everything else. Thursday, Friday and the full-year campaign are
future content, not hidden behind a working paywall. Saves from the Monday-only
build are migrated, and earlier saves pick up Wednesday where they left off.

## Windows build note

Building from a working directory whose drive letter is lowercase (`c:\...`,
which some shells report) can leave `build/web/assets` empty, though the build
reports success. Run `flutter clean`, then build from `C:\...`.

## Validate

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```

The tests cover the narrative engine; every route through all three days for
the 19 valid starting builds, with every authored outcome reached; save
migration, locked choices, persistence and error recovery; and the main
phone/desktop UI flow. GitHub Actions runs formatting, analysis, tests and the
web build. Native platform builds and device storage still need device testing.

In debug builds, **Employee menu → Developer inspector** shows flags and roll
calculations and lets you force the next D20 or change energy/reputation. Release
builds exclude these controls.

## Project notes

- [Product baseline and roadmap](docs/product.md)
- [Architecture, save behavior and story format](docs/architecture.md)
- [Personnel interface visual system](docs/visual-system.md)
- [Humor continuity: voices, running jokes, established facts](docs/humor.md)
- [Authored Monday to Wednesday encounters](assets/story/week_one.json)

Narrative JSON, game rules, storage and UI are separate. Scene/portrait artwork
is code-drawn cut paper with light puppet animation (it stops under reduced
motion); launcher icons are still generated
Flutter placeholders. Local JSON storage uses SharedPreferencesAsync for this
prototype; durable save migration/backup and purchase entitlements are required
before a paid release. The original concept conversation and personal content
are not copied into the repository.
