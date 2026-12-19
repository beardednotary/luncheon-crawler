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

  static GameState decode(String source, Story story) {
    final json = jsonDecode(source) as Json;
    if (json['version'] != 1 || json['story'] != story.id) {
      throw const FormatException(
        'This save belongs to a different story version.',
      );
    }
    final state = GameState(
      storyId: json['story'] as String,
      name: json['name'] as String,
      encounterId: json['encounter'] as String,
      attributes: (json['attributes'] as Json).map(
        (key, value) => MapEntry(Attribute.values.byName(key), value as int),
      ),
      energy: json['energy'] as int,
      reputation: json['reputation'] as int,
      trust: Map<String, int>.from(json['trust'] as Map),
      flags: Set<String>.from(json['flags'] as List),
      history: (json['history'] as List)
          .map((d) => Decision.fromJson(d as Json))
          .toList(),
      awaitingContinue: json['awaiting_continue'] as bool,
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
        (awaitingContinue && (history.isEmpty || complete))) {
      throw const FormatException('Save state is invalid.');
    }
    var expected = story.start;
    for (final decision in history) {
      if (decision.encounterId != expected ||
          decision.attributeValue < 1 ||
          decision.attributeValue > 10) {
        throw const FormatException('Invalid decision history.');
      }
      final choice = decision.choice(story);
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
  }

  String encode() => jsonEncode({
    'version': 1,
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
  });
}
