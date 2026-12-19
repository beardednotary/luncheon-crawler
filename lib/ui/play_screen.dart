import 'package:flutter/material.dart';

import '../game/controller.dart';
import '../game/state.dart';
import '../game/story.dart';
import 'office_scene.dart';
import 'personnel_components.dart';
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
    final today = story.encountersOn(encounter.day);
    final number = today.indexOf(encounter) + 1;
    String two(int n) => n.toString().padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            Eyebrow('${day.name} · ${day.theme}'),
            Eyebrow(
              'Encounter ${two(number)} / ${two(today.length)}',
              color: rust,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(encounter.title, style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.flag_outlined, size: 18, color: rust),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                encounter.quest,
                style: const TextStyle(color: muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        OfficeScene(
          npc: encounter.npc,
          sign: encounter.sign,
          reaction: decision?.succeeded,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                encounter.role,
                style: const TextStyle(fontSize: 11, color: muted),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              encounter.time,
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          ],
        ),
        const SizedBox(height: 28),
        if (outcome == null) ...[
          for (final paragraph in encounter.paragraphs) _Prose(paragraph),
          for (final passage in encounter.variants)
            if (passage.when.matches(state.flags, state.trust))
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: sage,
                  border: Border(left: BorderSide(color: ink, width: 3)),
                ),
                child: Text(
                  passage.text,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
          PaperPanel(
            padding: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(npcNames[encounter.npc]!),
                const SizedBox(height: 14),
                Text(
                  encounter.dialogue,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Prose(encounter.closing),
          const SizedBox(height: 8),
          const Eyebrow('How do you handle this?'),
          const SizedBox(height: 14),
          for (var i = 0; i < encounter.choices.length; i++)
            _ChoiceCard(
              choice: encounter.choices[i],
              index: i,
              controller: controller,
            ),
        ] else ...[
          Semantics(
            liveRegion: true,
            child: PaperPanel(
              color: decision!.succeeded ? sage : const Color(0xFFF1E5D7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        decision.succeeded ? Icons.task_alt : Icons.edit_note,
                        color: decision.succeeded ? ink : rust,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Eyebrow(
                          decision.succeeded
                              ? 'A small professional victory'
                              : 'A complication. Still employed.',
                          color: decision.succeeded ? ink : rust,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    outcome.title,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    outcome.text,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  _Effects(decision: decision),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.folder_outlined, color: rust, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('Added to your personnel file'),
                    const SizedBox(height: 5),
                    Text(
                      outcome.record,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: controller.canAct ? controller.advance : null,
              icon: const Icon(Icons.arrow_forward, size: 18),
              iconAlignment: IconAlignment.end,
              label: Text(
                outcome.next == 'report' ||
                        story.encounters[outcome.next]!.day > encounter.day
                    ? 'Clock out · Read your report'
                    : 'On to ${npcNames[story.encounters[outcome.next]!.npc]}',
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Prose extends StatelessWidget {
  const _Prose(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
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
    final open = choice.available(state.flags, state.trust);
    final mods = controller.engine.modifiers(state, choice);
    final value = state.attributes[choice.attribute]! + mods.amount;
    final detail = !open
        ? 'Not available · ${choice.locked}'
        : switch (choice.resolution) {
            Resolution.automatic => '${choice.attribute.label} · Guaranteed',
            Resolution.statGate =>
              '${choice.attribute.label} $value / ${choice.threshold} required · ${value >= choice.threshold ? 'Meets requirement' : 'Complication expected'}',
            Resolution.dice =>
              '${choice.attribute.label} · ${choice.threshold == 8
                  ? 'Routine'
                  : choice.threshold == 12
                  ? 'Awkward'
                  : 'Difficult'} check',
          };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: open ? cream : paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: rule),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: open && controller.canAct
              ? () => controller.choose(choice.id)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sage,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: open
                      ? Text(
                          String.fromCharCode(65 + index),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        )
                      : const Icon(Icons.lock_outline, size: 15, color: muted),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        choice.text,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: open ? ink : muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        choice.hint,
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        detail,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: open ? rust : muted,
                        ),
                      ),
                      if (open &&
                          choice.resolution != Resolution.automatic &&
                          mods.reasons.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          mods.reasons.join(' · '),
                          style: const TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
      spacing: 8,
      runSpacing: 8,
      children: labels
          .map(
            (label) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: cream.withValues(alpha: .8),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class EmployeeCard extends StatelessWidget {
  const EmployeeCard({super.key, required this.state});
  final GameState state;
  @override
  Widget build(BuildContext context) => PaperPanel(
    padding: 22,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EmployeeBadge(
          name: state.name,
          classification: employeeClassification(state.attributes),
          status: FilingStatus.filed,
          statusLabel: 'Provisionally employed',
        ),
        const SizedBox(height: 24),
        _Meter(
          label: 'Energy',
          value: state.energy,
          maximum: 10,
          icon: Icons.bolt_outlined,
        ),
        const SizedBox(height: 18),
        _Meter(
          label: 'Reputation',
          value: state.reputation,
          maximum: 100,
          icon: Icons.stars_outlined,
        ),
        if (state.depleted)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Professionally Depleted\n−2 to checks. The story goes on.',
              style: TextStyle(color: rust, fontSize: 12),
            ),
          ),
        const SizedBox(height: 22),
        const Divider(),
        const SizedBox(height: 16),
        const Eyebrow('Transferable skills'),
        const SizedBox(height: 14),
        for (final attribute in Attribute.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          attributeIcon(attribute),
                          size: 17,
                          color: ink,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          attribute.label,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${state.attributes[attribute]}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        const Divider(),
        const SizedBox(height: 16),
        const Eyebrow('People you know'),
        const SizedBox(height: 16),
        for (final npc in npcNames.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(npc.value, style: const TextStyle(fontSize: 13)),
                ),
                Text(
                  state.trust[npc.key] == 0
                      ? 'Neutral'
                      : '${signed(state.trust[npc.key]!)} trust',
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Meter extends StatelessWidget {
  const _Meter({
    required this.label,
    required this.value,
    required this.maximum,
    required this.icon,
  });
  final String label;
  final int value;
  final int maximum;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Icon(icon, size: 17, color: muted),
          const SizedBox(width: 6),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
          Text(
            '$value / $maximum',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Semantics(
        label: '$label $value out of $maximum',
        child: LinearProgressIndicator(
          value: value / maximum,
          minHeight: 4,
          backgroundColor: sage,
          color: value == 0 ? rust : ink,
          borderRadius: BorderRadius.circular(4),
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
      const Eyebrow('Human resources · Confidential-ish'),
      const SizedBox(height: 16),
      Text(
        'Your permanent record.',
        style: Theme.of(context).textTheme.displaySmall,
      ),
      const SizedBox(height: 12),
      const Text(
        'Small victories. Questionable decisions. All meticulously filed.',
        style: TextStyle(color: muted),
      ),
      const SizedBox(height: 24),
      if (MediaQuery.sizeOf(context).width < 850) ...[
        EmployeeCard(state: state),
        const SizedBox(height: 24),
      ],
      if (state.history.isEmpty)
        const PaperPanel(
          child: Text(
            'An immaculate record. Enjoy it while it lasts.\n\nComplete your first encounter to make history.',
          ),
        ),
      for (final decision in state.history)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: PersonnelRecord(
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
                const SizedBox(height: 16),
                _Effects(decision: decision),
              ],
            ),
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
    final flags = state.flags;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(report.eyebrow),
        const SizedBox(height: 16),
        Text(report.title, style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 12),
        Text(report.subtitle, style: const TextStyle(color: muted)),
        const SizedBox(height: 28),
        PaperPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Synergent Solutions · Internal document'),
              const SizedBox(height: 18),
              Text(
                'Day $dayNumber performance summary',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 20),
              Text(
                'EMPLOYEE   ${state.name}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text('STATUS   Provisionally employed'),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                'Reputation: ${state.reputation}/100 (${signed(reputationToday)} today)',
              ),
              Text('Energy remaining: ${state.energy}/10'),
              for (final fact in report.facts)
                Text('${fact.label}: ${fact.value(flags, state.trust)}'),
              const SizedBox(height: 22),
              const Eyebrow('Supervisor’s note'),
              const SizedBox(height: 12),
              Text(
                '“${report.note(flags, state.trust)}”',
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 18,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 22),
              RubberStamp(report.stamp, status: FilingStatus.filed),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Eyebrow('Your ${day.name}, on record'),
        const SizedBox(height: 16),
        for (final decision in today)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.task_alt, color: rust, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        decision.outcome(story).record,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        decision.outcome(story).note,
                        style: const TextStyle(color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (next != null) ...[
          const Text(
            'Energy restores overnight. Your reputation and relationships carry over.',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: controller.canAct ? controller.beginDay : null,
              icon: const Icon(Icons.arrow_forward, size: 18),
              iconAlignment: IconAlignment.end,
              label: Text('Start ${next.name}'),
            ),
          ),
        ] else if (day.teaser != null)
          PaperPanel(
            color: sage,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('End of the playable week, so far'),
                const SizedBox(height: 10),
                Text(
                  day.teaser!.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(day.teaser!.text),
              ],
            ),
          ),
      ],
    );
  }
}
