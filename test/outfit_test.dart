import 'package:flutter_test/flutter_test.dart';
import 'package:luncheon_crawler/game/story.dart';
import 'package:luncheon_crawler/ui/office_scene.dart';

void main() {
  test('nobody wears the same colour two days running', () {
    for (final npc in npcNames.keys) {
      final week = [for (var day = 1; day <= 5; day++) outfit(npc, day)];
      expect(week.toSet().length, 5, reason: '$npc repeats within a week');
      expect(outfit(npc, 6), outfit(npc, 1), reason: '$npc cycles weekly');
    }
  });
}
