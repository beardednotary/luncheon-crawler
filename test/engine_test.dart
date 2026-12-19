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
    expect(choice.available(state.flags, state.trust), isFalse);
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
  });

  test('resolved encounters cannot pay out twice', () {
    final state = engine.resolve(start(), 'wait_patiently');
    expect(() => engine.resolve(state, 'wait_patiently'), throwsStateError);
    expect(() => engine.advance(start()), throwsStateError);
    expect(() => engine.resolve(start(), 'not_a_choice'), throwsArgumentError);
  });

  test(
    'all 19 starting builds reach every Monday and Tuesday ending validly',
    () {
      var builds = 0;
      var mondays = 0;
      var tuesdays = 0;
      // Tuesday only depends on what Monday left behind, so each distinct
      // Monday ending is walked through Tuesday once.
      final mondayEnds = <String, GameState>{};
      void walk(GameState state, {required bool monday}) {
        expect(
          GameState.decode(state.encode(), story).encode(),
          state.encode(),
        );
        if (state.dayComplete) {
          expect(state.history.length, 3);
          expect(state.flags, contains('supplies_authorized'));
          mondays++;
          final key = [
            state.attributes.values.join(),
            (state.flags.toList()..sort()).join(','),
            state.trust.values.join(','),
          ].join('|');
          mondayEnds[key] ??= state;
          return;
        }
        if (state.complete) {
          expect(state.history.length, 7);
          expect(state.flags, contains('fern_saved'));
          // The report must describe what actually happened to Keith's call.
          final last = state.history.last;
          if (last.choiceId == 'credit_marlene') {
            final report = story.days[2]!.report;
            final lines = [
              report.note(state.flags, state.trust),
              for (final fact in report.facts)
                fact.value(state.flags, state.trust),
            ].join(' ');
            final didNot = last.succeeded ? 'in writing' : 'recorded call';
            expect(lines, isNot(contains(didNot)));
          }
          tuesdays++;
          return;
        }
        for (final choice in story.encounters[state.encounterId]!.choices) {
          if (!choice.available(state.flags, state.trust)) continue;
          for (final roll
              in choice.resolution == Resolution.dice ? [1, 20] : [1]) {
            final resolved = engine.resolve(state, choice.id, forcedRoll: roll);
            final restored = GameState.decode(resolved.encode(), story);
            expect(restored.pending!.roll, resolved.pending!.roll);
            walk(engine.advance(restored), monday: monday);
          }
        }
      }

      for (var w = 2; w <= 4; w++) {
        for (var c = 2; c <= 4; c++) {
          for (var s = 2; s <= 4; s++) {
            for (var g = 2; g <= 4; g++) {
              if (w + c + s + g != 12) continue;
              builds++;
              walk(
                GameState.start(story, 'Tester', {
                  Attribute.wits: w,
                  Attribute.charm: c,
                  Attribute.composure: s,
                  Attribute.grit: g,
                }),
                monday: true,
              );
            }
          }
        }
      }
      expect(builds, 19);
      expect(mondays, 2052);
      for (final end in mondayEnds.values) {
        walk(engine.beginDay(end), monday: false);
      }
      expect(tuesdays, greaterThan(mondayEnds.length * 50));
    },
  );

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
