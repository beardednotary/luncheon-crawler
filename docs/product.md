# Luncheon Crawler — product baseline

A narrative comedy RPG in which the dungeon is your first year at a new job.
The player joins Synergent Solutions, an efficiency consultancy that requires
three approvals to replace a stapler. Its flagship product, ALIGN360, may be a
spreadsheet. Nobody agrees on what the company actually sells.

This is a working summary of decisions in the supplied concept conversation,
not a copy of the conversation or its historical instructions. Linked sandbox
ZIPs were not attached; the story assets here were authored from the encounter
map in the provided Markdown. Success/failure copy fills gaps in that map.

## Creative rules

- Treat mundane workplace obstacles as epic quests.
- Put humor in decisions and consequences, including failure.
- Everyone is ridiculous; nobody exists only to be ridiculed. Judy understands
  a broken system and often protects people from it.
- Petty victories count. Losing reputation to protect energy can be sensible.
- Short sessions, no grind, no real-time pressure, no obligation to return daily.
- Never turn dialogue into a self-help lecture.
- Prose carries the story. Reusable waist-up portraits deliver the reactions.

## Agreed mechanics

| System | Rule |
| --- | --- |
| Attributes | Wits, Charm, Composure, Grit; long-term range 1–10 |
| Creation | Start at 2 each; distribute 4 points; maximum 4 at creation |
| Progression | Milestone points, never XP farming; not awarded in Monday |
| Energy | 0–10, starts at 10; restores at the next story day |
| Zero Energy | Professionally Depleted, −2 on checks. A few choices need a minimum of Energy, and say so |
| Reputation | 0–100, starts at 50; organizational standing, not morality |
| Trust | −5 to +5 per coworker, starts neutral |
| Resolution | Automatic, deterministic stat gate, or D20 + attribute + modifiers |
| Difficulty | Routine 8, Awkward 12, Difficult 16, Corporate nightmare 20 |
| Critical rolls | No automatic success on 20 or failure on 1 |
| Consequences | Resources, trust, persistent flags, future dialogue/check modifiers |
| Saving | After creation, choice resolution and Continue; keep resolved rolls |
| Failure | Complications and alternate paths; no dead ends from bad rolls |

Monday uses the specific encounter map's mix of two stat gates, one automatic
choice, and six dice checks. Roll calculations stay in the developer inspector;
the player sees outcomes, resource changes and choice difficulty. Later content
should favor deterministic checks overall, with visible dice reserved for bosses.
Energy penalties and conditional modifiers apply to stat gates as well as dice.
Automatic choices remain automatic. Effects apply after the check.

## Implemented milestone: Monday

1. Create and name an employee.
2. **The Keeper of Credentials** — obtain a badge from Marlene.
3. **The Ticketmaster** — resolve Gary's computer/account dependency.
4. **The Keeper of Institutional Knowledge** — obtain Judy's supply authorization.
5. Read a report derived from actual choices and revisit the personnel file.

All branches converge. A consultant badge grants +2 to Gary's Wits check;
Marlene's favor grants +1 to his Charm check; a working computer grants +1 to
finding Judy's form; surviving the paper route grants +1 to asking Judy for help.
These links make choices consequential inside the first playable slice.
Judy's ally/respect flags and Gary's favor are also retained for future days.

Scene art is code-drawn cut paper in the PonyUp style, with restrained,
event-driven puppet animation (see the visual system). Room, puppet and desk
layers remain separate replacement points for commissioned art. There is no
Rive dependency or final art claim.
Launcher icons remain Flutter's generated placeholders until branding is finalized.

## Implemented milestone: Tuesday, “Other Duties as Assigned”

Keith in Strategy, your manager, who is always at an offsite, leaves a sticky
note: “Can you take care of the Henderson thing? Thx.” Nobody knows what it is.

1. **The Sticky Note of Destiny** — Marlene, 8:56 AM.
2. **The Server Nobody Turns Off** — Gary, 10:22 AM.
3. **The Henderson File** — Judy, 1:34 PM.
4. **The Henderson Thing** — Marlene, 4:47 PM: it is the lobby fern Martin
   Henderson left when he retired in 2016, and Marlene has quietly watered it
   for five years.

Energy restores at the start of Tuesday. Checks favor deterministic stat
gates (threshold 4 is a specialist's; Monday choices add +1s); only the final
encounter rolls. Monday carries through: Gary's owed favor unlocks settling
it (and learning Martin's name); Judy's trust of 2 (her Monday ally path)
unlocks the whole story; Monday's supply-form and archive paths, Marlene's
favor and Judy's respect each add modifiers; ten Monday flags change
passages. Tuesday's report records how the Henderson thing was handled.
Each report ends with a calendar invitation for the next day, so the player
leaves knowing what's coming: Keith's quick sync that becomes Tuesday's sticky
note, then Wednesday's Mandatory Voluntary Luncheon.

## Implemented milestone: Wednesday, “The Mandatory Voluntary Luncheon”

The first group day. Keith's invitation says attendance is optional, and
recorded. Priya from Strategy, his acting chief of staff, runs it.

1. **Something Interesting About Yourself** — Priya, 9:12 AM: prepare an
   icebreaker. The truth, a lie (a marathon, which becomes a 5K), the fern
   story (if you learned it Tuesday), or ask Priya hers, and learn she has
   wanted to lead something for three years.
2. **Luncheon Status: Red** — a close-up of Priya's whiteboard: no food, no
   working call with Keith, no RSVPs. Choose which to fix. No check: just a
   decision about whom to help first.
3. One errand, by that choice: **Have You Tried Turning It Off** (Gary, who has
   never once restarted anything), **Form 41-C** (Judy, and the purpose of
   Box 7), or **All Call** (Marlene and the paging system, last used in 2011,
   and her twenty-fifth work anniversary, which nobody knows about). Each
   errand can also be done along with the other two, for 5 Energy. Nothing
   is done properly (the projector is patchy), and the player is −1 on the
   afternoon's social checks.
4. **Something Interesting About Everyone** — the whole cast at the table,
   Keith a K on the projector. Share your card, give your turn to Marlene or
   Priya, or pass to save Energy.
5. **You're on Mute** — Keith's camera comes on, frozen, and he needs a
   volunteer for the Synergy Initiative. Volunteer (needs 4 Energy), nominate
   Priya, hold still, or notice that his offsite background is the lobby
   downstairs.

Energy now matters within the day: doing every errand leaves too little to
volunteer, unless the player passes at the icebreaker to eat. Overextending
is flagged (`overextended`) so Thursday can collect on it: management has
noted that the player is available for this sort of thing.

Tuesday carries through (the fern, the reindeer, the credit you gave
Marlene, Gary's box), and Wednesday's report sets up Thursday: who leads
the Synergy Initiative, and where Keith actually is. The art delivers some of
the jokes: Keith's shut door, the whiteboard, the napkin tower, the lobby sign
behind Keith.

## Next milestones

1. Playtest Monday's jokes, pacing and difficulty; adjust content before adding systems.
2. Playtest Tuesday; check that threshold-4 gates feel fair for balanced builds.
3. Playtest Wednesday's projector and guest-list routes (the first external
   playtest only took catering); then Thursday's Reply All catastrophe, built
   on whoever ended up leading the Synergy Initiative (`synergy_lead`,
   `synergy_colead`, `priya_lead`, `gary_lead`, or nobody after
   `keith_in_building`) and on `overextended`.
4. An editorial pass before release, against `docs/humor.md`.
5. Friday's performance-review boss and a Week One report with milestone allocation.
6. Cut-paper scenes and puppet animation are in place; commission final
   pieces in the same style, and evaluate Rive only if puppets outgrow code.
7. Device testing, accessible text/VoiceOver review, release icons, signing and
   durable save migration/export before an external beta.

## Full-game direction, not implemented

Four quarterly chapters span the first year, with a target total playtime of
6–10 hours. Week One is free and replayable. A single non-consumable purchase
unlocks the finished full game; $4.99 is the initial pricing hypothesis. No ads,
subscription, purchasable energy, or gameplay advantages. Restore purchases and
entitlement validation must ship with the paid content. No purchase UI is exposed
in Monday, and unfinished story content cannot be purchased.

Optional retention should celebrate nonconsecutive days played, never reset a
streak or gate progress. Personnel-file collectibles and authored NPC gossip
should support replayability. Cosmetic friend cameos, daily memos and New Game+
are deferred. A rating prompt's final timing is still a product decision: the
conversation discussed after purchase versus after the first paid milestone.

Firing is a rare authored outcome for sustained deliberate misconduct, never a
single unlucky roll. Monday cannot fire the player. “Promoted to Customer” and
the proposed approximately 1% frequency are future campaign goals, not mechanics
implemented or measurable in this build.
