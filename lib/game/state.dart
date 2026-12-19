import 'dart:convert';

import 'package:characters/characters.dart';

import 'story.dart';

/// A resolved choice is a durable event; continuing only changes the cursor.
class Decision {
  Decision({
    required this.encounterId,
    required this.choiceId,
    required this.succeeded,
    required this.attributeValue,
    required this.modifier,
    required this.reasons,
    required this.energyChange,
    required this.reputationChange,
    required this.trustChanges,
    this.roll,
  });

  factory Decision.fromJson(Json json) => Decision(
    encounterId: json['encounter'] as String,
    choiceId: json['choice'] as String,
    succeeded: json['succeeded'] as bool,
    attributeValue: json['attribute_value'] as int,
    modifier: json['modifier'] as int,
    reasons: List<String>.from(json['reasons'] as List),
    energyChange: json['energy_change'] as int,
    reputationChange: json['reputation_change'] as int,
    trustChanges: Map<String, int>.from(json['trust_changes'] as Map),
    roll: json['roll'] as int?,
  );

  final String encounterId;
  final String choiceId;
  final bool succeeded;
  final int? roll;
  final int attributeValue;
  final int modifier;
  final List<String> reasons;
  final int energyChange;
  final int reputationChange;
  final Map<String, int> trustChanges;
  int get total => (roll ?? 0) + attributeValue + modifier;

  Choice choice(Story story) => story.encounters[encounterId]!.choices
      .firstWhere((choice) => choice.id == choiceId);
  Outcome outcome(Story story) =>
      succeeded ? choice(story).success : choice(story).failure!;

  Json toJson() => {
    'encounter': encounterId,
    'choice': choiceId,
    'succeeded': succeeded,
    'roll': roll,
    'attribute_value': attributeValue,
    'modifier': modifier,
    'reasons': reasons,
    'energy_change': energyChange,
    'reputation_change': reputationChange,
    'trust_changes': trustChanges,
  };
}

class GameState {
  GameState({
    required this.storyId,
    required this.name,
    required this.encounterId,
    required Map<Attribute, int> attributes,
    this.energy = 10,
    this.reputation = 50,
    Map<String, int> trust = const {'marlene': 0, 'gary': 0, 'judy': 0},
    Set<String> flags = const {},
    List<Decision> history = const [],
    this.awaitingContinue = false,
    this.dayComplete = false,
  }) : attributes = Map.unmodifiable(attributes),
       trust = Map.unmodifiable(trust),
       flags = Set.unmodifiable(flags),
       history = List.unmodifiable(history);

  factory GameState.start(
    Story story,
    String name,
    Map<Attribute, int> attributes,
  ) {
    final cleanName = name.trim();
    if (cleanName.isEmpty ||
        cleanName.characters.length > 30 ||
        attributes.length != 4 ||
        Attribute.values.any((a) => !attributes.containsKey(a)) ||
        attributes.values.any((v) => v < 2 || v > 4) ||
        attributes.values.fold(0, (a, b) => a + b) != 12) {
      throw ArgumentError(
        'Enter a name and allocate four points (2–4 per attribute).',
      );
    }
    return GameState(
      storyId: story.id,
      name: cleanName,
      encounterId: story.start,
      attributes: attributes,
    );
  }

  static const saveVersion = 2;

  /// Reads a save. Version 1 saves came from the Monday-only story, whose
  /// final report was the end of the game; they are migrated so a finished
  /// Monday becomes a Monday report with Tuesday waiting behind it.
  static GameState decode(String source, Story story) {
    final json = jsonDecode(source) as Json;
    final version = json['version'];
    final legacy = version == 1 && story.replaces.contains(json['story']);
    if (!legacy && (version != saveVersion || json['story'] != story.id)) {
      throw const FormatException(
        'This save belongs to a different story version.',
      );
    }
    var encounterId = json['encounter'] as String;
    var dayComplete = json['day_complete'] as bool? ?? false;
    final history = (json['history'] as List)
        .map((d) => Decision.fromJson(d as Json))
        .toList();
    if (legacy && encounterId == 'report' && history.isNotEmpty) {
      final next = history.last.outcome(story).next;
      if (next != 'report') {
        encounterId = next;
        dayComplete = true;
      }
    }
    final state = GameState(
      storyId: story.id,
      name: json['name'] as String,
      encounterId: encounterId,
      attributes: (json['attributes'] as Json).map(
        (key, value) => MapEntry(Attribute.values.byName(key), value as int),
      ),
      energy: json['energy'] as int,
      reputation: json['reputation'] as int,
      trust: Map<String, int>.from(json['trust'] as Map),
      // Flags only come from outcomes, so rebuild them from the decisions:
      // a story fix to an outcome's flags then reaches existing saves.
      flags: {for (final d in history) ...d.outcome(story).effects.flags},
      history: history,
      awaitingContinue: json['awaiting_continue'] as bool,
      dayComplete: dayComplete,
    );
    state.validate(story);
    return state;
  }

  final String storyId;
  final String name;
  final String encounterId;
  final Map<Attribute, int> attributes;
  final int energy;
  final int reputation;
  final Map<String, int> trust;
  final Set<String> flags;
  final List<Decision> history;
  final bool awaitingContinue;

  /// A day has ended: its report shows until the player starts the next
  /// day, whose first encounter is already the cursor.
  final bool dayComplete;
  bool get complete => encounterId == 'report';
  bool get depleted => energy == 0;
  Decision? get pending => awaitingContinue ? history.last : null;

  GameState copyWith({
    String? encounterId,
    int? energy,
    int? reputation,
    Map<String, int>? trust,
    Set<String>? flags,
    List<Decision>? history,
    bool? awaitingContinue,
    bool? dayComplete,
  }) => GameState(
    storyId: storyId,
    name: name,
    attributes: attributes,
    encounterId: encounterId ?? this.encounterId,
    energy: energy ?? this.energy,
    reputation: reputation ?? this.reputation,
    trust: trust ?? this.trust,
    flags: flags ?? this.flags,
    history: history ?? this.history,
    awaitingContinue: awaitingContinue ?? this.awaitingContinue,
    dayComplete: dayComplete ?? this.dayComplete,
  );

  void validate(Story story) {
    if (storyId != story.id ||
        name.trim().isEmpty ||
        name.characters.length > 30 ||
        attributes.length != 4 ||
        attributes.values.any((v) => v < 1 || v > 10) ||
        energy < 0 ||
        energy > 10 ||
        reputation < 0 ||
        reputation > 100 ||
        trust.length != npcNames.length ||
        trust.keys.any((id) => !npcNames.containsKey(id)) ||
        trust.values.any((v) => v < -5 || v > 5) ||
        (!complete && !story.encounters.containsKey(encounterId)) ||
        (awaitingContinue && (history.isEmpty || complete)) ||
        (dayComplete && (awaitingContinue || complete || history.isEmpty))) {
      throw const FormatException('Save state is invalid.');
    }
    var expected = story.start;
    // Replay what each decision knew, so a locked choice can't be forged.
    final knownFlags = <String>{};
    final knownTrust = {for (final id in npcNames.keys) id: 0};
    for (final decision in history) {
      if (decision.encounterId != expected ||
          decision.attributeValue < 1 ||
          decision.attributeValue > 10) {
        throw const FormatException('Invalid decision history.');
      }
      final choice = decision.choice(story);
      if (!choice.available(knownFlags, knownTrust)) {
        throw const FormatException('Saved choice was not available.');
      }
      knownFlags.addAll(decision.outcome(story).effects.flags);
      for (final entry in decision.trustChanges.entries) {
        knownTrust[entry.key] = (knownTrust[entry.key] ?? 0) + entry.value;
      }
      if ((choice.resolution == Resolution.dice) != (decision.roll != null) ||
          (decision.roll != null &&
              (decision.roll! < 1 || decision.roll! > 20)) ||
          (choice.resolution == Resolution.automatic && !decision.succeeded) ||
          (choice.resolution != Resolution.automatic &&
              decision.succeeded != (decision.total >= choice.threshold))) {
        throw const FormatException('Invalid saved check.');
      }
      expected = decision.outcome(story).next;
    }
    if (encounterId !=
        (awaitingContinue ? history.last.encounterId : expected)) {
      throw const FormatException('Save cursor does not match history.');
    }
    // A day report only sits on a day boundary. After the player starts
    // the next day, the cursor is still on that boundary, without a report.
    final crossed =
        history.isNotEmpty &&
        !awaitingContinue &&
        !complete &&
        story.encounters[encounterId]!.day >
            story.encounters[history.last.encounterId]!.day;
    if (dayComplete && !crossed) {
      throw const FormatException('Save day does not match history.');
    }
  }

  String encode() => jsonEncode({
    'version': saveVersion,
    'story': storyId,
    'name': name,
    'encounter': encounterId,
    'attributes': attributes.map((key, value) => MapEntry(key.name, value)),
    'energy': energy,
    'reputation': reputation,
    'trust': trust,
    'flags': flags.toList()..sort(),
    'history': history.map((decision) => decision.toJson()).toList(),
    'awaiting_continue': awaitingContinue,
    'day_complete': dayComplete,
  });
}
