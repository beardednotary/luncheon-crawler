import 'package:flutter/material.dart';

import '../game/story.dart';
import 'stationery.dart';
import 'theme.dart';

/// Shared vocabulary for documents, badges and filing states. Color always
/// accompanies a written status and an icon rather than carrying meaning alone.
enum FilingStatus { pending, ready, filed }

extension FilingStatusStyle on FilingStatus {
  Color get color => this == FilingStatus.pending ? rust : forest;
  IconData get icon => switch (this) {
    FilingStatus.pending => Icons.pending_actions_outlined,
    FilingStatus.ready => Icons.task_alt,
    FilingStatus.filed => Icons.inventory_2_outlined,
  };
}

IconData attributeIcon(Attribute attribute) => switch (attribute) {
  Attribute.wits => Icons.manage_search_outlined,
  Attribute.charm => Icons.forum_outlined,
  Attribute.composure => Icons.balance_outlined,
  Attribute.grit => Icons.assignment_turned_in_outlined,
};

/// A description of the selected attributes, never an extra gameplay bonus.
String employeeClassification(Map<Attribute, int> attributes) {
  final highest = attributes.values.reduce((a, b) => a > b ? a : b);
  final strengths = attributes.entries.where((entry) => entry.value == highest);
  if (highest == 2) return 'Pending assessment';
  if (strengths.length == 4) return 'Generalist';
  if (strengths.length > 1) return 'Cross-functional hire';
  return switch (strengths.single.key) {
    Attribute.wits => 'Process analyst',
    Attribute.charm => 'Office diplomat',
    Attribute.composure => 'Crisis liaison',
    Attribute.grit => 'Procedural survivor',
  };
}

/// A rubber stamp: double border, typed capitals, ink that never quite
/// lands evenly, and never perfectly straight.
class RubberStamp extends StatelessWidget {
  const RubberStamp(
    this.label, {
    super.key,
    this.status = FilingStatus.pending,
    this.tilt = -.05,
    this.size = 13,
  });
  final String label;
  final FilingStatus status;
  final double tilt;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = status.color.withValues(alpha: .88);
    return Transform.rotate(
      angle: tilt,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 2.4),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 1),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: typed,
              color: color,
              fontSize: size,
              height: 1.2,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class BureaucraticStatus extends StatelessWidget {
  const BureaucraticStatus(this.label, {super.key, required this.status});
  final String label;
  final FilingStatus status;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(child: Icon(status.icon, size: 16, color: status.color)),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          label,
          style: TextStyle(
            fontFamily: typed,
            color: status.color,
            fontSize: 13,
            height: 1.35,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

/// One entry in the personnel file, on an index card.
class PersonnelRecord extends StatelessWidget {
  const PersonnelRecord({
    super.key,
    required this.reference,
    required this.title,
    required this.child,
    this.status,
    this.padding = 20,
    this.tilt = 0,
  });
  final String reference;
  final String title;
  final Widget child;
  final Widget? status;
  final double padding;
  final double tilt;

  @override
  Widget build(BuildContext context) => IndexCard(
    tilt: tilt,
    child: Padding(
      padding: EdgeInsets.fromLTRB(padding, padding, padding, padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [Eyebrow(reference), ?status],
          ),
          const SizedBox(height: 10),
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}

/// The laminated ID badge, clipped to a lanyard.
class EmployeeBadge extends StatelessWidget {
  const EmployeeBadge({
    super.key,
    required this.name,
    required this.classification,
    this.status = FilingStatus.pending,
    this.statusLabel = 'Provisional',
  });
  final String name;
  final String classification;
  final FilingStatus status;
  final String statusLabel;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      // The lanyard clip.
      ExcludeSemantics(
        child: Container(
          width: 34,
          height: 12,
          decoration: BoxDecoration(
            color: const Color(0xFF9CA29A),
            borderRadius: BorderRadius.circular(3),
            boxShadow: paperShadow,
          ),
        ),
      ),
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: cream,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0x33FFFFFF), width: 3),
          boxShadow: paperShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              color: forest,
              padding: const EdgeInsets.fromLTRB(12, 7, 12, 6),
              child: const Text(
                'SYNERGENT SOLUTIONS',
                style: TextStyle(
                  fontFamily: typed,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  letterSpacing: 1.6,
                  color: cream,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 42,
                      height: 52,
                      color: manila,
                      alignment: Alignment.center,
                      child: const Icon(Icons.person, size: 34, color: muted),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Eyebrow('Employee no. 001'),
                        const SizedBox(height: 2),
                        Text(
                          name.trim().isEmpty ? 'New employee' : name.trim(),
                          style: const TextStyle(
                            fontFamily: display,
                            fontSize: 20,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          classification,
                          style: const TextStyle(
                            fontFamily: typed,
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: rule)),
              ),
              child: BureaucraticStatus(statusLabel, status: status),
            ),
          ],
        ),
      ),
    ],
  );
}

/// A routing slip. Each box is ticked by a real form state, not progress XP.
class IntakeRouting extends StatelessWidget {
  const IntakeRouting({
    super.key,
    required this.hasName,
    required this.allocated,
  });
  final bool hasName;
  final bool allocated;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 18,
    runSpacing: 8,
    children: [
      for (final step in [
        (label: '01 Identity', done: hasName),
        (label: '02 Aptitude', done: allocated),
        (label: '03 Clearance', done: hasName && allocated),
      ])
        Semantics(
          label: '${step.label}, ${step.done ? 'complete' : 'pending'}',
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cream,
                    border: Border.all(color: ink, width: 1.4),
                  ),
                  child: step.done
                      ? const Text(
                          'X',
                          style: TextStyle(
                            fontFamily: typed,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            height: 1,
                            color: forest,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 7),
                Text(
                  step.label,
                  style: const TextStyle(
                    fontFamily: typed,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
