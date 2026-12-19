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
  Baskerville for prose, **including what people say**; Courier Prime for
  anything typed, such as labels, memo headers, ledgers and stats. A memo's
  FROM / TO / RE header is typed, but the conversation under it is prose:
  a whole exchange in typewriter type is tiring to read. Reserve Courier for
  things that really were typed: documents, forms, emails, records. Labels
  are typed in ordinary case. Only Dymo tape and stamps are capitals. Fonts
  are OFL and bundled under `assets/fonts/`. Printed signs inside the scene
  art use Roboto, the platform's own face.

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

Office scenes use the cut-paper style from PonyUp's trail scene. Every piece
is a flat fill with a slightly hand-cut edge and one hard shadow below and
to the right — one light source, no blur. Card pieces (desks, plates, the
cabinet) show a pale corrugated edge up and to the left. The interface
shares this one light: its paper casts the same hard shadow (`paperShadow`),
and nothing anywhere uses a blurred one. Flat translucent shapes may stand
for light falling on a wall (IT's monitor glow, Judy's lamp); never a
gradient.

Each scene has three layers, so commissioned art can replace any one: the
room (`_RoomPainter`, `lib/ui/scene_rooms.dart`), the coworker
(`_PuppetPainter`, `scene_puppet.dart`), and the desk and props in front of
them (`_DeskPainter`, `scene_desks.dart`). `office_scene.dart` holds the
widgets, the camera and the shared cutting tools. Coworkers are jointed
puppets: torso, head and two-piece arms held with brass split pins. Shapes
are cut once and cached **by name**, so two pieces in different places need
different names.

The criticism to keep answering is repetition, not quality. Vary the
composition, the poses and the rooms before adding animation.

### Every department is its own place

Rooms must not be one room with a different poster. Each has its own wall,
floor and light, its own way of putting up the wall sign, and clutter that
says who works there before anyone speaks. The 11:58 clock is the lobby's
and the conference room's; blinds are the lobby's alone.

| Scene | Wall, floor, light | The sign is… | What the room says |
| --- | --- | --- | --- |
| `reception` | Striped sage wallpaper, lobby tile, the one window | A notice in a brass frame | Fake ficus (price tag still on) beside the real, browning Henderson fern; visitor lanyards on hooks, one hook empty; a 2004 *Workplace of the Year, finalist* certificate and trophy; MARLENE nameplate and I JUST WORK HERE; her phone face down; the visitor log |
| `it` | Painted cinderblock, no window, a missing ceiling tile, monitor glow | Greenbar printout taped to the server rack | Three old monitors (the ticket; a bouncing SYNERGENT screensaver; NO SIGNAL), a patch panel's cables, a fax, a clock flashing 12:00, the HARDWARE DISPOSAL — DO NOT DISPOSE box |
| `accounting` | Wallpaper over wood panelling, lamplight | A framed cross-stitch, with a heart | Binders for every year since 1996, overstuffed; family photographs on wall and desk; hard candy; PENDING and ALSO PENDING trays; the ACTING MANAGER 2009 pen mug; drawers MISC, MISC (2) and a folder tab OLD / DO NOT USE |
| `strategy` | Pale blue wall, consultant-pattern carpet tiles | A motivational poster: a mountain, SYNERGY | A whiteboard of Synergy against Alignment and an arrow to Q5; the SYN-ERGY? flip chart; Keith's shut door (AT OFFSITE); stress balls in a pyramid; a TEAMWORK mug; the laminator |
| `whiteboard` | Priya's status board in close-up; a marker keeps circling item 2 | The heading | Nobody: the board is the joke |
| `conference` | Projector screen (Keith, camera off), bunting, napkin tower, domed tray, spider phone | The banner | Priya stands; everyone else is seated along the table |
| `conference_call` | The same room, with Keith on the screen in front of a reception sign and fern | The banner | As above, with Keith inside the projection |

`sceneProps` in `lib/game/story.dart` lists each room's props that the
camera can cut to; `test/scene_test.dart` checks that the art draws and
describes every one. Add a prop there when you draw one worth a close-up.

### The camera

`Encounter.framing` and `Outcome.shot` direct a camera over the 600 × 293
scene. Nothing is redrawn: the camera chooses what part of the scene to show.

- **Standard** (the default): the room with ceiling and carpet cropped, about
  a fifth shorter on the page than the whole scene, so dialogue and choices
  arrive sooner. Single coworkers stand a touch smaller (scale .92, scaled
  about the desk so their hands stay on it), leaving more room to see.
- **Wide**: the whole scene. Meetings and the whiteboard open wide; an
  encounter can ask for it (`"shot": "wide"`) for a big reveal.
- **Close** (`close:<coworker>`): a reaction close-up, head and shoulders,
  for a punchline. The person must be in the picture.
- **Insert** (`insert:<prop>`): a cut to one prop, for a discovery: the
  visitor log, Ticket #4812, the pen mug, Keith's lobby on the projector.

A cut keeps the frame's shape, so the page does not jump. Within one
encounter the camera pushes in over about 0.4 seconds, on the same 12
drawings a second as everything else; a new encounter cuts. With reduced
motion it cuts. Small text drawn for an insert (the log's entries, drawer
labels, the mug) only needs to be legible in the insert. Use cuts where the
text has a payoff to show, not everywhere: about one encounter in two.

### Seen on the way

An encounter's `passing` is a small picture of the building shown on the
outcome screen before the player goes there: a snapshot taped to the page,
with one plain line of caption. Nobody is in it. Vignettes
(`scene_vignettes.dart`) have their own frame each and type large enough to
read on a phone:

| Vignette | Before | What it shows |
| --- | --- | --- |
| `copier` | Monday, Gary | OUT OF ORDER, corrected by hand to TONER, PAPER, then OPTIONS; "ticket raised —G" |
| `break_room` | Tuesday, Gary | HAPPY BIRTHDAY KEITH!, one slice gone; his slice saved, labelled; a card: We missed you! |
| `employee_of_month` | Tuesday, Judy | A 1998 board of twelve frames, one filled: M. Henderson, wide tie, calculator |
| `org_chart` | Wednesday, the luncheon | Keith three times, each reporting to the one above; Priya on a dotted line to all three; M. Henderson still in Accounts |

Use them occasionally, between rooms, where the walk passes something with
a history. They should never be needed to follow the story.

### Coworkers' clothes

Coworkers change clothes every day. `outfit(npc, day)` picks a shirt from a
five-colour working week per person (`_wardrobe`), with sleeves shaded from
it, and the week repeats from day six. Keep each week's colours distinct from
one another and from the room behind that coworker; `test/scene_test.dart`
checks that nobody repeats within a week.

An encounter's `cast` decides who appears. Single-person scenes draw the
first of them in the centre; the conference scenes seat the rest in cast
order (`_blocking`). Keith only ever appears on the projector: his puppet is
clipped to the screen, sits too close to his webcam and off to one side,
and updates at a laggy video frame rate (about every 1.7 seconds) rather
than the usual 12 drawings a second.

A scene's props should deliver a punchline the text sets up, not only set
the location. The joke must still be readable when the scene is small on a
phone, and no animated piece (the marker, Priya's pointing hand) may cover
the words it is pointing at. `describeScene`, `describeShot` and
`describeVignette` give each picture a semantics label that includes the
joke, for screen readers.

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

### Posture

Nobody faces front like a paper doll. `_posture` gives each coworker a
shoulder width, a three-quarter turn of the face (features slide across the
head, the far ear goes behind it, the far eye narrows, and the side of the
body comes into view), how far they sink into the chair, a lean at the
hips, and a head that comes forward when they lean in:

- **Gary**: broad, slouched, turned away towards his monitors. His eyes come
  round to you; his chin stays down. Heavy-lidded when neutral.
- **Judy**: narrow, leaning in over the desk with her forearm along it,
  looking at you over glasses that have slid down her nose.
- **Marlene**: resting on one elbow, chin in her hand, reading glasses
  pushed up into her hair.
- **Priya**: slim, up on her toes, leaning in, the agenda held up like a
  banner; her other hand explains, open-palmed, and now and then points.
- **Keith**: on the call, turned a little off camera, looking down at his
  phone with his eyelids halfway. He looks up when the story gives him a face.

Idle motion is restrained and stepped at 12 drawings a second, like shot
cut-out animation: breathing, blinks, glances, and one gesture loop each —
Marlene taps her pen, Gary sips from his NO. mug, Judy stamps a form,
Priya waves the agenda and talks with her hands, and Keith barely moves at
all. The rooms add a drifting cloud and a swaying blind cord, a second hand
stuck at 11:58, Gary's cursor, a bouncing screensaver, a clock flashing
12:00, server lights and a flickering panel. Loops are phased so that a
still frame catches everyone with their eyes open and Gary between sips.
Motion stops entirely when the platform asks for reduced motion.
`CutoutMotion.enabled` switches it off globally; widget tests do so,
because the loop never settles.

To look at every scene, shot and vignette without playing, render them:
`flutter test tool/render_scenes_test.dart --dart-define=OUT=<folder>`.
`flutter test` on its own does not run it.
