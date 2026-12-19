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
    expect(state.complete, isTrue);
  });

  test('natural 1 and 20 have no automatic outcome', () {
    final json =
        jsonDecode(File('assets/story/monday.json').readAsStringSync()) as Json;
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
        jsonDecode(File('assets/story/monday.json').readAsStringSync()) as Json;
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

  test('next story day restores energy while preserving relationships', () {
    final json =
        jsonDecode(File('assets/story/monday.json').readAsStringSync()) as Json;
    (json['encounters'] as List)[1]['day'] = 2;
    final custom = Story.decode(jsonEncode(json));
    final checks = GameEngine(custom);
    final before = checks
        .resolve(
          GameState.start(custom, 'Alex', balanced()),
          'compliment_procedure',
        )
        .copyWith(energy: 0);
    final after = checks.advance(before);
    expect(after.energy, 10);
    expect(after.trust['marlene'], 1);
    expect(after.flags, contains('marlene_favor'));
  });

  test('resolved encounters cannot pay out twice', () {
    final state = engine.resolve(start(), 'wait_patiently');
    expect(() => engine.resolve(state, 'wait_patiently'), throwsStateError);
    expect(() => engine.advance(start()), throwsStateError);
    expect(() => engine.resolve(start(), 'not_a_choice'), throwsArgumentError);
  });

  test(
    'all 19 starting builds and all Monday branches reach a valid report',
    () {
      var builds = 0;
      var completions = 0;
      void walk(GameState state) {
        expect(
          GameState.decode(state.encode(), story).encode(),
          state.encode(),
        );
        if (state.complete) {
          expect(state.history.length, 3);
          expect(state.flags, contains('supplies_authorized'));
          completions++;
          return;
        }
        for (final choice in story.encounters[state.encounterId]!.choices) {
          for (final roll
              in choice.resolution == Resolution.dice ? [1, 20] : [1]) {
            final resolved = engine.resolve(state, choice.id, forcedRoll: roll);
            final restored = GameState.decode(resolved.encode(), story);
            expect(restored.pending!.roll, resolved.pending!.roll);
            walk(engine.advance(restored));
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
              );
            }
          }
        }
      }
      expect(builds, 19);
      expect(completions, 2052);
    },
  );

  test('invalid narrative references and cycles fail before play', () {
    for (final target in ['missing', 'mon_01']) {
      final json =
          jsonDecode(File('assets/story/monday.json').readAsStringSync())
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
