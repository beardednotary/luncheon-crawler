import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'game/controller.dart';
import 'game/story.dart';
import 'ui/creation_screen.dart';
import 'ui/play_screen.dart';
import 'ui/stationery.dart';
import 'ui/theme.dart';

class LuncheonApp extends StatelessWidget {
  const LuncheonApp({super.key, required this.controller});
  final GameController controller;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Luncheon Crawler',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: GameShell(controller: controller),
  );
}

class GameShell extends StatefulWidget {
  const GameShell({super.key, required this.controller});
  final GameController controller;
  @override
  State<GameShell> createState() => _GameShellState();
}

class _GameShellState extends State<GameShell> {
  bool personnel = false;

  Future<void> _restart() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit a new application?'),
        content: const Text(
          'This replaces your current career and its personnel file. You will create a new employee and start Monday again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep my career'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Start over'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.reset();
      if (mounted) setState(() => personnel = false);
    }
  }

  void _handbook() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('The unofficial handbook'),
      content: const SingleChildScrollView(
        child: Text(
          'Choose how to handle each encounter. There is no timer, and complications keep the story moving.\n\n'
          'Wits finds loopholes. Charm wins people over. Composure keeps you steady. Grit gets you through.\n\n'
          'Some choices are guaranteed. Skill requirements use your current attribute and modifiers. Uncertain choices roll a D20, add your attribute and modifiers, then compare with a target. A 1 or 20 is not an automatic failure or success.\n\n'
          'Routine: 8 · Awkward: 12 · Difficult: 16\n\n'
          'Energy reaches zero? You become Professionally Depleted: −2 to checks. Energy resets at the start of a new story day.\n\n'
          'A few choices open only to people who have earned them, through trust or something you did earlier. Some just take more energy than you have left. A locked choice says what it needs.\n\n'
          'Some choices have no check at all. They are just decisions, with no right answer.\n\n'
          'Reputation measures your standing, not your worth. Trust measures your relationships with individual coworkers.\n\n'
          'Your choices and rolls save on this device. Come back whenever. This is a game, not a second job.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Noted. Allegedly.'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final state = controller.state;
      final wide = MediaQuery.sizeOf(context).width >= 850;
      final hasGame = state != null && controller.loadError == null;
      return Scaffold(
        // The desk blotter along the top of the desk.
        appBar: AppBar(
          backgroundColor: forest,
          foregroundColor: cream,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 74,
          title: const Row(
            children: [
              Icon(Icons.lunch_dining_outlined, size: 28, color: mustard),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Luncheon Crawler',
                  style: TextStyle(
                    fontFamily: display,
                    fontSize: 24,
                    height: 1.1,
                    color: cream,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (wide)
              const Padding(
                padding: EdgeInsets.only(right: 20),
                child: Text(
                  'An ordinary day. An unreasonable quest.',
                  style: TextStyle(
                    fontFamily: prose,
                    fontStyle: FontStyle.italic,
                    fontSize: 14,
                    color: manila,
                  ),
                ),
              ),
            PopupMenuButton<String>(
              tooltip: 'Employee menu',
              onSelected: (value) {
                if (value == 'handbook') _handbook();
                if (value == 'restart') _restart();
                if (value == 'debug') {
                  showDialog<void>(
                    context: context,
                    builder: (_) => _DebugPanel(controller: controller),
                  );
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'handbook',
                  child: Text('Employee handbook'),
                ),
                if (state != null || controller.loadError != null)
                  PopupMenuItem(
                    value: 'restart',
                    enabled: !controller.busy,
                    child: const Text('Start a new career'),
                  ),
                if (kDebugMode && state != null)
                  const PopupMenuItem(
                    value: 'debug',
                    child: Text('Developer inspector'),
                  ),
              ],
            ),
            const SizedBox(width: 12),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(5),
            child: Container(height: 5, color: const Color(0xFF2E4639)),
          ),
        ),
        body: DeskSurface(
          child: controller.loading
              ? const Center(child: CircularProgressIndicator())
              : controller.loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: PaperPanel(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.folder_off_outlined,
                              size: 40,
                              color: rust,
                            ),
                            const SizedBox(height: 16),
                            Text(controller.loadError!),
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: controller.busy
                                  ? null
                                  : controller.load,
                              child: const Text('Retry opening file'),
                            ),
                            TextButton(
                              onPressed: controller.busy ? null : _restart,
                              child: const Text('Start over'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    if (controller.saveError != null)
                      Material(
                        color: const Color(0xFFF2DDC9),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    controller.saveError!,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: controller.busy
                                    ? null
                                    : controller.retrySave,
                                child: const Text('Retry save'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (hasGame && !wide)
                      // A strip of receipt paper: who you are and what's left.
                      Container(
                        decoration: const BoxDecoration(
                          color: paper,
                          boxShadow: paperShadow,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 9,
                        ),
                        width: double.infinity,
                        child: DefaultTextStyle.merge(
                          style: const TextStyle(
                            fontFamily: typed,
                            fontSize: 13.5,
                            color: ink,
                          ),
                          child: Wrap(
                            spacing: 16,
                            runSpacing: 6,
                            children: [
                              Text(
                                state.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text('Energy ${state.energy}/10'),
                              Text('Rep ${state.reputation}/100'),
                            ],
                          ),
                        ),
                      ),
                    Expanded(
                      child: state == null
                          ? CreationScreen(controller: controller)
                          : SingleChildScrollView(
                              // A new page starts at the top. The day's report
                              // and the next day's first encounter share a
                              // cursor, so the report flag is part of the key.
                              key: ValueKey(
                                '${state.encounterId}-${state.awaitingContinue}-${state.dayComplete}-$personnel',
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: wide ? 40 : 20,
                                vertical: wide ? 44 : 28,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 1080,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (wide) ...[
                                        SizedBox(
                                          width: 258,
                                          child: Column(
                                            children: [
                                              _Navigation(
                                                personnel: personnel,
                                                onChanged: (value) => setState(
                                                  () => personnel = value,
                                                ),
                                              ),
                                              const SizedBox(height: 20),
                                              EmployeeCard(
                                                state: state,
                                                story: controller.engine.story,
                                              ),
                                              const SizedBox(height: 20),
                                              const StickyNote(
                                                tilt: .02,
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Eyebrow(
                                                      'Notice to all staff',
                                                      color: ink,
                                                    ),
                                                    SizedBox(height: 10),
                                                    Text(
                                                      '“We optimize the way you optimize.”',
                                                      style: TextStyle(
                                                        fontFamily: display,
                                                        fontSize: 18,
                                                        height: 1.35,
                                                      ),
                                                    ),
                                                    SizedBox(height: 8),
                                                    Text(
                                                      'Please do not ask what this means.',
                                                      style: TextStyle(
                                                        fontFamily: typed,
                                                        fontSize: 12.5,
                                                        color: muted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 44),
                                      ],
                                      Expanded(
                                        child: personnel
                                            ? PersonnelScreen(
                                                state: state,
                                                story: controller.engine.story,
                                              )
                                            : PlayScreen(
                                                controller: controller,
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                    if (hasGame)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: const BoxDecoration(
                          border: Border(top: BorderSide(color: kraftDeep)),
                        ),
                        child: Text(
                          controller.busy
                              ? 'Filing your paperwork…'
                              : controller.saveError != null
                              ? 'Not saved · Retry above'
                              : 'Filed on this device · Your lunch break, your pace',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: typed,
                            fontSize: 12,
                            color: ink,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        bottomNavigationBar: hasGame && !wide
            ? NavigationBar(
                selectedIndex: personnel ? 1 : 0,
                onDestinationSelected: (index) =>
                    setState(() => personnel = index == 1),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.work_outline),
                    label: 'Assignment',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.folder_outlined),
                    label: 'Personnel file',
                  ),
                ],
              )
            : null,
      );
    },
  );
}

/// Two folder tabs: the current assignment, and your file.
class _Navigation extends StatelessWidget {
  const _Navigation({required this.personnel, required this.onChanged});
  final bool personnel;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final item in [false, true])
        Padding(
          padding: EdgeInsets.only(
            bottom: 8,
            right: personnel == item ? 0 : 18,
          ),
          child: Material(
            color: personnel == item ? manila : const Color(0xFFD9C08A),
            shape: const BeveledRectangleBorder(
              borderRadius: BorderRadius.only(topRight: Radius.circular(12)),
            ),
            elevation: 0,
            child: InkWell(
              onTap: () => onChanged(item),
              child: Semantics(
                selected: personnel == item,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 18, 12),
                  child: Row(
                    children: [
                      Icon(
                        item ? Icons.folder_outlined : Icons.work_outline,
                        color: ink,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item ? 'Personnel file' : 'Current assignment',
                          style: TextStyle(
                            fontFamily: typed,
                            fontSize: 15,
                            fontWeight: personnel == item
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _DebugPanel extends StatelessWidget {
  const _DebugPanel({required this.controller});
  final GameController controller;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final state = controller.state!;
      return AlertDialog(
        title: const Text('Developer inspector'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Debug builds only. Resource edits are saved.',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                const SizedBox(height: 16),
                Text(
                  'Cursor: ${state.encounterId} · Pending: ${state.awaitingContinue}',
                ),
                Text(
                  'Energy: ${state.energy} · Reputation: ${state.reputation}',
                ),
                Text(
                  'Attributes: ${state.attributes.map((key, value) => MapEntry(key.name, value))}',
                ),
                Text('Trust: ${state.trust}'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: controller.canAct
                          ? () => controller.debugResources(energy: 0)
                          : null,
                      child: const Text('Deplete Energy'),
                    ),
                    OutlinedButton(
                      onPressed: controller.canAct
                          ? () => controller.debugResources(energy: 10)
                          : null,
                      child: const Text('Restore Energy'),
                    ),
                    OutlinedButton(
                      onPressed: controller.canAct
                          ? () => controller.debugResources(
                              reputation: state.reputation - 10,
                            )
                          : null,
                      child: const Text('Rep −10'),
                    ),
                    OutlinedButton(
                      onPressed: controller.canAct
                          ? () => controller.debugResources(
                              reputation: state.reputation + 10,
                            )
                          : null,
                      child: const Text('Rep +10'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Next D20: ${controller.nextRoll ?? 'Random'}'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final roll in [null, 1, 10, 20])
                      TextButton(
                        onPressed: controller.canAct
                            ? () => controller.debugRoll(roll)
                            : null,
                        child: Text(roll == null ? 'Random' : 'Force $roll'),
                      ),
                  ],
                ),
                const Divider(),
                const Text(
                  'Story flags',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SelectableText(
                  state.flags.isEmpty
                      ? 'None'
                      : (state.flags.toList()..sort()).join('\n'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Resolved checks',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final decision in state.history)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: SelectableText(
                      '${decision.encounterId} / ${decision.choiceId}\n'
                      '${decision.choice(controller.engine.story).resolution == Resolution.automatic ? 'Automatic' : 'Roll ${decision.roll ?? '—'} + attribute ${decision.attributeValue} + modifiers ${decision.modifier} = ${decision.total}; target ${decision.choice(controller.engine.story).threshold}'}\n'
                      '${decision.succeeded ? 'Success' : 'Complication'}${decision.reasons.isEmpty ? '' : '\n${decision.reasons.join('\n')}'}',
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to work'),
          ),
        ],
      );
    },
  );
}
