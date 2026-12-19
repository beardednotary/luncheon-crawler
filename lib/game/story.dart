import 'dart:convert';

enum Attribute {
  wits('Wits', 'Find the loophole.'),
  charm('Charm', 'Win over the gatekeeper.'),
  composure('Composure', 'Keep a straight face.'),
  grit('Grit', 'Outlast the paperwork.');

  const Attribute(this.label, this.description);
  final String label;
  final String description;
}

enum Resolution { automatic, statGate, dice }

const npcNames = {'marlene': 'Marlene', 'gary': 'Gary', 'judy': 'Judy'};

typedef Json = Map<String, dynamic>;

/// Content is parsed once, before any player state is loaded or modified.
class Story {
  Story({required this.id, required this.start, required this.encounters}) {
    if (encounters.isEmpty || !encounters.containsKey(start)) {
      throw const FormatException('Missing opening encounter.');
    }
    final visited = <String>{};
    void visit(String id, Set<String> path) {
      if (id == 'report') return;
      if (path.contains(id)) throw FormatException('Story cycle at $id.');
      final scene = encounters[id];
      if (scene == null) throw FormatException('Unknown destination: $id.');
      if (visited.contains(id)) return;
      for (final choice in scene.choices) {
        visit(choice.success.next, {...path, id});
        if (choice.failure != null) visit(choice.failure!.next, {...path, id});
      }
      visited.add(id);
    }

    visit(start, {});
    if (visited.length != encounters.length) {
      throw const FormatException('Story contains unreachable encounters.');
    }
  }

  factory Story.decode(String source) {
    final json = jsonDecode(source) as Json;
    if (json['version'] != 1) {
      throw const FormatException('Unknown story version.');
    }
    final encounters = <String, Encounter>{};
    for (final value in json['encounters'] as List) {
      final encounter = Encounter.fromJson(value as Json);
      if (encounters.containsKey(encounter.id)) {
        throw FormatException('Duplicate encounter: ${encounter.id}.');
      }
      encounters[encounter.id] = encounter;
    }
    return Story(
      id: json['id'] as String,
      start: json['start'] as String,
      encounters: Map.unmodifiable(encounters),
    );
  }

  final String id;
  final String start;
  final Map<String, Encounter> encounters;
}

class Condition {
  Condition.fromJson(Json json)
    : flag = json['flag'] as String?,
      npc = json['npc'] as String?,
      trust = json['trust_at_least'] as int? {
    if ((flag == null && npc == null) ||
        ((npc == null) != (trust == null)) ||
        (npc != null && !npcNames.containsKey(npc))) {
      throw const FormatException('Invalid story condition.');
    }
  }
  final String? flag;
  final String? npc;
  final int? trust;
  bool matches(Set<String> flags, Map<String, int> relationships) =>
      (flag == null || flags.contains(flag)) &&
      (npc == null || (relationships[npc] ?? 0) >= trust!);
}

class Passage {
  Passage.fromJson(Json json)
    : when = Condition.fromJson(json['when'] as Json),
      text = json['text'] as String;
  final Condition when;
  final String text;
}

class Modifier {
  Modifier.fromJson(Json json)
    : when = Condition.fromJson(json['when'] as Json),
      amount = json['amount'] as int,
      reason = json['reason'] as String;
  final Condition when;
  final int amount;
  final String reason;
}

class Effects {
  Effects.fromJson(Json json)
    : energy = json['energy'] as int? ?? 0,
      reputation = json['reputation'] as int? ?? 0,
      trust = Map.unmodifiable(
        Map<String, int>.from(json['trust'] as Map? ?? {}),
      ),
      flags = Set.unmodifiable(
        List<String>.from(json['flags'] as List? ?? []),
      ) {
    if (trust.keys.any((id) => !npcNames.containsKey(id))) {
      throw const FormatException('Unknown NPC in effects.');
    }
  }
  final int energy;
  final int reputation;
  final Map<String, int> trust;
  final Set<String> flags;
}

class Outcome {
  Outcome.fromJson(Json json)
    : title = json['title'] as String,
      text = json['text'] as String,
      next = json['next'] as String,
      effects = Effects.fromJson(json['effects'] as Json),
      record = json['record'] as String,
      note = json['note'] as String;
  final String title;
  final String text;
  final String next;
  final Effects effects;
  final String record;
  final String note;
}

class Choice {
  Choice.fromJson(Json json)
    : id = json['id'] as String,
      text = json['text'] as String,
      hint = json['hint'] as String,
      attribute = Attribute.values.byName(json['attribute'] as String),
      resolution = switch (json['resolution']) {
        'automatic' => Resolution.automatic,
        'stat_gate' => Resolution.statGate,
        'dice' => Resolution.dice,
        _ => throw const FormatException('Unknown resolution type.'),
      },
      threshold = json['threshold'] as int? ?? 0,
      modifiers = List.unmodifiable(
        (json['modifiers'] as List? ?? []).map(
          (m) => Modifier.fromJson(m as Json),
        ),
      ),
      success = Outcome.fromJson(json['success'] as Json),
      failure = json['failure'] == null
          ? null
          : Outcome.fromJson(json['failure'] as Json) {
    if (resolution != Resolution.automatic &&
        (failure == null || threshold <= 0)) {
      throw FormatException('Missing failure or threshold for $id.');
    }
  }
  final String id;
  final String text;
  final String hint;
  final Attribute attribute;
  final Resolution resolution;
  final int threshold;
  final List<Modifier> modifiers;
  final Outcome success;
  final Outcome? failure;
}

class Encounter {
  Encounter.fromJson(Json json)
    : id = json['id'] as String,
      day = json['day'] as int,
      time = json['time'] as String,
      title = json['title'] as String,
      npc = json['npc'] as String,
      role = json['role'] as String,
      scene = json['scene'] as String,
      quest = json['quest'] as String,
      sign = json['sign'] as String,
      paragraphs = List.unmodifiable(
        List<String>.from(json['paragraphs'] as List),
      ),
      dialogue = json['dialogue'] as String,
      closing = json['closing'] as String,
      variants = List.unmodifiable(
        (json['variants'] as List? ?? []).map(
          (p) => Passage.fromJson(p as Json),
        ),
      ),
      choices = List.unmodifiable(
        (json['choices'] as List).map((c) => Choice.fromJson(c as Json)),
      ) {
    if (!npcNames.containsKey(npc) ||
        choices.isEmpty ||
        choices.map((c) => c.id).toSet().length != choices.length) {
      throw FormatException('Invalid encounter $id.');
    }
  }
  final String id;
  final int day;
  final String time;
  final String title;
  final String npc;
  final String role;
  final String scene;
  final String quest;
  final String sign;
  final List<String> paragraphs;
  final String dialogue;
  final String closing;
  final List<Passage> variants;
  final List<Choice> choices;
}
