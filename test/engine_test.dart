import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luncheon_crawler/game/engine.dart';
import 'package:luncheon_crawler/game/state.dart';
import 'package:luncheon_crawler/game/story.dart';

import 'support.dart';

void main() {
  final story = loadStory();
  final engine = GameEngine(story, rollD20: () => 10);
  GameState start() => GameState.start(story, 'Alex', balanced());

  test('character creation enforces the complete four-point budget', () {
    expect(start().energy, 10);
    expect(start().reputation, 50);
    expect(() => GameState.start(story, ' ', balanced()), throwsArgumentError);
    expect(
      () => GameState.start(story, 'Alex', {
        for (final a in Attribute.values) a: 2,
      }),
      throwsArgumentError,
    );
    expect(
      () => GameState.start(story, 'Alex', {
        ...balanced(),
        Attribute.wits: 5,
        Attribute.charm: 1,
      }),
      throwsArgumentError,
    );
  });

  test(
    'employee names count visible characters consistently with the name field',
    () {
      final name = List.filled(30, '👩🏽‍💼').join();
      final state = GameState.start(story, '  $name  ', balanced());
      expect(state.name, name);
      expect(GameState.decode(state.encode(), story).name, name);
      expect(
        () => GameState.start(story, '${name}X', balanced()),
        throwsArgumentError,
      );
    },
  );

  test('stat gate never rolls, and its failure still advances', () {
    final noDice = GameEngine(
      story,
      rollD20: () => throw StateError('Unexpected roll'),
    );
    final good = noDice.resolve(start(), 'temporary_badge');
    expect(good.pending!.succeeded, isTrue);
    expect(good.flags, contains('temp_badge'));
    final lowWits = GameState.start(story, 'Alex', {
      Attribute.wits: 2,
      Attribute.charm: 4,
      Attribute.composure: 3,
      Attribute.grit: 3,
    });
    final failed = noDice.resolve(lowWits, 'temporary_badge');
    expect(failed.pending!.succeeded, isFalse);
    expect(noDice.advance(failed).encounterId, 'mon_02');
    expect(failed.energy, 8);
  });

  test('three earlier flags mechanically change later checks', () {
    var state = engine.advance(engine.resolve(start(), 'temporary_badge'));
    var resolved = engine.resolve(state, 'circular_dependency', forcedRoll: 7);
    expect(resolved.pending!.total, 12);
    expect(resolved.pending!.succeeded, isTrue);
    expect(resolved.pending!.reasons.single, contains('Consultant'));
    state = engine.advance(resolved);
    resolved = engine.resolve(state, 'find_form', forcedRoll: 8);
    expect(resolved.pending!.total, 12); // Working computer +1.
    expect(resolved.pending!.succeeded, isTrue);

    state = engine.advance(engine.resolve(start(), 'compliment_procedure'));
    resolved = engine.resolve(state, 'gary_expertise', forcedRoll: 8);
    expect(resolved.pending!.total, 12); // Reception called ahead +1.
    expect(resolved.trust['gary'], 1);
    expect(resolved.flags, contains('gary_favor_owed'));
  });

  test('depleted energy penalizes checks without disabling any choices', () {
    var state = start().copyWith(energy: 0);
    state = engine.resolve(state, 'temporary_badge');
    expect(state.pending!.modifier, -2);
    expect(state.pending!.succeeded, isFalse);
    expect(state.energy, 0);
    state = engine.advance(state);
    state = engine.resolve(state, 'paper_alternative', forcedRoll: 20);
    expect(state.pending!.succeeded, isTrue);
    state = engine.advance(state);
    state = engine.advance(
      engine.resolve(state, 'challenge_paperwork', forcedRoll: 1),
    );
    expect(state.dayComplete, isTrue);
  });

  test('natural 1 and 20 have no automatic outcome', () {
    final json =
        jsonDecode(File('assets/story/week_one.json').readAsStringSync())
            as Json;
    final choices = (json['encounters'] as List)[1]['choices'] as List;
    choices[0]['threshold'] = 30;
    choices[1]['threshold'] = 2;
    final custom = Story.decode(jsonEncode(json));
    final checks = GameEngine(custom);
    final state = checks.advance(
      checks.resolve(
        GameState.start(custom, 'Alex', balanced()),
        'wait_patiently',
      ),
    );
    expect(
      checks
          .resolve(state, 'circular_dependency', forcedRoll: 20)
          .pending!
          .succeeded,
      isFalse,
    );
    expect(
      checks.resolve(state, 'gary_expertise', forcedRoll: 1).pending!.succeeded,
      isTrue,
    );
    expect(
      () => checks.resolve(state, 'gary_expertise', forcedRoll: 21),
      throwsArgumentError,
    );
  });

  test('effects clamp energy, reputation and trust at their bounds', () {
    final json =
        jsonDecode(File('assets/story/week_one.json').readAsStringSync())
            as Json;
    final choice = (json['encounters'] as List)[0]['choices'][2];
    choice['success']['effects'] = {
      'energy': -100,
      'reputation': 100,
      'trust': {'gary': -100, 'judy': 100},
      'flags': ['test_flag'],
    };
    final custom = Story.decode(jsonEncode(json));
    final state = GameEngine(
      custom,
    ).resolve(GameState.start(custom, 'Alex', balanced()), 'wait_patiently');
    expect(state.energy, 0);
    expect(state.reputation, 100);
    expect(state.trust['gary'], -5);
    expect(state.trust['judy'], 5);
    expect(state.pending!.energyChange, -10);
    expect(state.pending!.reputationChange, 50);
  });

  GameState endMonday(GameState state, List<String> choices) {
    for (final id in choices) {
      state = engine.advance(engine.resolve(state, id, forcedRoll: 20));
    }
    return state;
  }

  test('a day ends on its report; starting the next restores energy only', () {
    final monday = endMonday(start(), [
      'compliment_procedure',
      'gary_expertise',
      'learn_procedure',
    ]).copyWith(energy: 3);
    expect(monday.dayComplete, isTrue);
    expect(monday.encounterId, 'tue_01');
    expect(
      () => engine.resolve(monday, 'ask_marlene'),
      throwsStateError,
      reason: 'Tuesday waits until the player starts it',
    );
    final restored = GameState.decode(monday.encode(), story);
    expect(restored.dayComplete, isTrue);
    final tuesday = engine.beginDay(restored);
    expect(tuesday.energy, 10);
    expect(tuesday.dayComplete, isFalse);
    expect(tuesday.trust, monday.trust);
    expect(tuesday.flags, monday.flags);
    expect(tuesday.reputation, monday.reputation);
    expect(() => engine.beginDay(tuesday), throwsStateError);
  });

  test('earned choices are locked to everyone else, in play and in saves', () {
    // Without Gary's favor or Judy's trust, Tuesday's earned choices lock.
    var state = engine.beginDay(
      endMonday(start(), ['wait_patiently', 'paper_alternative', 'find_form']),
    );
    state = engine.advance(engine.resolve(state, 'nod_knowingly'));
    expect(() => engine.resolve(state, 'repay_favor'), throwsArgumentError);
    final choice = story.encounters['tue_02']!.choices.firstWhere(
      (c) => c.id == 'repay_favor',
    );
    expect(choice.available(state), isFalse);
    expect(choice.locked, isNotEmpty);

    // A save claiming the locked choice is rejected.
    final forged = jsonDecode(state.encode()) as Json;
    (forged['history'] as List).add({
      ...(jsonDecode(engine.resolve(state, 'open_closet').encode())
              as Json)['history']
          .last,
      'choice': 'repay_favor',
      'succeeded': true,
      'attribute_value': 3,
    });
    forged['awaiting_continue'] = true;
    expect(
      () => GameState.decode(jsonEncode(forged), story),
      throwsFormatException,
    );

    // Judy's ally from Monday may hear the whole story.
    var ally = engine.beginDay(
      endMonday(start(), [
        'compliment_procedure',
        'gary_expertise',
        'learn_procedure',
      ]),
    );
    ally = engine.advance(engine.resolve(ally, 'nod_knowingly'));
    ally = engine.advance(engine.resolve(ally, 'repay_favor'));
    expect(ally.flags, containsAll(['favor_repaid', 'knows_martin']));
    ally = engine.resolve(ally, 'whole_story');
    expect(ally.flags, containsAll(['knows_fern', 'judy_confidant']));
    expect(GameState.decode(ally.encode(), story).encode(), ally.encode());
  });

  test('a finished Monday-only save becomes a Monday report', () {
    final done = endMonday(start(), [
      'temporary_badge',
      'circular_dependency',
      'find_form',
    ]);
    final legacy = jsonDecode(done.encode()) as Json
      ..['version'] = 1
      ..['story'] = 'monday_v1'
      ..['encounter'] = 'report'
      ..remove('day_complete');
    final migrated = GameState.decode(jsonEncode(legacy), story);
    expect(migrated.storyId, story.id);
    expect(migrated.encounterId, 'tue_01');
    expect(migrated.dayComplete, isTrue);
    expect(migrated.energy, done.energy);
    expect(jsonDecode(migrated.encode())['version'], GameState.saveVersion);

    // An unfinished Monday-only save keeps its place.
    final midway =
        jsonDecode(engine.resolve(start(), 'wait_patiently').encode()) as Json
          ..['version'] = 1
          ..['story'] = 'monday_v1'
          ..remove('day_complete');
    final resumed = GameState.decode(jsonEncode(midway), story);
    expect(resumed.awaitingContinue, isTrue);
    expect(resumed.dayComplete, isFalse);

    // Version 1 of an unrelated story is still refused.
    legacy['story'] = 'some_other_story';
    expect(
      () => GameState.decode(jsonEncode(legacy), story),
      throwsFormatException,
    );
  });

  test('a save that finished the last day written opens on the next day', () {
    // Before Wednesday was written, finishing Tuesday ended at `report`.
    var state = engine.beginDay(
      endMonday(start(), [
        'temporary_badge',
        'circular_dependency',
        'find_form',
      ]),
    );
    while (!state.dayComplete) {
      final choice = story.encounters[state.encounterId]!.choices.firstWhere(
        (c) => c.available(state),
      );
      state = engine.advance(engine.resolve(state, choice.id, forcedRoll: 20));
    }
    expect(state.encounterId, 'wed_01');
    final finishedTuesday = jsonDecode(state.encode()) as Json
      ..['encounter'] = 'report'
      ..['day_complete'] = false;
    final opened = GameState.decode(jsonEncode(finishedTuesday), story);
    expect(opened.encounterId, 'wed_01');
    expect(opened.dayComplete, isTrue);
    expect(opened.energy, state.energy);
    expect(opened.encode(), state.encode());
  });

  test('days run forward and locks need an explanation', () {
    Json fresh() =>
        jsonDecode(File('assets/story/week_one.json').readAsStringSync())
            as Json;
    final backwards = fresh();
    final tuesday = (backwards['encounters'] as List).firstWhere(
      (e) => e['id'] == 'tue_04',
    );
    tuesday['choices'][0]['success']['next'] = 'mon_03';
    expect(() => Story.decode(jsonEncode(backwards)), throwsFormatException);

    final unexplained = fresh();
    final gary = (unexplained['encounters'] as List).firstWhere(
      (e) => e['id'] == 'tue_02',
    );
    (gary['choices'] as List)
        .firstWhere((c) => c['id'] == 'repay_favor')
        .remove('locked');
    expect(() => Story.decode(jsonEncode(unexplained)), throwsFormatException);

    final undated = fresh();
    (undated['days'] as List).removeLast();
    expect(() => Story.decode(jsonEncode(undated)), throwsFormatException);

    // Reactions name a coworker and a face the art can draw.
    final volunteered = story.encounters['wed_05']!.choices
        .firstWhere((c) => c.id == 'hold_still')
        .success;
    expect(volunteered.reactions['gary'], Reaction.dismayed);
    for (final bad in [
      {'gary': 'ecstatic'},
      {'martin': 'amused'},
    ]) {
      final json = fresh();
      (json['encounters'] as List).firstWhere(
        (e) => e['id'] == 'wed_05',
      )['choices'][0]['success']['reactions'] = bad;
      expect(() => Story.decode(jsonEncode(json)), throwsFormatException);
    }
  });

  test('the camera only cuts to someone or something in the picture', () {
    Json fresh() =>
        jsonDecode(File('assets/story/week_one.json').readAsStringSync())
            as Json;
    Json encounter(Json json, String id) =>
        (json['encounters'] as List).firstWhere((e) => e['id'] == id) as Json;

    final judy = story.encounters['wed_03_judy']!;
    expect(
      judy.choices.firstWhere((c) => c.id == 'judy_signs').success.shot,
      const Shot(Framing.insert, 'pen_mug'),
    );
    expect(judy.framing, Framing.standard);
    expect(story.encounters['wed_04']!.framing, Framing.wide);
    expect(story.encounters['tue_03']!.passing?.scene, 'employee_of_month');

    for (final (id, shot) in [
      // Keith is not in Accounting.
      ('wed_03_judy', 'close:keith'),
      // Accounting has no visitor log.
      ('wed_03_judy', 'insert:visitor_log'),
      // An outcome cuts in; it does not cut back out.
      ('wed_03_judy', 'wide'),
      ('wed_03_judy', 'close'),
      ('wed_03_judy', 'pan:left'),
    ]) {
      final json = fresh();
      encounter(json, id)['choices'][0]['success']['shot'] = shot;
      expect(
        () => Story.decode(jsonEncode(json)),
        throwsFormatException,
        reason: shot,
      );
    }
    final opensClose = fresh();
    encounter(opensClose, 'mon_01')['shot'] = 'close:marlene';
    expect(() => Story.decode(jsonEncode(opensClose)), throwsFormatException);
    final unknownRoom = fresh();
    encounter(unknownRoom, 'mon_01')['scene'] = 'roof';
    expect(() => Story.decode(jsonEncode(unknownRoom)), throwsFormatException);
    final unknownSight = fresh();
    encounter(unknownSight, 'mon_02')['passing'] = {
      'scene': 'fire_drill',
      'caption': 'It was not a drill.',
    };
    expect(() => Story.decode(jsonEncode(unknownSight)), throwsFormatException);
  });

  test('resolved encounters cannot pay out twice', () {
    final state = engine.resolve(start(), 'wait_patiently');
    expect(() => engine.resolve(state, 'wait_patiently'), throwsStateError);
    expect(() => engine.advance(start()), throwsStateError);
    expect(() => engine.resolve(start(), 'not_a_choice'), throwsArgumentError);
  });

  test('every outcome is reachable, and every route through the week is '
      'valid for all 19 starting builds', () {
    // What can change what happens next: the encounter, skills, energy,
    // trust, and the flags that a requirement or modifier names. Flags that
    // only change wording are left out, so equivalent states are walked once.
    Set<String> mechanical(int fromDay) => {
      for (final e in story.encounters.values)
        if (e.day >= fromDay)
          for (final c in e.choices) ...[
            ?c.requires?.flag,
            for (final m in c.modifiers) ?m.when.flag,
          ],
    };
    // Trust above this behaves the same: no condition asks for more, even
    // after every loss of trust the story can still inflict.
    final conditions = [
      for (final e in story.encounters.values)
        for (final c in e.choices) ...[
          ?c.requires,
          for (final m in c.modifiers) m.when,
        ],
    ];
    final losses = [
      for (final e in story.encounters.values)
        for (final c in e.choices)
          for (final o in [c.success, ?c.failure])
            for (final v in o.effects.trust.values)
              if (v < 0) -v,
    ].fold(0, (a, b) => a + b);
    final cap =
        conditions.map((c) => c.trust ?? 0).fold(0, (a, b) => a > b ? a : b) +
        losses;
    String key(GameState s, Set<String> flags) => [
      s.attributes.values.join(),
      (s.flags.intersection(flags).toList()..sort()).join(','),
      s.trust.values.map((v) => v > cap ? cap : v).join(','),
    ].join('|');

    final all = {
      for (final e in story.encounters.values)
        for (final c in e.choices) ...[
          '${e.id}/${c.id}/true',
          if (c.failure != null) '${e.id}/${c.id}/false',
        ],
    };
    final reached = <String>{};
    var starts = <GameState>[
      for (var w = 2; w <= 4; w++)
        for (var c = 2; c <= 4; c++)
          for (var s = 2; s <= 4; s++)
            for (var g = 2; g <= 4; g++)
              if (w + c + s + g == 12)
                GameState.start(story, 'Tester', {
                  Attribute.wits: w,
                  Attribute.charm: c,
                  Attribute.composure: s,
                  Attribute.grit: g,
                }),
    ];
    expect(starts, hasLength(19));

    for (final day in story.days.keys.toList()..sort()) {
      final live = mechanical(day);
      final later = mechanical(day + 1);
      final seen = <String>{};
      final ends = <String, GameState>{};
      void walk(GameState state) {
        if (state.dayComplete || state.complete) {
          final today = state.history.where(
            (d) => story.encounters[d.encounterId]!.day == day,
          );
          expect(
            today.length,
            story.progress(story.encounters[today.first.encounterId]!).of,
          );
          // The report must describe what actually happened to Keith's call.
          final call = state.history
              .where((d) => d.choiceId == 'credit_marlene')
              .firstOrNull;
          if (call != null && day == 2) {
            final report = story.days[2]!.report;
            final lines = [
              report.note(state),
              for (final fact in report.facts) fact.value(state),
            ].join(' ');
            final didNot = call.succeeded ? 'in writing' : 'recorded call';
            expect(lines, isNot(contains(didNot)));
          }
          // However Wednesday ends, the supervisor has something specific
          // to say about it.
          if (day == 3) {
            final report = story.days[3]!.report;
            expect(report.note(state), isNot(report.otherwiseNote));
          }
          ends.putIfAbsent(key(state, later), () {
            // Each distinct ending is a durable save: loading it replays and
            // checks every decision on the route that led there.
            expect(
              GameState.decode(state.encode(), story).encode(),
              state.encode(),
            );
            return state;
          });
          return;
        }
        if (!seen.add(
          '${state.encounterId}|${state.energy}|${key(state, live)}',
        )) {
          return;
        }
        for (final choice in story.encounters[state.encounterId]!.choices) {
          if (!choice.available(state)) continue;
          for (final roll
              in choice.resolution == Resolution.dice ? [1, 20] : [1]) {
            var resolved = engine.resolve(state, choice.id, forcedRoll: roll);
            if (day == 1) {
              // A roll survives being saved before the player continues.
              final restored = GameState.decode(resolved.encode(), story);
              expect(restored.encode(), resolved.encode());
              resolved = restored;
            }
            final d = resolved.pending!;
            reached.add('${d.encounterId}/${d.choiceId}/${d.succeeded}');
            walk(engine.advance(resolved));
          }
        }
      }

      for (final state in starts) {
        walk(state.dayComplete ? engine.beginDay(state) : state);
      }
      expect(ends, isNotEmpty);
      starts = ends.values.toList();
    }
    expect(starts.every((s) => s.complete), isTrue);
    expect(all.difference(reached), isEmpty, reason: 'unreachable outcomes');
  });

  test('loading a save rebuilds its flags from its decisions', () {
    final monday = endMonday(start(), [
      'temporary_badge',
      'circular_dependency',
      'find_form',
    ]);
    final stale = jsonDecode(monday.encode()) as Json;
    stale['flags'] = [...stale['flags'] as List, 'credited_marlene'];
    final restored = GameState.decode(jsonEncode(stale), story);
    expect(restored.flags, monday.flags);
    expect(restored.flags, isNot(contains('credited_marlene')));
  });

  test('invalid narrative references and cycles fail before play', () {
    for (final target in ['missing', 'mon_01']) {
      final json =
          jsonDecode(File('assets/story/week_one.json').readAsStringSync())
              as Json;
      (json['encounters'] as List)[0]['choices'][0]['success']['next'] = target;
      expect(() => Story.decode(jsonEncode(json)), throwsFormatException);
    }
  });

  test('malformed and incompatible saves are rejected', () {
    expect(() => GameState.decode('{', story), throwsFormatException);
    final json = jsonDecode(start().encode()) as Json;
    json['version'] = 99;
    expect(
      () => GameState.decode(jsonEncode(json), story),
      throwsFormatException,
    );
    json['version'] = 1;
    json['energy'] = -1;
    expect(
      () => GameState.decode(jsonEncode(json), story),
      throwsFormatException,
    );
    json['energy'] = 10;
    json['encounter'] = 'report';
    expect(
      () => GameState.decode(jsonEncode(json), story),
      throwsFormatException,
    );
  });
}
