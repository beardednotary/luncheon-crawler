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

/// How one coworker in the picture takes an outcome. A good result for the
/// player is not always a good result for everyone in the room.
enum Reaction { neutral, amused, skeptical, dismayed }

/// Everyone the player can earn trust with, in the order they are met.
const npcNames = {
  'marlene': 'Marlene',
  'gary': 'Gary',
  'judy': 'Judy',
  'priya': 'Priya',
  'keith': 'Keith',
};

typedef Json = Map<String, dynamic>;

/// The rooms a scene can be set in, each with the props the camera can cut
/// to. The art draws every one of them; a test holds it to that.
const sceneProps = <String, Set<String>>{
  'reception': {'visitor_log', 'nameplate', 'awards'},
  'it': {'monitor', 'box'},
  'accounting': {'drawers', 'pen_mug', 'trays', 'photos'},
  'strategy': {'door_note', 'chart'},
  'whiteboard': {},
  'conference': {'napkins', 'screen'},
  'conference_call': {'screen'},
};

/// Small pictures of the building, seen in passing between encounters.
const vignettes = {'copier', 'break_room', 'employee_of_month', 'org_chart'};

/// How the camera frames a scene.
enum Framing {
  /// The usual mid shot: the room and whoever is in it.
  standard,

  /// The whole room, for meetings and big moments.
  wide,

  /// A reaction close-up on one person in the picture.
  close,

  /// A cut to one prop, for a discovery.
  insert,
}

/// A camera direction: [framing], and who or what it is on.
class Shot {
  const Shot(this.framing, [this.subject]);

  /// Reads `standard`, `wide`, `close:<coworker>` or `insert:<prop>`.
  factory Shot.parse(String source) {
    final [name, ...rest] = source.split(':');
    final framing = Framing.values.asNameMap()[name];
    final subject = rest.isEmpty ? null : rest.join(':');
    final needsSubject = framing == Framing.close || framing == Framing.insert;
    if (framing == null || needsSubject != (subject != null)) {
      throw FormatException('Unknown shot: $source.');
    }
    return Shot(framing, subject);
  }

  final Framing framing;
  final String? subject;

  @override
  bool operator ==(Object other) =>
      other is Shot && other.framing == framing && other.subject == subject;

  @override
  int get hashCode => Object.hash(framing, subject);

  @override
  String toString() =>
      subject == null ? framing.name : '${framing.name}:$subject';
}

/// Something the player walks past on the way to an encounter: a picture
/// of the building, with a line of caption.
class Passing {
  Passing.fromJson(Json json)
    : scene = json['scene'] as String,
      caption = json['caption'] as String {
    if (!vignettes.contains(scene)) {
      throw FormatException('Unknown vignette: $scene.');
    }
  }
  final String scene;
  final String caption;
}

/// What a condition can see of the player: flags, trust and energy.
abstract interface class Standing {
  Set<String> get flags;
  Map<String, int> get trust;
  int get energy;
}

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
    _measureDays();
  }

  final _step = <String, int>{};
  final _length = <int, int>{};

  /// Where [encounter] falls in its day, counting from 1, and how many
  /// encounters every path through that day has.
  ({int step, int of}) progress(Encounter encounter) =>
      (step: _step[encounter.id]! + 1, of: _length[encounter.day]!);

  /// A day may branch, but every route through it must be the same length,
  /// so "Encounter 3 of 5" means the same thing whichever way the player went.
  void _measureDays() {
    final entries = <int, Set<String>>{
      encounters[start]!.day: {start},
    };
    for (final encounter in encounters.values) {
      for (final choice in encounter.choices) {
        for (final outcome in [choice.success, ?choice.failure]) {
          final next = encounters[outcome.next];
          if (next != null && next.day > encounter.day) {
            (entries[next.day] ??= {}).add(next.id);
          }
        }
      }
    }
    for (final MapEntry(key: day, value: ids) in entries.entries) {
      if (ids.length != 1) {
        throw FormatException('Day $day must start at one encounter.');
      }
      final queue = [ids.single];
      _step[ids.single] = 0;
      while (queue.isNotEmpty) {
        final id = queue.removeAt(0);
        final depth = _step[id]!;
        for (final choice in encounters[id]!.choices) {
          for (final outcome in [choice.success, ?choice.failure]) {
            final next = encounters[outcome.next];
            if (next == null || next.day != day) {
              if (_length.putIfAbsent(day, () => depth + 1) != depth + 1) {
                throw FormatException(
                  'Routes through day $day differ in length.',
                );
              }
              continue;
            }
            final known = _step.putIfAbsent(next.id, () {
              queue.add(next.id);
              return depth + 1;
            });
            if (known != depth + 1) {
              throw FormatException(
                '${next.id} is reached at different steps.',
              );
            }
          }
        }
      }
    }
    if (_step.length != encounters.length) {
      throw const FormatException('Every day needs an entry encounter.');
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

  String note(Standing standing) =>
      notes.where((n) => n.when.matches(standing)).firstOrNull?.text ??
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

  String value(Standing standing) =>
      cases.where((c) => c.when.matches(standing)).firstOrNull?.text ??
      otherwise;
}

class Condition {
  Condition.fromJson(Json json)
    : flag = json['flag'] as String?,
      npc = json['npc'] as String?,
      trust = json['trust_at_least'] as int?,
      energy = json['energy_at_least'] as int? {
    if ((flag == null && npc == null && energy == null) ||
        ((npc == null) != (trust == null)) ||
        (npc != null && !npcNames.containsKey(npc)) ||
        (energy != null && (energy! < 1 || energy! > 10))) {
      throw const FormatException('Invalid story condition.');
    }
  }
  final String? flag;
  final String? npc;
  final int? trust;

  /// Some things take more out of you than others.
  final int? energy;
  bool matches(Standing s) =>
      (flag == null || s.flags.contains(flag)) &&
      (npc == null || (s.trust[npc] ?? 0) >= trust!) &&
      (energy == null || s.energy >= energy!);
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
      note = json['note'] as String,
      shot = json['shot'] == null ? null : Shot.parse(json['shot'] as String),
      reactions = Map.unmodifiable({
        for (final MapEntry(:key, :value)
            in (json['reactions'] as Json? ?? {}).entries)
          key:
              Reaction.values.asNameMap()[value] ??
              (throw FormatException('Unknown reaction: $value')),
      }) {
    if (reactions.keys.any((id) => !npcNames.containsKey(id))) {
      throw const FormatException('Reaction from an unknown coworker.');
    }
    if (shot case Shot(
      :final framing,
    ) when framing != Framing.close && framing != Framing.insert) {
      throw FormatException('An outcome cuts to close or insert, not $shot.');
    }
  }
  final String title;
  final String text;
  final String next;
  final Effects effects;
  final String record;
  final String note;

  /// Where the camera cuts when this happens: a reaction close-up or a prop.
  /// The encounter checks that the person or prop is in the picture.
  final Shot? shot;

  /// Who in the picture reacts how, when it isn't simply pleased on a
  /// success and doubtful on a failure.
  final Map<String, Reaction> reactions;
}

class Choice {
  Choice.fromJson(Json json)
    : id = json['id'] as String,
      text = json['text'] as String,
      hint = json['hint'] as String,
      attribute = json['attribute'] == null
          ? null
          : Attribute.values.byName(json['attribute'] as String),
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
        (failure == null || threshold <= 0 || attribute == null)) {
      throw FormatException('Missing failure, threshold or skill for $id.');
    }
    if ((requires == null) != (locked == null)) {
      throw FormatException('$id needs both requires and locked, or neither.');
    }
  }
  final String id;
  final String text;
  final String hint;

  /// The skill a check uses. A guaranteed choice may have none: it is simply
  /// a decision, with no right answer to roll for.
  final Attribute? attribute;
  final Resolution resolution;
  final int threshold;

  /// Only someone who has earned it may take this choice. Others see it,
  /// with [locked] explaining why, so they know the path exists.
  final Condition? requires;
  final String? locked;
  final List<Modifier> modifiers;

  bool available(Standing standing) => requires?.matches(standing) ?? true;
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
      cast = List.unmodifiable(
        List<String>.from(json['cast'] as List? ?? [json['npc']]),
      ),
      role = json['role'] as String,
      arrival = json['arrival'] as String?,
      scene = json['scene'] as String,
      shot = json['shot'] == null ? null : Shot.parse(json['shot'] as String),
      passing = json['passing'] == null
          ? null
          : Passing.fromJson(json['passing'] as Json),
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
        cast.any((id) => !npcNames.containsKey(id)) ||
        choices.isEmpty ||
        choices.map((c) => c.id).toSet().length != choices.length) {
      throw FormatException('Invalid encounter $id.');
    }
    final props = sceneProps[scene];
    if (props == null) throw FormatException('Unknown scene $scene in $id.');
    if (shot case Shot(
      :final framing,
    ) when framing != Framing.standard && framing != Framing.wide) {
      throw FormatException('$id opens on a standard or wide shot.');
    }
    for (final choice in choices) {
      for (final outcome in [choice.success, ?choice.failure]) {
        final cut = outcome.shot;
        if (cut == null) continue;
        final ok = cut.framing == Framing.close
            ? cast.contains(cut.subject)
            : props.contains(cut.subject);
        if (!ok) {
          throw FormatException('${choice.id} cuts to $cut, not in the room.');
        }
      }
    }
  }
  final String id;
  final int day;
  final String time;
  final String title;

  /// Who is speaking: the memo is from them.
  final String npc;

  /// Who is in the picture. Usually just [npc]; a meeting has several, and a
  /// close-up of a whiteboard has nobody.
  final List<String> cast;
  final String role;

  /// The Continue button that leads here, when "On to" the speaker won't do:
  /// the same person again, or a whole room.
  final String? arrival;
  final String scene;

  /// How the scene is framed while the player decides. Left out, meetings
  /// and close-ups get the whole room, and everything else a mid shot.
  final Shot? shot;

  /// What the player walks past on the way here, shown before they arrive.
  final Passing? passing;

  /// The framing this encounter opens on.
  Framing get framing =>
      shot?.framing ??
      (scene.startsWith('conference') || scene == 'whiteboard'
          ? Framing.wide
          : Framing.standard);
  final String quest;
  final String sign;
  final List<String> paragraphs;
  final String dialogue;
  final String closing;
  final List<Passage> variants;
  final List<Choice> choices;
}
