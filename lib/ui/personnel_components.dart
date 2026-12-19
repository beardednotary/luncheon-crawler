import 'package:flutter/material.dart';

import '../game/story.dart';
import 'theme.dart';

/// Shared vocabulary for documents, badges and filing states. Color always
/// accompanies a written status and an icon rather than carrying meaning alone.
enum FilingStatus { pending, ready, filed }

extension FilingStatusStyle on FilingStatus {
  Color get color => this == FilingStatus.pending ? rust : ink;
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

class RubberStamp extends StatelessWidget {
  const RubberStamp(
    this.label, {
    super.key,
    this.status = FilingStatus.pending,
  });
  final String label;
  final FilingStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      border: Border.all(color: status.color, width: 1.5),
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        border: Border.all(color: status.color, width: .5),
      ),
      child: Text(
        label.toUpperCase(),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: status.color,
          fontSize: 11,
          height: 1.25,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    ),
  );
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
            color: status.color,
            fontSize: 12,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

class PersonnelRecord extends StatelessWidget {
  const PersonnelRecord({
    super.key,
    required this.reference,
    required this.title,
    required this.child,
    this.status,
    this.padding = 20,
  });
  final String reference;
  final String title;
  final Widget child;
  final Widget? status;
  final double padding;

  @override
  Widget build(BuildContext context) => PaperPanel(
    padding: padding,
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
          child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: sage,
      border: Border.all(color: rule),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 34,
                height: 42,
                color: cream,
                alignment: Alignment.center,
                child: const Icon(Icons.badge_outlined, size: 24),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Eyebrow('Personnel · 001'),
                  const SizedBox(height: 4),
                  Text(
                    name.trim().isEmpty ? 'New employee' : name.trim(),
                    style: const TextStyle(
                      fontSize: 17,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          classification,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        BureaucraticStatus(statusLabel, status: status),
      ],
    ),
  );
}

/// Document routing, not a career XP meter. Each mark reflects a real form state.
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
    spacing: 16,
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
            child: Container(
              padding: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: step.done ? ink : rule, width: 2),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    step.done ? Icons.check : Icons.horizontal_rule,
                    size: 14,
                    color: step.done ? ink : muted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    step.label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
