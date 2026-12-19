import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luncheon_crawler/game/story.dart';
import 'package:luncheon_crawler/ui/office_scene.dart';

import 'support.dart';

void main() {
  const scene = Rect.fromLTWH(0, 0, 600, 293);

  test('nobody wears the same colour two days running', () {
    for (final npc in npcNames.keys) {
      final week = [for (var day = 1; day <= 5; day++) outfit(npc, day)];
      expect(week.toSet().length, 5, reason: '$npc repeats within a week');
      expect(outfit(npc, 6), outfit(npc, 1), reason: '$npc cycles weekly');
    }
  });

  test('every prop the story can cut to is drawn and described', () {
    for (final MapEntry(key: room, value: props) in sceneProps.entries) {
      for (final prop in props) {
        expect(drawsProp(room, prop), isTrue, reason: '$room has no $prop');
        expect(
          describeShot(room, '', Shot(Framing.insert, prop)),
          isNot('Close-up: $prop'),
        );
      }
    }
    for (final v in vignettes) {
      expect(vignetteFrame(v), isNotNull, reason: 'no picture of $v');
      expect(describeVignette(v), isNot(describeVignette('')));
    }
  });

  test('the usual shot is about a fifth shorter than the whole room', () {
    final mid = cameraView('it', const ['gary'], Framing.standard);
    final wide = cameraView('it', const ['gary'], Framing.wide);
    expect(wide, scene);
    final shorter = 1 - (wide.width / wide.height) / (mid.width / mid.height);
    expect(shorter, inInclusiveRange(.18, .22));
  });

  test('every authored cut moves in on its subject, in the same shape', () {
    final story = loadStory();
    var cuts = 0;
    for (final encounter in story.encounters.values) {
      final frame = cameraView(
        encounter.scene,
        encounter.cast,
        encounter.framing,
      );
      for (final choice in encounter.choices) {
        for (final outcome in [choice.success, ?choice.failure]) {
          final shot = outcome.shot;
          if (shot == null) continue;
          cuts++;
          final view = cameraView(
            encounter.scene,
            encounter.cast,
            encounter.framing,
            shot,
          );
          final where = '${choice.id} → $shot';
          expect(view.width, lessThan(frame.width * .7), reason: where);
          expect(
            view.width / view.height,
            closeTo(frame.width / frame.height, .01),
            reason: where,
          );
          expect(scene.intersect(view), view, reason: '$where leaves the room');
        }
      }
    }
    expect(cuts, greaterThan(10));
  });
}
