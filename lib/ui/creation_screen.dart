import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/controller.dart';
import '../game/story.dart';
import 'office_scene.dart';
import 'personnel_components.dart';
import 'stationery.dart';
import 'theme.dart';

class CreationScreen extends StatefulWidget {
  const CreationScreen({super.key, required this.controller});
  final GameController controller;
  @override
  State<CreationScreen> createState() => _CreationScreenState();
}

class _CreationScreenState extends State<CreationScreen> {
  final name = TextEditingController();
  final attributes = {for (final a in Attribute.values) a: 2};
  int get remaining => 12 - attributes.values.fold(0, (a, b) => a + b);
  bool get hasName => name.text.trim().isNotEmpty;
  bool get ready => hasName && remaining == 0;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _allocate(Attribute attribute, int delta) {
    final next = attributes[attribute]! + delta;
    if (next < 2 || next > 4 || (delta > 0 && remaining == 0)) return;
    setState(() => attributes[attribute] = next);
    if (!MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.selectionClick();
    }
  }

  void _submit() {
    if (!ready || !widget.controller.canAct) return;
    FocusScope.of(context).unfocus();
    widget.controller.start(name.text, attributes);
  }

  Widget _action({required bool compact}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Semantics(
        liveRegion: true,
        child: BureaucraticStatus(
          ready
              ? 'Cleared for your first day.'
              : remaining > 0
              ? '$remaining ${remaining == 1 ? 'point' : 'points'} left to assign${hasName ? '' : ' · Name required'}'
              : 'Enter your employee name to continue.',
          status: ready ? FilingStatus.ready : FilingStatus.pending,
        ),
      ),
      const SizedBox(height: 8),
      CardButton(
        child: FilledButton(
          onPressed: ready && widget.controller.canAct ? _submit : null,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text('Report for duty', textAlign: TextAlign.center),
              ),
              SizedBox(width: 12),
              Icon(Icons.arrow_forward, size: 18),
            ],
          ),
        ),
      ),
      if (!compact) ...[
        const SizedBox(height: 10),
        const Text(
          'Continued employment subject to continued employment.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: muted),
        ),
      ],
    ],
  );

  Widget _form(bool compact) => PaperPanel(
    padding: compact ? 16 : 24,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!compact) ...[
          const Eyebrow('HR Form 001 · New hire'),
          const SizedBox(height: 10),
          Semantics(
            header: true,
            child: Text(
              'Let’s get you on file.',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Qualifications optional. Name required.',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 20),
        ],
        TextField(
          controller: name,
          maxLength: 30,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            labelText: 'Employee name',
            hintText: 'As it should appear on your badge',
            counterText: '',
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: const Text(
                'Aptitude allocation',
                style: TextStyle(fontFamily: display, fontSize: 19),
              ),
            ),
            Text(
              '${4 - remaining} of 4 assigned',
              style: const TextStyle(
                fontFamily: typed,
                color: rust,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Each skill starts at 2. Add 4 points; maximum 4 per skill.',
          style: TextStyle(fontFamily: typed, fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 8),
        for (final attribute in Attribute.values) ...[
          AttributeAllocationRow(
            attribute: attribute,
            value: attributes[attribute]!,
            canIncrease: remaining > 0 && attributes[attribute]! < 4,
            onIncrease: () => _allocate(attribute, 1),
            onDecrease: () => _allocate(attribute, -1),
          ),
          if (attribute != Attribute.grit) const Divider(height: 1),
        ],
        const SizedBox(height: 14),
        StickyNote(
          tilt: -.01,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Provisional classification'),
              const SizedBox(height: 5),
              Semantics(
                liveRegion: true,
                child: Text(
                  employeeClassification(attributes),
                  style: const TextStyle(
                    fontFamily: display,
                    fontSize: 20,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Based on your strongest skills. HR reserves the right to be impressed.',
                style: TextStyle(
                  fontFamily: prose,
                  fontStyle: FontStyle.italic,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        if (!compact) ...[const SizedBox(height: 20), _action(compact: false)],
      ],
    ),
  );

  Widget _mobileHeader() => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Eyebrow('Synergent Solutions · HR 001'),
            const SizedBox(height: 8),
            Semantics(
              header: true,
              child: Text(
                'Your first day.\nLet’s make it official.',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Qualifications optional. Name required.',
              style: TextStyle(fontSize: 12, height: 1.4, color: muted),
            ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      Container(
        width: 76,
        height: 98,
        padding: const EdgeInsets.all(4),
        transform: Matrix4.rotationZ(.04),
        decoration: const BoxDecoration(color: cream, boxShadow: paperShadow),
        child: EmployeePortrait(
          npc: 'marlene',
          expression: ready
              ? EmployeeExpression.amused
              : EmployeeExpression.neutral,
        ),
      ),
    ],
  );

  Widget _desktopIntro() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Eyebrow('Synergent Solutions · Personnel division'),
      const SizedBox(height: 18),
      Semantics(
        header: true,
        child: Text(
          'Your first day.\nYour first dungeon.',
          style: Theme.of(context).textTheme.displaySmall,
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'No dragons. Just middle management.',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 10),
      const Text(
        'Your onboarding packet is suspiciously optimistic. Prepare your '
        'transferable skills for a career in navigating the unnecessary.',
        style: TextStyle(fontSize: 15, height: 1.6, color: muted),
      ),
      const SizedBox(height: 22),
      Taped(
        tilt: -.008,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: cream, boxShadow: paperShadow),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: OfficeScene(
              scene: 'reception',
              cast: const ['marlene'],
              sign: 'YOUR POTENTIAL.\nOUR PAPERWORK.',
              expression: ready
                  ? EmployeeExpression.amused
                  : EmployeeExpression.neutral,
            ),
          ),
        ),
      ),
      const SizedBox(height: 20),
      EmployeeBadge(
        name: name.text,
        classification: employeeClassification(attributes),
        status: ready ? FilingStatus.ready : FilingStatus.pending,
        statusLabel: ready ? 'Ready for filing' : 'Application in progress',
      ),
      const SizedBox(height: 16),
      const Text(
        'Monday to Wednesday. Four coworkers, and Keith.\nNo timers. Your choices are saved.',
        style: TextStyle(fontSize: 12, height: 1.6, color: muted),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 850;
      final form = _form(compact);
      final contents = compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _mobileHeader(),
                const SizedBox(height: 16),
                IntakeRouting(hasName: hasName, allocated: remaining == 0),
                const SizedBox(height: 14),
                form,
                const SizedBox(height: 16),
                const Text(
                  'Monday to Wednesday. Four coworkers, and Keith. Your choices are saved.',
                  style: TextStyle(fontSize: 12, height: 1.5, color: muted),
                ),
                const SizedBox(height: 12),
                RubberStamp(
                  ready ? 'Ready for filing' : 'Application in progress',
                  status: ready ? FilingStatus.ready : FilingStatus.pending,
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: _desktopIntro()),
                const SizedBox(width: 40),
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IntakeRouting(
                        hasName: hasName,
                        allocated: remaining == 0,
                      ),
                      const SizedBox(height: 16),
                      form,
                    ],
                  ),
                ),
              ],
            );
      return Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                compact ? 16 : 40,
                compact ? 18 : 32,
                compact ? 16 : 40,
                24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: contents,
                ),
              ),
            ),
          ),
          if (compact)
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: paper,
                boxShadow: [
                  BoxShadow(color: Color(0x4D1B140C), offset: Offset(0, -2)),
                ],
              ),
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: _action(compact: true),
              ),
            ),
        ],
      );
    },
  );
}

class AttributeAllocationRow extends StatelessWidget {
  const AttributeAllocationRow({
    super.key,
    required this.attribute,
    required this.value,
    required this.canIncrease,
    required this.onIncrease,
    required this.onDecrease,
  });
  final Attribute attribute;
  final int value;
  final bool canIncrease;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 120);
    final description = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ExcludeSemantics(
          child: Icon(attributeIcon(attribute), size: 20, color: ink),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                attribute.label,
                style: const TextStyle(
                  fontFamily: typed,
                  fontSize: 15,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                attribute.description,
                style: const TextStyle(
                  fontFamily: prose,
                  fontStyle: FontStyle.italic,
                  fontSize: 13,
                  height: 1.35,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _AllocationButton(
          label: 'Decrease ${attribute.label}',
          icon: Icons.remove,
          onPressed: value > 2 ? onDecrease : null,
        ),
        Semantics(
          label: '${attribute.label} allocation',
          value: '$value out of 4',
          liveRegion: true,
          child: ExcludeSemantics(
            child: AnimatedContainer(
              duration: duration,
              width:
                  MediaQuery.textScalerOf(context).scale(18).clamp(20, 72) + 12,
              constraints: const BoxConstraints(minHeight: 36),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: value > 2 ? manila : cream,
                border: Border.all(color: value > 2 ? ink : muted, width: 1.5),
              ),
              child: Text(
                '$value',
                style: const TextStyle(
                  fontFamily: typed,
                  fontSize: 19,
                  height: 1.6,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
          ),
        ),
        _AllocationButton(
          label: 'Increase ${attribute.label}',
          icon: Icons.add,
          onPressed: canIncrease ? onIncrease : null,
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 300 &&
              MediaQuery.textScalerOf(context).scale(14) > 18;
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                description,
                const SizedBox(height: 4),
                Align(alignment: Alignment.centerRight, child: controls),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: description),
              const SizedBox(width: 6),
              controls,
            ],
          );
        },
      ),
    );
  }
}

class _AllocationButton extends StatelessWidget {
  const _AllocationButton({
    required this.label,
    required this.icon,
    this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    style: IconButton.styleFrom(
      foregroundColor: ink,
      disabledForegroundColor: muted,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.all(12),
    ),
    icon: Icon(icon, size: 20),
  );
}
