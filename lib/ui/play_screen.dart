import 'package:flutter/material.dart';

import '../game/controller.dart';
import '../game/state.dart';
import '../game/story.dart';
import 'office_scene.dart';
import 'personnel_components.dart';
import 'stationery.dart';
import 'theme.dart';

class PlayScreen extends StatelessWidget {
  const PlayScreen({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state!;
    final story = controller.engine.story;
    if (state.complete || state.dayComplete) {
      return ReportScreen(state: state, story: story, controller: controller);
    }
    final encounter = story.encounters[state.encounterId]!;
    final decision = state.pending;
    final outcome = decision?.outcome(story);
    final day = story.days[encounter.day]!;
    final progress = story.progress(encounter);
    String two(int n) => n.toString().padLeft(2, '0');
    final notes = [
      for (final passage in encounter.variants)
        if (passage.when.matches(state)) passage,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            LabelTape(
              'Encounter ${two(progress.step)} / ${two(progress.of)}',
              color: rust,
            ),
            Eyebrow('${day.name} · ${day.theme}', color: ink),
          ],
        ),
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text(
            encounter.title,
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
        const SizedBox(height: 10),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(
                text: 'Objective: ',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: encounter.quest),
            ],
          ),
          style: const TextStyle(fontFamily: typed, fontSize: 15, height: 1.4),
        ),
        const SizedBox(height: 26),
        // The scene, as a photo taped to the page.
        Taped(
          tilt: -.006,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: cream,
              boxShadow: paperShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
              child: Column(
                children: [
                  OfficeScene(
                    scene: encounter.scene,
                    cast: encounter.cast,
                    sign: encounter.sign,
                    reaction: decision?.succeeded,
                    reactions: {
                      for (final MapEntry(:key, :value)
                          in outcome?.reactions.entries ??
                              <MapEntry<String, Reaction>>[])
                        key: EmployeeExpression.values.byName(value.name),
                    },
                    day: encounter.day,
                    framing: encounter.framing,
                    // A punchline or a discovery: the camera cuts to it.
                    shot: outcome?.shot,
                  ),
                  const SizedBox(height: 6),
                  // Wraps rather than overflowing at large text sizes.
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      runSpacing: 2,
                      children: [
                        Text(
                          encounter.role,
                          style: const TextStyle(
                            fontFamily: typed,
                            fontSize: 12,
                            color: muted,
                          ),
                        ),
                        Text(
                          '${day.name} ${encounter.time}',
                          style: const TextStyle(
                            fontFamily: typed,
                            fontSize: 12,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        if (outcome == null) ...[
          PaperPanel(
            padding: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, paragraph) in encounter.paragraphs.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == encounter.paragraphs.length - 1 ? 0 : 16,
                    ),
                    child: Text(
                      paragraph,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
              ],
            ),
          ),
          // What the office remembers about yesterday, on sticky notes.
          for (final (i, note) in notes.indexed)
            Padding(
              padding: EdgeInsets.only(
                top: 18,
                left: i.isEven ? 6 : 28,
                right: i.isEven ? 28 : 6,
              ),
              child: StickyNote(
                tilt: handTilt(i, .014),
                child: Text(
                  note.text,
                  style: const TextStyle(
                    fontFamily: prose,
                    fontStyle: FontStyle.italic,
                    fontSize: 15,
                    height: 1.6,
                    color: ink,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 22),
          PaperPanel(
            color: cream,
            padding: 22,
            tilt: .003,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MemoHeader(
                  fields: [
                    ('From', npcNames[encounter.npc]!),
                    ('To', state.name),
                    ('Re', encounter.quest),
                  ],
                ),
                const SizedBox(height: 16),
                // People talking: the reading face. Typewriter type is for
                // the memo's header, and for things that were typed.
                Text(
                  encounter.dialogue,
                  style: const TextStyle(
                    fontFamily: prose,
                    fontSize: 16,
                    height: 1.65,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            encounter.closing,
            style: const TextStyle(
              fontFamily: prose,
              fontStyle: FontStyle.italic,
              fontSize: 16,
              height: 1.6,
              color: ink,
            ),
          ),
          const SizedBox(height: 22),
          const LabelTape('How do you handle this?'),
          const SizedBox(height: 18),
          for (var i = 0; i < encounter.choices.length; i++)
            _ChoiceCard(
              choice: encounter.choices[i],
              index: i,
              controller: controller,
            ),
        ] else ...[
          Semantics(
            liveRegion: true,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                PaperPanel(
                  color: cream,
                  padding: 24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 120),
                        child: Eyebrow(
                          decision!.succeeded
                              ? 'A small professional victory'
                              : 'A complication. Still employed.',
                          color: decision.succeeded ? forest : rust,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        outcome.title,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        outcome.text,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 20),
                      _Effects(decision: decision),
                    ],
                  ),
                ),
                Positioned(
                  top: 14,
                  right: 12,
                  child: RubberStamp(
                    decision.succeeded ? 'Approved' : 'Complication',
                    status: decision.succeeded
                        ? FilingStatus.ready
                        : FilingStatus.pending,
                    tilt: decision.succeeded ? .09 : -.08,
                    size: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.folder_outlined, color: ink, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('Added to your personnel file', color: ink),
                    const SizedBox(height: 4),
                    Text(
                      outcome.record,
                      style: const TextStyle(fontFamily: display, fontSize: 18),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (story.encounters[outcome.next] case final next?
              when next.day == encounter.day && next.passing != null) ...[
            const SizedBox(height: 30),
            _Passing(next.passing!),
          ],
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: CardButton(
              child: FilledButton.icon(
                onPressed: controller.canAct ? controller.advance : null,
                icon: const Icon(Icons.arrow_forward, size: 18),
                iconAlignment: IconAlignment.end,
                label: Text(
                  outcome.next == 'report' ||
                          story.encounters[outcome.next]!.day > encounter.day
                      ? 'Clock out · Read your report'
                      : story.encounters[outcome.next]!.arrival ??
                            'On to ${npcNames[story.encounters[outcome.next]!.npc]}',
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Something seen on the way to the next encounter: a snapshot of the
/// building, taped to the page, with a line of caption.
class _Passing extends StatelessWidget {
  const _Passing(this.passing);
  final Passing passing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Eyebrow('On the way', color: ink),
      const SizedBox(height: 16),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Taped(
          tilt: .012,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: cream,
              boxShadow: paperShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  VignetteScene(scene: passing.scene),
                  const SizedBox(height: 8),
                  Text(
                    passing.caption,
                    style: const TextStyle(
                      fontFamily: prose,
                      fontStyle: FontStyle.italic,
                      fontSize: 14,
                      height: 1.5,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.choice,
    required this.index,
    required this.controller,
  });
  final Choice choice;
  final int index;
  final GameController controller;
  @override
  Widget build(BuildContext context) {
    final state = controller.state!;
    final open = choice.available(state);
    final mods = controller.engine.modifiers(state, choice);
    final skill = choice.attribute;
    final value = skill == null ? 0 : state.attributes[skill]! + mods.amount;
    final detail = !open
        ? 'Not available · ${choice.locked}'
        : switch (choice.resolution) {
            Resolution.automatic =>
              skill == null
                  ? 'No check · Your call'
                  : '${skill.label} · Guaranteed',
            Resolution.statGate =>
              '${skill!.label} $value / ${choice.threshold} required · ${value >= choice.threshold ? 'Meets requirement' : 'Complication expected'}',
            Resolution.dice =>
              '${skill!.label} · ${choice.threshold == 8
                  ? 'Routine'
                  : choice.threshold == 12
                  ? 'Awkward'
                  : 'Difficult'} check',
          };
    final letter = String.fromCharCode(65 + index);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: IndexCard(
        tilt: handTilt(index),
        enabled: open,
        onTap: open && controller.canAct
            ? () => controller.choose(choice.id)
            : null,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 18, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: open ? rust : muted,
                          width: 1.8,
                        ),
                      ),
                      child: open
                          ? Text(
                              letter,
                              style: const TextStyle(
                                fontFamily: typed,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: rust,
                              ),
                            )
                          : const Icon(
                              Icons.lock_outline,
                              size: 16,
                              color: muted,
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          choice.text,
                          style: TextStyle(
                            fontFamily: display,
                            fontSize: 18,
                            height: 1.3,
                            color: open ? ink : muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          choice.hint,
                          style: const TextStyle(
                            fontFamily: prose,
                            fontStyle: FontStyle.italic,
                            fontSize: 13.5,
                            height: 1.5,
                            color: muted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          detail,
                          style: TextStyle(
                            fontFamily: typed,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: open ? rust : muted,
                          ),
                        ),
                        if (open &&
                            choice.resolution != Resolution.automatic &&
                            mods.reasons.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            mods.reasons.join(' · '),
                            style: const TextStyle(
                              fontFamily: typed,
                              fontSize: 12.5,
                              color: muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!open)
              const Positioned(
                right: 14,
                top: 14,
                child: ExcludeSemantics(
                  child: RubberStamp('Not authorized', tilt: .1, size: 10),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What a decision cost or earned, as typed slips.
class _Effects extends StatelessWidget {
  const _Effects({required this.decision});
  final Decision decision;
  @override
  Widget build(BuildContext context) {
    final labels = <String>[
      if (decision.energyChange != 0) '${signed(decision.energyChange)} Energy',
      if (decision.reputationChange != 0)
        '${signed(decision.reputationChange)} Reputation',
      for (final entry in decision.trustChanges.entries)
        if (entry.value != 0)
          '${signed(entry.value)} ${npcNames[entry.key]} trust',
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (i, label) in labels.indexed)
          Transform.rotate(
            angle: handTilt(i, .02),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: const BoxDecoration(
                color: manila,
                boxShadow: paperShadow,
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: typed,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The sidebar: your badge, and a typed sheet of where you stand.
class EmployeeCard extends StatelessWidget {
  const EmployeeCard({super.key, required this.state, required this.story});
  final GameState state;
  final Story story;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      EmployeeBadge(
        name: state.name,
        classification: employeeClassification(state.attributes),
        status: FilingStatus.filed,
        statusLabel: 'Provisionally employed',
      ),
      const SizedBox(height: 22),
      PaperPanel(
        padding: 18,
        tilt: -.004,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LeaderRow('Energy', '${state.energy} / 10'),
            const SizedBox(height: 8),
            PunchCard(value: state.energy),
            if (state.depleted)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Professionally Depleted\n−2 to checks. The story goes on.',
                  style: TextStyle(
                    fontFamily: typed,
                    color: rust,
                    fontSize: 13,
                  ),
                ),
              ),
            const SizedBox(height: 18),
            LeaderRow('Reputation', '${state.reputation} / 100'),
            const SizedBox(height: 6),
            RulerMeter(value: state.reputation),
            const SizedBox(height: 22),
            const Eyebrow('Transferable skills', color: ink),
            const SizedBox(height: 10),
            for (final attribute in Attribute.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LeaderRow(
                  attribute.label,
                  '${state.attributes[attribute]}',
                  leading: ExcludeSemantics(
                    child: Icon(attributeIcon(attribute), size: 16, color: ink),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            const Eyebrow('People you know', color: ink),
            const SizedBox(height: 10),
            for (final npc in npcNames.entries)
              if (state.met(story).contains(npc.key))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: LeaderRow(
                    npc.value,
                    state.trust[npc.key] == 0
                        ? 'Neutral'
                        : '${signed(state.trust[npc.key]!)} trust',
                    valueColor: (state.trust[npc.key] ?? 0) < 0 ? rust : ink,
                  ),
                ),
          ],
        ),
      ),
    ],
  );
}

class PersonnelScreen extends StatelessWidget {
  const PersonnelScreen({super.key, required this.state, required this.story});
  final GameState state;
  final Story story;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const LabelTape('Human resources · Confidential-ish', color: forest),
      const SizedBox(height: 18),
      Semantics(
        header: true,
        child: Text(
          'Your permanent record.',
          style: Theme.of(context).textTheme.displaySmall,
        ),
      ),
      const SizedBox(height: 10),
      const Text(
        'Small victories. Questionable decisions. All meticulously filed.',
        style: TextStyle(fontFamily: typed, fontSize: 15),
      ),
      const SizedBox(height: 24),
      if (MediaQuery.sizeOf(context).width < 850) ...[
        EmployeeCard(state: state, story: story),
        const SizedBox(height: 28),
      ],
      // The manila folder the records live in.
      Container(
        width: double.infinity,
        decoration: const BoxDecoration(color: manila, boxShadow: paperShadow),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PERSONNEL FILE · ${state.name.toUpperCase()}',
              style: const TextStyle(
                fontFamily: typed,
                fontWeight: FontWeight.w700,
                fontSize: 13,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            if (state.history.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: PaperPanel(
                  child: Text(
                    'An immaculate record. Enjoy it while it lasts.\n\nComplete your first encounter to make history.',
                  ),
                ),
              ),
            for (final (i, decision) in state.history.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: PersonnelRecord(
                  tilt: handTilt(i, .004),
                  reference: () {
                    final e = story.encounters[decision.encounterId]!;
                    return '${story.days[e.day]!.name} ${e.time} · ${npcNames[e.npc]}';
                  }(),
                  title: decision.outcome(story).record,
                  status: const BureaucraticStatus(
                    'On record',
                    status: FilingStatus.filed,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(decision.outcome(story).note),
                      const SizedBox(height: 14),
                      _Effects(decision: decision),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class ReportScreen extends StatelessWidget {
  const ReportScreen({
    super.key,
    required this.state,
    required this.story,
    required this.controller,
  });
  final GameState state;
  final Story story;
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final dayNumber = story.encounters[state.history.last.encounterId]!.day;
    final day = story.days[dayNumber]!;
    final report = day.report;
    final today = [
      for (final d in state.history)
        if (story.encounters[d.encounterId]!.day == dayNumber) d,
    ];
    final reputationToday = today.fold(0, (sum, d) => sum + d.reputationChange);
    final next = state.dayComplete
        ? story.days[story.encounters[state.encounterId]!.day]
        : null;
    const typedLine = TextStyle(fontFamily: typed, fontSize: 14.5, height: 1.6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LabelTape(report.eyebrow, color: forest),
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text(
            report.title,
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          report.subtitle,
          style: const TextStyle(fontFamily: typed, fontSize: 15),
        ),
        const SizedBox(height: 28),
        PaperPanel(
          color: cream,
          padding: 26,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Letterhead.
              const Text(
                'Synergent Solutions',
                style: TextStyle(fontFamily: display, fontSize: 20),
              ),
              const Text(
                'We optimize the way you optimize.',
                style: TextStyle(
                  fontFamily: prose,
                  fontStyle: FontStyle.italic,
                  fontSize: 12.5,
                  color: muted,
                ),
              ),
              const SizedBox(height: 12),
              Container(height: 1.2, color: ink),
              const SizedBox(height: 2),
              Container(height: 1.2, color: ink),
              const SizedBox(height: 20),
              Text(
                'Day $dayNumber performance summary',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              Text('EMPLOYEE:  ${state.name}', style: typedLine),
              const Text('STATUS:    Provisionally employed', style: typedLine),
              const SizedBox(height: 14),
              Text(
                'Reputation: ${state.reputation}/100 (${signed(reputationToday)} today)',
                style: typedLine,
              ),
              Text('Energy remaining: ${state.energy}/10', style: typedLine),
              for (final fact in report.facts)
                Text('${fact.label}: ${fact.value(state)}', style: typedLine),
              const SizedBox(height: 26),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: StickyNote(
                  tilt: -.012,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Eyebrow('Supervisor’s note', color: ink),
                      const SizedBox(height: 8),
                      Text(
                        '“${report.note(state)}”',
                        style: const TextStyle(
                          fontFamily: prose,
                          fontStyle: FontStyle.italic,
                          fontSize: 17,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Align(
                alignment: Alignment.centerRight,
                child: RubberStamp(
                  report.stamp,
                  status: FilingStatus.filed,
                  tilt: -.07,
                  size: 14,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        Eyebrow('Your ${day.name}, on record', color: ink),
        const SizedBox(height: 14),
        for (final (i, decision) in today.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: IndexCard(
              tilt: handTilt(i, .005),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      decision.outcome(story).record,
                      style: const TextStyle(fontFamily: display, fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      decision.outcome(story).note,
                      style: const TextStyle(color: muted, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        if (day.invitation case final invitation?) ...[
          const SizedBox(height: 10),
          const Eyebrow('In your inbox', color: ink),
          const SizedBox(height: 14),
          _Invitation(invitation),
          const SizedBox(height: 26),
        ],
        if (next != null) ...[
          const Text(
            'Energy restores overnight. Your reputation and relationships carry over.',
            style: TextStyle(fontFamily: typed, fontSize: 14.5),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: CardButton(
              child: FilledButton.icon(
                onPressed: controller.canAct ? controller.beginDay : null,
                icon: const Icon(Icons.arrow_forward, size: 18),
                iconAlignment: IconAlignment.end,
                label: Text('Start ${next.name}'),
              ),
            ),
          ),
        ] else if (day.teaser case final teaser?)
          PaperPanel(
            color: manila,
            tilt: .004,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('End of the playable week, so far', color: ink),
                const SizedBox(height: 10),
                Text(teaser),
              ],
            ),
          ),
      ],
    );
  }
}

/// Tomorrow's calendar invitation: a printed invite with a tear-off
/// calendar page, filed at the end of a day report.
class _Invitation extends StatelessWidget {
  const _Invitation(this.invite);
  final CalendarInvite invite;

  @override
  Widget build(BuildContext context) {
    final (startTime, meridiem) = invite.start;
    final when = '${invite.weekday} · ${invite.time}';
    const label = TextStyle(
      fontFamily: typed,
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      height: 1.5,
    );
    const value = TextStyle(fontFamily: typed, fontSize: 14, height: 1.5);
    final fields = [
      ('Where', invite.location),
      ('Organizer', invite.organizer),
      ('Attendance', invite.attendance),
      ('Agenda', invite.agenda),
    ];
    return Transform.rotate(
      angle: -.004,
      child: DecoratedBox(
        decoration: const BoxDecoration(color: cream, boxShadow: paperShadow),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: forest,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              child: Row(
                children: [
                  const ExcludeSemantics(
                    child: Icon(Icons.event_outlined, size: 16, color: mustard),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      invite.label,
                      style: const TextStyle(
                        fontFamily: typed,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: cream,
                        letterSpacing: .6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: _CalendarPage(
                          weekday: invite.weekday,
                          time: startTime,
                          meridiem: meridiem,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invite.title,
                              style: const TextStyle(
                                fontFamily: display,
                                fontSize: 22,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(when, style: value),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(height: 1, color: rule),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked = constraints.maxWidth < 380;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (key, text) in fields)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: stacked
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${key.toUpperCase()}:',
                                          style: label,
                                        ),
                                        Text(text, style: value),
                                      ],
                                    )
                                  : Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          width: 120,
                                          child: Text(
                                            '${key.toUpperCase()}:',
                                            style: label,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(text, style: value),
                                        ),
                                      ],
                                    ),
                            ),
                        ],
                      );
                    },
                  ),
                  if (invite.footnote case final footnote?) ...[
                    const SizedBox(height: 6),
                    Text(
                      footnote,
                      style: const TextStyle(
                        fontStyle: FontStyle.italic,
                        color: muted,
                        fontSize: 14.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (invite.stamp case final stamp?) ...[
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: RubberStamp(stamp, tilt: -.045),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A tear-off desk-calendar page: the weekday on a red band over the time.
class _CalendarPage extends StatelessWidget {
  const _CalendarPage({
    required this.weekday,
    required this.time,
    required this.meridiem,
  });
  final String weekday;
  final String time;
  final String meridiem;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.035,
    child: Container(
      width: 70,
      decoration: const BoxDecoration(color: paper, boxShadow: paperShadow),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: rust,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              weekday.substring(0, 3).toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: typed,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: cream,
                letterSpacing: 2,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
            child: Column(
              children: [
                FittedBox(
                  child: Text(
                    time,
                    style: const TextStyle(fontFamily: display, fontSize: 21),
                  ),
                ),
                Text(
                  meridiem,
                  style: const TextStyle(fontFamily: typed, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
