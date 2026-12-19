# Architecture and story authoring

The dependency direction is UI → controller → engine/state/story. The engine and
models use Dart only; Flutter is confined to presentation, application loading,
the ChangeNotifier controller and the storage adapter.

| Location | Responsibility |
| --- | --- |
| `assets/story/week_one.json` | Authored scenes, choices, conditions and outcomes |
| `lib/game/story.dart` | Typed story parsing and graph validation |
| `lib/game/state.dart` | Immutable state snapshots, decision events and versioned save parsing |
| `lib/game/engine.dart` | Checks, modifiers, resource bounds and day transitions |
| `lib/game/save_store.dart` | Storage interface and SharedPreferencesAsync JSON adapter |
| `lib/game/controller.dart` | Serialized actions, loading, saving and retry behavior |
| `lib/ui/` | Creation, play, personnel file, reports, styling and scene art |
| `lib/app.dart` | Responsive shell, handbook, restart confirmation and debug inspector |

## State transition

`unstarted → encounter → resolved outcome → next encounter → … → day report
→ (Start next day) → encounter → … → report`

A day ends when an outcome's `next` is an encounter on a later day. The cursor
moves to that encounter with `day_complete` set, and the day's report shows.
Starting the next day clears `day_complete` and restores Energy to 10; trust,
flags and reputation carry over. `next: report` ends the written content.

Resolving records one `Decision` (including the die roll, modifiers, reasons,
actual resource deltas and success) and applies its effects exactly once. That
snapshot is saved **before Continue is enabled**. Continue only advances the
cursor. Reloading a pending outcome displays the same saved result.

Actions are disabled while a write is pending. If writing fails, the resolved
snapshot remains in memory and further actions are blocked. Retry writes that
same snapshot without resolving again. The UI tells the player to keep the app
open. If the process is killed before a failed write can be retried, only the
last successfully persisted snapshot can be recovered.

Malformed, incompatible or unreadable saves display a recovery screen and are
never silently overwritten. Reset requires a separate in-app confirmation.
An unsupported version deliberately fails closed until a migration is authored.

Storage key: `luncheon_crawler.save.v1` (unchanged across save versions). The
JSON contains `version` (2), `story`, employee identity and attributes,
resources, trust, flags, history, cursor, `awaiting_continue` and
`day_complete`. Validation replays history, including the flags and trust each
decision could see, so a save cannot claim a locked choice.

**Migration.** Version 1 saves came from the Monday-only story (`monday_v1`,
listed in the story's `replaces`). A save made when its day was the last one
written has its cursor at `report`. When a later day is added, that day's last
outcome leads somewhere new, so on load the save becomes the finished day's
report with the new day waiting. This applies to every save version: a
Monday-only save opens on Tuesday, and a save that finished Tuesday before
Wednesday existed opens on Wednesday. It is device-local (browser-origin-local for web previews).
This prototype uses [SharedPreferencesAsync](https://pub.dev/packages/shared_preferences)
for a small JSON save. The package does not guarantee disk durability after its
write future returns; it is not cloud sync, a transactional save database, or
purchase-entitlement storage. Replace the adapter with a durable native store
and migration/backup strategy before a paid release.

## Story contract

Root: `version: 1`, a content `id`, optional `replaces` (earlier story IDs whose
saves migrate), `start`, `days`, and `encounters`. Each day has a number, `name`,
`theme`, a `report`, an optional `invitation` and an optional `teaser` (a
line shown when it is the last day written). The invitation previews the next
day as a calendar invite at the end of the report: `label`, `title`,
`weekday`, `time` (a range such as `12:00–1:00 PM`), `location`, `organizer`,
`attendance`, `agenda`, and optional `footnote` and `stamp`. A report has `eyebrow`, `title`, `subtitle`, `facts` (each a `label`,
conditional `cases` and an `otherwise`), supervisor `notes` (first match wins,
else `otherwise_note`) and a `stamp`. Each encounter has
an ID, day, time, title, NPC (the speaker), role, scene, quest, wall sign,
prose paragraphs, dialogue, closing line, optional conditional passages, and
choices. Optional `cast` lists who is in the picture (default: the speaker;
empty for a close-up), and optional `arrival` labels the Continue button that
leads here when "On to <speaker>" won't do. Optional `shot` (`standard` or
`wide`) frames the scene while the player decides; left out, meetings and
the whiteboard are wide and everything else standard. Optional `passing`
(`scene`, one of `vignettes`, and a `caption`) is a picture of something the
player walks past on the way here, shown on the outcome screen before it
when both are on the same day.

Scenes are `reception`, `it`, `accounting`, `strategy`, `whiteboard` (a
close-up), `conference` (Keith's camera off) and `conference_call` (camera
on). `sceneProps` in `story.dart` lists them with the props the camera can
cut to; an unknown scene fails to load.

A day may branch, but every route through it must have the same number of
encounters and start at a single encounter, so the encounter counter means
the same thing on every route. The parser checks both.

Each choice contains:

- `id`, `text`, `hint`, and an `attribute` enum name. An `automatic` choice may
  omit `attribute`: it is a decision with no right answer, shown as
  "No check · Your call".
- `resolution`: `automatic`, `stat_gate`, or `dice`.
- A positive `threshold` and a `failure` outcome for nonautomatic checks.
- `success` (and optionally `failure`) with `title`, `text`, `next`, `effects`,
  `record`, and `note`. `next: report` ends the written content. Optional
  `reactions` maps coworkers in the picture to `neutral`, `amused`,
  `skeptical` or `dismayed`; anyone unlisted looks pleased on a success and
  doubtful on a failure. Group scenes should list everyone. Optional
  `shot` cuts the camera when the outcome appears: `close:<coworker>` for a
  reaction close-up (they must be in the `cast`) or `insert:<prop>` for a
  discovery (a prop of the encounter's scene).
- Optional `modifiers` with `when`, integer `amount`, and human-readable `reason`.
- Optional `requires` (a condition) with `locked`, the reason shown on the
  disabled card. Locked choices stay visible so players know the path exists.
  Most mark something earned (trust, an earlier choice); a few cost more
  Energy than a tired player has left, so Energy spent earlier in the day
  matters later.

Effects accept `energy`, `reputation`, `trust` (NPC → delta), and a `flags` list.
Energy clamps to 0–10, reputation to 0–100, trust to −5…+5. History records
actual deltas after clamping. Conditions accept `flag`, `npc` together with
`trust_at_least`, and `energy_at_least`; when combined, all requirements must
match. Save validation replays flags, trust and energy (restored to 10 at each
new day) from the history, so a save can't claim a choice that was locked.
Flags are rebuilt from the history on load, and coworkers added after a save
was made start at neutral trust. Conditional
passages use the same `when` object and a `text` string.

The parser rejects missing destinations, cycles, duplicate IDs, unreachable
scenes, unknown NPCs, checks without failure outcomes, encounters on a day with
no `days` entry, outcomes that go back to an earlier day, `requires`
without `locked`, unknown rooms and vignettes, and camera cuts to someone or
something not in the picture. All authored paths
must terminate at `report`. New story versions require an explicit save
migration if existing IDs or outcomes change incompatibly. Adding a day is
content only: a `days` entry, its encounters and its next-day invitation,
then moving the `teaser` line to the new last day. Milestone allocation is not built.

## Debugging and validation

Debug builds expose **Employee menu → Developer inspector**: inspect stats,
trust, flags and check calculations; edit energy/reputation; force the next D20.
Forced rolls are consumed only by a dice choice. Developer controls are excluded
from release builds. Debug resource edits persist and can affect a playthrough.

`flutter test` walks every route through every day for all 19 starting
distributions, with natural 1 and 20 on every roll, and checks that every
authored outcome is reached and every distinct ending saves and reloads. To
stay fast it walks equivalent states once: states that agree on the encounter,
skills, energy, trust (capped where no condition can tell the difference) and
the flags a requirement or modifier names. It also covers legacy-save migration, locked choices in play and in saves, exact save round trips, natural 1/20 rules, zero-energy
play, resource bounds, earlier-choice modifiers, concurrent taps, storage errors,
reloads before Continue, report completion, restart cancellation, phone/desktop
layouts, and large-text overflow. Native persistence and iOS accessibility still
need real-device validation; widget tests use an injected memory store.
