import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'game/controller.dart';
import 'game/story.dart';
import 'ui/creation_screen.dart';
import 'ui/play_screen.dart';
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
          'Energy reaches zero? You become Professionally Depleted: −2 to checks, but you can still make any choice. Energy resets at the start of a new story day.\n\n'
          'A few choices open only to people who have earned them, through trust or something you did earlier. A locked choice says what it needs.\n\n'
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
        appBar: AppBar(
          backgroundColor: paper,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 78,
          title: const Row(
            children: [
              Icon(Icons.lunch_dining_outlined, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'LUNCHEON\nCRAWLER',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (wide)
              const Padding(
                padding: EdgeInsets.only(right: 20),
                child: Eyebrow('An ordinary day. An unreasonable quest.'),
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
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
        ),
        body: controller.loading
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
                            onPressed: controller.busy ? null : controller.load,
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
                    Container(
                      color: cream,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      width: double.infinity,
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          Text(
                            state.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'Energy ${state.energy}/10',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'Rep ${state.reputation}/100',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: state == null
                        ? CreationScreen(controller: controller)
                        : SingleChildScrollView(
                            key: ValueKey(
                              '${state.encounterId}-${state.awaitingContinue}-$personnel',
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                                            EmployeeCard(state: state),
                                            const SizedBox(height: 20),
                                            const PaperPanel(
                                              padding: 18,
                                              color: sage,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Eyebrow(
                                                    'Notice to all staff',
                                                  ),
                                                  SizedBox(height: 12),
                                                  Text(
                                                    '“We optimize the way you optimize.”',
                                                    style: TextStyle(
                                                      fontFamily: 'Georgia',
                                                      fontSize: 18,
                                                      height: 1.4,
                                                    ),
                                                  ),
                                                  SizedBox(height: 8),
                                                  Text(
                                                    'Please do not ask what this means.',
                                                    style: TextStyle(
                                                      fontSize: 11,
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
                                          : PlayScreen(controller: controller),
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
                        border: Border(top: BorderSide(color: rule)),
                      ),
                      child: Text(
                        controller.busy
                            ? 'Filing your paperwork…'
                            : controller.saveError != null
                            ? 'Not saved · Retry above'
                            : 'Filed on this device · Your lunch break, your pace',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 10, color: muted),
                      ),
                    ),
                ],
              ),
        bottomNavigationBar: hasGame && !wide
            ? NavigationBar(
                selectedIndex: personnel ? 1 : 0,
                backgroundColor: cream,
                indicatorColor: sage,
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

class _Navigation extends StatelessWidget {
  const _Navigation({required this.personnel, required this.onChanged});
  final bool personnel;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final item in [false, true])
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            color: personnel == item ? ink : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              leading: Icon(
                item ? Icons.folder_outlined : Icons.work_outline,
                color: personnel == item ? cream : muted,
                size: 20,
              ),
              title: Text(
                item ? 'Personnel file' : 'Current assignment',
                style: TextStyle(
                  fontSize: 13,
                  color: personnel == item ? cream : ink,
                ),
              ),
              selected: personnel == item,
              onTap: () => onChanged(item),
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
