# Architecture and story authoring

The dependency direction is UI → controller → engine/state/story. The engine and
models use Dart only; Flutter is confined to presentation, application loading,
the ChangeNotifier controller and the storage adapter.

| Location | Responsibility |
| --- | --- |
| `assets/story/monday.json` | Authored scenes, choices, conditions and outcomes |
| `lib/game/story.dart` | Typed story parsing and graph validation |
| `lib/game/state.dart` | Immutable state snapshots, decision events and versioned save parsing |
| `lib/game/engine.dart` | Checks, modifiers, resource bounds and day transitions |
| `lib/game/save_store.dart` | Storage interface and SharedPreferencesAsync JSON adapter |
| `lib/game/controller.dart` | Serialized actions, loading, saving and retry behavior |
| `lib/ui/` | Creation, play, personnel file, reports, styling and placeholder art |
| `lib/app.dart` | Responsive shell, handbook, restart confirmation and debug inspector |

## State transition

`unstarted → encounter → resolved outcome → next encounter → report`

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

Storage key: `luncheon_crawler.save.v1`. The JSON contains `version`, `story`,
employee identity and attributes, resources, trust, flags, history, cursor and
`awaiting_continue`. It is device-local (browser-origin-local for web previews).
This prototype uses [SharedPreferencesAsync](https://pub.dev/packages/shared_preferences)
for a small JSON save. The package does not guarantee disk durability after its
write future returns; it is not cloud sync, a transactional save database, or
purchase-entitlement storage. Replace the adapter with a durable native store
and migration/backup strategy before a paid release.

## Story contract

Root: `version: 1`, a content `id`, `start`, and `encounters`. Each encounter has
an ID, day, time, title, NPC, role, scene, quest, wall sign, prose paragraphs,
dialogue, closing line, optional conditional passages, and choices.

Each choice contains:

- `id`, `text`, `hint`, and an `attribute` enum name.
- `resolution`: `automatic`, `stat_gate`, or `dice`.
- A positive `threshold` and a `failure` outcome for nonautomatic checks.
- `success` (and optionally `failure`) with `title`, `text`, `next`, `effects`,
  `record`, and `note`. `next: report` ends the current slice.
- Optional `modifiers` with `when`, integer `amount`, and human-readable `reason`.

Effects accept `energy`, `reputation`, `trust` (NPC → delta), and a `flags` list.
Energy clamps to 0–10, reputation to 0–100, trust to −5…+5. History records
actual deltas after clamping. Conditions accept `flag`, or `npc` together with
`trust_at_least`; when combined, all requirements must match. Conditional
passages use the same `when` object and a `text` string.

The parser rejects missing destinations, cycles, duplicate IDs, unreachable
scenes, unknown NPCs, and checks without failure outcomes. All authored paths
must terminate at `report`. New story versions require an explicit save
migration if existing IDs or outcomes change incompatibly. Adding later days
requires a deliberate revision of the end-of-Monday report flow and its UI;
daily reports, milestone allocation and cross-day routing are not fully built.

## Debugging and validation

Debug builds expose **Employee menu → Developer inspector**: inspect stats,
trust, flags and check calculations; edit energy/reputation; force the next D20.
Forced rolls are consumed only by a dice choice. Developer controls are excluded
from release builds. Debug resource edits persist and can affect a playthrough.

`flutter test` covers all 19 starting distributions and 2,052 complete branch /
extreme-roll combinations, exact save round trips, natural 1/20 rules, zero-energy
play, resource bounds, earlier-choice modifiers, concurrent taps, storage errors,
reloads before Continue, report completion, restart cancellation, phone/desktop
layouts, and large-text overflow. Native persistence and iOS accessibility still
need real-device validation; widget tests use an injected memory store.
