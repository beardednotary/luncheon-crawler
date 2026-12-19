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
| `lib/ui/` | Creation, play, personnel file, reports, styling and placeholder art |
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
listed in the story's `replaces`). They load unchanged, except that a finished
Monday (cursor `report`) becomes the Monday report with Tuesday waiting. It is device-local (browser-origin-local for web previews).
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
an ID, day, time, title, NPC, role, scene, quest, wall sign, prose paragraphs,
dialogue, closing line, optional conditional passages, and choices.

Each choice contains:

- `id`, `text`, `hint`, and an `attribute` enum name.
- `resolution`: `automatic`, `stat_gate`, or `dice`.
- A positive `threshold` and a `failure` outcome for nonautomatic checks.
- `success` (and optionally `failure`) with `title`, `text`, `next`, `effects`,
  `record`, and `note`. `next: report` ends the written content.
- Optional `modifiers` with `when`, integer `amount`, and human-readable `reason`.
- Optional `requires` (a condition) with `locked`, the reason shown on the
  disabled card. Locked choices stay visible so players know the path exists;
  they mark something earned (trust, an earlier choice), never Energy.

Effects accept `energy`, `reputation`, `trust` (NPC → delta), and a `flags` list.
Energy clamps to 0–10, reputation to 0–100, trust to −5…+5. History records
actual deltas after clamping. Conditions accept `flag`, or `npc` together with
`trust_at_least`; when combined, all requirements must match. Conditional
passages use the same `when` object and a `text` string.

The parser rejects missing destinations, cycles, duplicate IDs, unreachable
scenes, unknown NPCs, checks without failure outcomes, encounters on a day with
no `days` entry, outcomes that go back to an earlier day, and `requires`
without `locked`. All authored paths
must terminate at `report`. New story versions require an explicit save
migration if existing IDs or outcomes change incompatibly. Adding a day is
content only: a `days` entry, its encounters and its next-day invitation,
then moving the `teaser` line to the new last day. Milestone allocation is not built.

## Debugging and validation

Debug builds expose **Employee menu → Developer inspector**: inspect stats,
trust, flags and check calculations; edit energy/reputation; force the next D20.
Forced rolls are consumed only by a dice choice. Developer controls are excluded
from release builds. Debug resource edits persist and can affect a playthrough.

`flutter test` covers all 19 starting distributions and 2,052 complete Monday
branch / extreme-roll combinations, every distinct Monday ending walked through
all of Tuesday, legacy-save migration, locked choices in play and in saves, exact save round trips, natural 1/20 rules, zero-energy
play, resource bounds, earlier-choice modifiers, concurrent taps, storage errors,
reloads before Continue, report completion, restart cancellation, phone/desktop
layouts, and large-text overflow. Native persistence and iOS accessibility still
need real-device validation; widget tests use an injected memory store.
