# Personnel interface: desk stationery

The interface is the player's desk. Everything on screen is an office supply
cut from the same paper as the scenes: a kraft-card desk, typed memos, ruled
index cards for choices, sticky notes, Dymo label tape, a crooked rubber stamp,
a laminated badge and a manila personnel folder. Game mechanics appear through
employee aptitude, classifications, and the consequences recorded in that file.

Avoid the generic web-app look: no pale tinted panels with small uppercase
labels, no pill chips, no soft blurred shadows, no rounded cards. If a piece
of UI can't be named as a real thing on a desk, rethink it.

## Material and type

- **Colour** (`theme.dart`): kraft desk, paper and cream sheets, manila folders,
  sticky yellow, index-card red and blue rules; forest green for the company
  and primary actions, rust for stamps, labels and requirements, mustard for
  the ruler. `sage` survives only as an alias of manila for older call sites.
- **Shadow**: one hard, unblurred shadow down and to the right (`paperShadow`),
  the same light as the scene art. Paper resting on the desk gets it; text
  never does.
- **Tilt**: pieces sit a fraction of a degree off square (`handTilt`), chosen
  deterministically so a card doesn't twitch between rebuilds. Keep it under
  about 1°: crooked, not seasick. Stamps may go to about 3°.
- **Type**: Young Serif for titles and choices (the display face); Libre
  Baskerville for prose; Courier Prime for anything typed, such as labels,
  memo headers, ledgers and stats. Labels are typed in ordinary case. Only
  Dymo tape and stamps are capitals. Fonts are OFL and bundled under
  `assets/fonts/`, so the web build never falls back to a system face.

## Shared components

| Component | Use |
| --- | --- |
| `DeskSurface` | The kraft desk behind every screen |
| `PaperPanel` | A sheet of paper with the hard shadow and optional tilt |
| `IndexCard` | A ruled card; a choice presses flat into the desk when tapped. Unavailable cards are blank grey stock |
| `StickyNote` | Asides, variant passages, the supervisor's note and the staff notice |
| `MemoHeader` | FROM / TO / RE heading for dialogue |
| `LabelTape` | Encounter counters and section prompts |
| `Tape`, `Taped` | Masking tape holding the scene photo to the desk |
| `PunchCard`, `RulerMeter` | Energy (punched squares) and reputation (a ruler with a pointer) |
| `LeaderRow` | Dot-leader ledger lines for stats and relationships |
| `RubberStamp` | A short document disposition, in a double-rule rectangular frame |
| `BureaucraticStatus` | An icon and written filing status; never color alone |
| `PersonnelRecord` | An index card with reference line, title, optional status and contents |
| `EmployeeBadge` | A laminated ID on a clip: employee number, name, classification and standing |
| `IntakeRouting` | Typed checkboxes for identity, aptitude and clearance, derived from actual form completion |
| `AttributeAllocationRow` | Attribute icon, label, explanation, value and 48-pixel allocation controls |

Use `FilingStatus.pending`, `.ready`, and `.filed` consistently. A completed form
is **ready for filing**; it is not filed until saved. Record entries and employee
badges reuse the same components as onboarding. Avoid XP bars, achievement
confetti, coins, fantasy motifs, gradients, blur or soft shadows.

## Onboarding layout

Below 850 logical pixels wide, present a short introduction with Marlene's
portrait, document routing, and the allocation form. Keep the primary action
in a safe-area footer outside the content scroller. The remaining-point or
missing-name message explains why submission is unavailable. The footer moves
above the keyboard while the form remains scrollable.

Desktop retains the introduction and full office illustration beside the form.
The employee badge previews the name and classification. Layout changes preserve
the draft name and allocated points. The illustration provides atmosphere; it
must not push the mobile form below a long introduction.

Classification reflects the strongest attributes and grants no extra bonuses:
Wits → Process analyst, Charm → Office diplomat, Composure → Crisis liaison,
Grit → Procedural survivor. Equal completed attributes yield Generalist;
multiple leading attributes yield Cross-functional hire. The initial unallocated
form says Pending assessment. These are presentation labels, not new character
classes or save fields.

## Feedback and access

- Update numbers, available points, controls and classification immediately.
- A 120 ms border transition and selection haptic acknowledge a valid adjustment.
  Both honor reduced-motion settings; text stays high contrast throughout.
- Increase/decrease targets stay at least 48 × 48 logical pixels. At narrow
  widths with enlarged text, move the controls beneath the label rather than
  shrinking their touch area or disabling text scaling.
- Keep skill values and remaining allocation available to assistive technology.
  Heading semantics distinguish form sections; decorative icons are excluded.
- Use written status labels beside icons, and keep normal keyboard focus and
  button activation behavior. Name-field borders use the muted text color.
- Text colours on paper, cream, manila, sticky yellow and disabled card stock
  meet 4.5:1 contrast. The tightest pairs are muted on manila (about 4.9:1)
  and muted on disabled stock; do not lighten `muted` or the disabled fill.
- Tilt, tape and shadow are decoration. Semantics, focus order and hit areas
  follow the untilted layout, and the index-card press animation is skipped
  under reduced motion.

## Scene art: cut paper

Office scenes use the cut-paper style from PonyUp's trail scene
(`lib/ui/office_scene.dart`). Every piece is a flat fill with a slightly
hand-cut edge and one hard shadow below and to the right — one light source,
no blur. Card pieces (desks, plates, the cabinet) show a pale corrugated edge
up and to the left. The interface shares this one light: its paper casts the
same hard shadow (`paperShadow`), and nothing anywhere uses a blurred one.

Each scene has three layers, so commissioned art can replace any one: the
room (`_RoomPainter`), the coworker (`_PuppetPainter`), and the desk and props
in front of them (`_DeskPainter`). Coworkers are jointed puppets: torso, head
and two-piece arms held with brass split pins. Shapes are cut once and cached.

### Scenes and blocking

| Scene | Room and props | Who stands where |
| --- | --- | --- |
| `reception` | Marlene's desk, fern, bell, sign-in clipboard | The encounter's coworker, centre |
| `it` | Ticket monitor, sticky notes, server tower | As above |
| `accounting` | Filing cabinet, paperwork towers, the form under the stamp | As above |
| `strategy` | Keith's door (AT OFFSITE), the SYN-ERGY? flip chart, Priya's laminator | As above |
| `whiteboard` | Priya's status board in close-up; a marker keeps circling item 2 | Nobody: the board is the joke |
| `conference` | Projector screen (Keith, camera off), bunting, napkin tower, domed tray, spider phone | Priya stands; everyone else is seated along the table |
| `conference_call` | The same room, with Keith on the screen in front of a reception sign and fern | As above, with Keith inside the projection |

An encounter's `cast` decides who appears. Single-person scenes draw the
first of them in the centre; the conference scenes seat the rest in cast
order (`_blocking`). Keith only ever appears on the projector: his puppet is
clipped to the screen, drawn smaller, and updates at a laggy video frame rate
(about every 1.7 seconds) rather than the usual 12 drawings a second.

A scene's props should deliver a punchline the text sets up, not only set
the location. The joke must still be readable when the scene is small on a
phone, and no animated piece (the marker, Priya's pointing hand) may cover
the words it is pointing at. `describeScene` gives each scene a semantics
label that includes the joke, for screen readers.

Coworkers change clothes every day. `outfit(npc, day)` picks a shirt from a
five-colour working week per person (`_wardrobe`), with sleeves shaded from
it, and the week repeats from day six. Keep each week's colours distinct from
one another and from the room behind that coworker; `test/outfit_test.dart`
checks that nobody repeats within a week.

## Character expressions and motion

`EmployeeExpression` names neutral, amused, skeptical and dismayed states.
`OfficeScene` and `EmployeePortrait` reuse the same puppet; the compact
portrait is a different framing, not a new illustration. Marlene becomes
amused when an application is ready; encounter success/complication sets
amused/skeptical. A change of expression plays a short pop (a hop when amused,
a pull back when skeptical, a small sink when dismayed).

A group shot gives each person their own face. An outcome's `reactions`
says who takes it how, over the success/complication default: when Judy
volunteers Gary, the player has succeeded, but Gary is dismayed (wide eyes,
worried brows, a frown, and he stops sipping) while Keith is delighted.
Keith's frozen video feed stays neutral unless an outcome says otherwise.

Idle motion is restrained and stepped at 12 drawings a second, like shot
cut-out animation: breathing, blinks, glances, and one gesture loop each —
Marlene taps her pen, Gary sips from his NO. mug, Judy stamps a form,
Priya holds her laminated agenda and now and then points at the flip chart,
and Keith barely moves at all. The room
adds a drifting cloud, a swaying poster and blind cord, a second hand stuck at
11:58, Gary's blinking cursor, server lights and flickering panel. Motion stops
entirely when the platform asks for reduced motion. `CutoutMotion.enabled`
switches it off globally; widget tests do so, because the loop never settles.
