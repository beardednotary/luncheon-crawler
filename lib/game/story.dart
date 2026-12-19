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
  Story({
    required this.id,
    required this.start,
    required this.encounters,
    required this.days,
    this.replaces = const {},
  }) {
    if (encounters.isEmpty || !encounters.containsKey(start)) {
      throw const FormatException('Missing opening encounter.');
    }
    for (final encounter in encounters.values) {
      if (!days.containsKey(encounter.day)) {
        throw FormatException('No day ${encounter.day} for ${encounter.id}.');
      }
    }
    final visited = <String>{};
    void visit(String id, Set<String> path) {
      if (id == 'report') return;
      if (path.contains(id)) throw FormatException('Story cycle at $id.');
      final scene = encounters[id];
      if (scene == null) throw FormatException('Unknown destination: $id.');
      if (visited.contains(id)) return;
      for (final choice in scene.choices) {
        for (final outcome in [choice.success, ?choice.failure]) {
          final next = encounters[outcome.next];
          // Days only run forward; a day ends before the next one starts.
          if (next != null && next.day < scene.day) {
            throw FormatException('${choice.id} goes back to day ${next.day}.');
          }
          visit(outcome.next, {...path, id});
        }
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
    final days = <int, StoryDay>{};
    for (final value in json['days'] as List) {
      final day = StoryDay.fromJson(value as Json);
      if (days.containsKey(day.day)) {
        throw FormatException('Duplicate day: ${day.day}.');
      }
      days[day.day] = day;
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
      days: Map.unmodifiable(days),
      replaces: Set.unmodifiable(
        List<String>.from(json['replaces'] as List? ?? []),
      ),
    );
  }

  final String id;
  final String start;
  final Map<String, Encounter> encounters;
  final Map<int, StoryDay> days;

  /// Earlier story IDs whose saves can be migrated into this story.
  final Set<String> replaces;

  /// The day's encounters, in authored order.
  List<Encounter> encountersOn(int day) =>
      encounters.values.where((e) => e.day == day).toList();
}

/// A story day: its name, and the report filed when it ends.
class StoryDay {
  StoryDay.fromJson(Json json)
    : day = json['day'] as int,
      name = json['name'] as String,
      theme = json['theme'] as String,
      report = DayReport.fromJson(json['report'] as Json),
      invitation = json['invitation'] == null
          ? null
          : CalendarInvite.fromJson(json['invitation'] as Json),
      teaser = json['teaser'] as String?;
  final int day;
  final String name;
  final String theme;
  final DayReport report;

  /// Tomorrow's trouble, arriving in the inbox at the end of this day.
  final CalendarInvite? invitation;

  /// Shown when this is the last day written so far.
  final String? teaser;
}

/// A calendar invitation that previews the next day, filed with a report.
class CalendarInvite {
  CalendarInvite.fromJson(Json json)
    : label = json['label'] as String,
      title = json['title'] as String,
      weekday = json['weekday'] as String,
      time = json['time'] as String,
      location = json['location'] as String,
      organizer = json['organizer'] as String,
      attendance = json['attendance'] as String,
      agenda = json['agenda'] as String,
      footnote = json['footnote'] as String?,
      stamp = json['stamp'] as String? {
    if (_time.firstMatch(time) == null) {
      throw FormatException('Invitation time must read like 9:00–9:30 AM.');
    }
  }
  static final _time = RegExp(
    r'^(\d{1,2}:\d{2})(?: ([AP]M))?–\d{1,2}:\d{2} ([AP]M)$',
  );

  /// "New calendar invitation", "Updated invitation" and the like.
  final String label;
  final String title;
  final String weekday;

  /// A range such as "12:00–1:00 PM".
  final String time;
  final String location;
  final String organizer;
  final String attendance;
  final String agenda;
  final String? footnote;

  /// An optional stamp across the invitation, such as "Accepted on your behalf".
  final String? stamp;

  /// The start of [time] and its AM or PM, for the tear-off calendar page.
  (String, String) get start {
    final match = _time.firstMatch(time)!;
    return (match[1]!, match[2] ?? match[3]!);
  }
}

class DayReport {
  DayReport.fromJson(Json json)
    : eyebrow = json['eyebrow'] as String,
      title = json['title'] as String,
      subtitle = json['subtitle'] as String,
      facts = List.unmodifiable(
        (json['facts'] as List).map((f) => ReportFact.fromJson(f as Json)),
      ),
      notes = List.unmodifiable(
        (json['notes'] as List).map((n) => Passage.fromJson(n as Json)),
      ),
      otherwiseNote = json['otherwise_note'] as String,
      stamp = json['stamp'] as String;
  final String eyebrow;
  final String title;
  final String subtitle;
  final List<ReportFact> facts;

  /// The supervisor's note: the first that matches, else [otherwiseNote].
  final List<Passage> notes;
  final String otherwiseNote;
  final String stamp;

  String note(Set<String> flags, Map<String, int> trust) =>
      notes.where((n) => n.when.matches(flags, trust)).firstOrNull?.text ??
      otherwiseNote;
}

/// One line of a day report, such as "Badge: Consultant. Allegedly."
class ReportFact {
  ReportFact.fromJson(Json json)
    : label = json['label'] as String,
      cases = List.unmodifiable(
        (json['cases'] as List).map((c) => Passage.fromJson(c as Json)),
      ),
      otherwise = json['otherwise'] as String;
  final String label;
  final List<Passage> cases;
  final String otherwise;

  String value(Set<String> flags, Map<String, int> trust) =>
      cases.where((c) => c.when.matches(flags, trust)).firstOrNull?.text ??
      otherwise;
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
      requires = json['requires'] == null
          ? null
          : Condition.fromJson(json['requires'] as Json),
      locked = json['locked'] as String?,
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
    if ((requires == null) != (locked == null)) {
      throw FormatException('$id needs both requires and locked, or neither.');
    }
  }
  final String id;
  final String text;
  final String hint;
  final Attribute attribute;
  final Resolution resolution;
  final int threshold;

  /// Only someone who has earned it may take this choice. Others see it,
  /// with [locked] explaining why, so they know the path exists.
  final Condition? requires;
  final String? locked;
  final List<Modifier> modifiers;

  bool available(Set<String> flags, Map<String, int> trust) =>
      requires?.matches(flags, trust) ?? true;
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
