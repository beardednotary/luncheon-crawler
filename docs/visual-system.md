# Personnel interface

The interface is a fictional HR document system. Game mechanics appear through
employee aptitude, classifications, and the consequences recorded in a personnel
file. Use existing cream, sage, forest green, and rust tokens from `theme.dart`.
Keep flat illustration, fine rules, restrained typography and document language.

## Shared components

| Component | Use |
| --- | --- |
| `RubberStamp` | A short document disposition, in a double-rule rectangular frame |
| `BureaucraticStatus` | An icon and written filing status; never color alone |
| `PersonnelRecord` | Reference line, title, optional status, and record contents |
| `EmployeeBadge` | Employee number, name, classification and current standing |
| `IntakeRouting` | Identity, aptitude and clearance checks derived from actual form completion |
| `AttributeAllocationRow` | Attribute icon, label, explanation, value and 48-pixel allocation controls |

Use `FilingStatus.pending`, `.ready`, and `.filed` consistently. A completed form
is **ready for filing**; it is not filed until saved. Record entries and employee
badges reuse the same components as onboarding. Avoid XP bars, achievement
confetti, coins, fantasy motifs, gradients, blur or ornamental shadows.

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
- Existing text colors on cream, paper and sage meet 4.5:1 contrast. The tightest
  pair is muted on sage at approximately 4.53:1; do not reduce its opacity.

## Scene art: cut paper

Office scenes use the cut-paper style from PonyUp's trail scene
(`lib/ui/office_scene.dart`). Every piece is a flat fill with a slightly
hand-cut edge and one hard shadow below and to the right — one light source,
no blur. Card pieces (desks, plates, the cabinet) show a pale corrugated edge
up and to the left. This hard cast shadow is the only shadow allowed, and only
in scene art; documents and controls stay flat.

Each scene has three layers, so commissioned art can replace any one: the
room (`_RoomPainter`), the coworker (`_PuppetPainter`), and the desk and props
in front of them (`_DeskPainter`). Coworkers are jointed puppets: torso, head
and two-piece arms held with brass split pins. Shapes are cut once and cached.

## Character expressions and motion

`EmployeeExpression` names neutral, amused and skeptical states.
`OfficeScene` and `EmployeePortrait` reuse the same puppet; the compact
portrait is a different framing, not a new illustration. Marlene becomes
amused when an application is ready; encounter success/complication sets
amused/skeptical. A change of expression plays a short pop (a hop when amused,
a pull back when skeptical).

Idle motion is restrained and stepped at 12 drawings a second, like shot
cut-out animation: breathing, blinks, glances, and one gesture loop each —
Marlene taps her pen, Gary sips from his NO. mug, Judy stamps a form. The room
adds a drifting cloud, a swaying poster and blind cord, a second hand stuck at
11:58, Gary's blinking cursor, server lights and flickering panel. Motion stops
entirely when the platform asks for reduced motion. `CutoutMotion.enabled`
switches it off globally; widget tests do so, because the loop never settles.
