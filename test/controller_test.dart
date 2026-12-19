import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:luncheon_crawler/game/controller.dart';
import 'package:luncheon_crawler/game/engine.dart';

import 'support.dart';

void main() {
  final story = loadStory();
  late MemoryStore store;
  late GameController controller;
  var rolls = 0;
  setUp(() async {
    store = MemoryStore();
    rolls = 0;
    controller = GameController(
      GameEngine(
        story,
        rollD20: () {
          rolls++;
          return 8;
        },
      ),
      store,
    );
    await controller.load();
  });
  tearDown(() => controller.dispose());

  test(
    'reload preserves result before Continue without rerolling or applying effects twice',
    () async {
      await controller.start('Alex', balanced());
      await controller.choose('compliment_procedure');
      await controller.advance();
      await controller.choose('gary_expertise');
      final saved = controller.state!.encode();
      final reopened = GameController(controller.engine, store);
      addTearDown(reopened.dispose);
      await reopened.load();
      expect(reopened.state!.encode(), saved);
      expect(reopened.state!.pending!.roll, 8);
      await reopened.choose('gary_expertise');
      expect(rolls, 1);
      expect(reopened.state!.encode(), saved);
      await reopened.advance();
      expect(reopened.state!.encounterId, 'mon_03');
      expect(reopened.state!.trust['gary'], 1);
    },
  );

  test('double taps during a write resolve once', () async {
    await controller.start('Alex', balanced());
    store.pendingWrite = Completer<void>();
    final first = controller.choose('wait_patiently');
    await controller.choose('temporary_badge');
    expect(controller.busy, isTrue);
    expect(controller.state!.history.length, 1);
    expect(controller.state!.energy, 8);
    store.pendingWrite!.complete();
    await first;
    expect(controller.canAct, isTrue);
  });

  test(
    'write failure blocks progression and retry writes the same roll',
    () async {
      await controller.start('Alex', balanced());
      await controller.choose('wait_patiently');
      await controller.advance();
      store.failWrites = true;
      await controller.choose('circular_dependency');
      final unsaved = controller.state!.encode();
      expect(controller.saveError, isNotNull);
      expect(controller.canAct, isFalse);
      await controller.advance();
      await controller.choose('gary_expertise');
      expect(controller.state!.encode(), unsaved);
      store.failWrites = false;
      await controller.retrySave();
      expect(store.source, unsaved);
      expect(rolls, 1);
      expect(controller.canAct, isTrue);
    },
  );

  test('corrupt save is preserved until an explicit reset', () async {
    store.source = '{not valid';
    await controller.load();
    expect(controller.loadError, isNotNull);
    await controller.start('Alex', balanced());
    expect(store.source, '{not valid');
    expect(store.writes, 0);
    await controller.reset();
    expect(store.source, isNull);
    expect(controller.loadError, isNull);
  });

  test('failed reset keeps current progress intact', () async {
    await controller.start('Alex', balanced());
    final original = store.source;
    store.failClear = true;
    await controller.reset();
    expect(controller.state, isNotNull);
    expect(store.source, original);
    expect(controller.saveError, isNotNull);
  });

  test('read failure does not masquerade as a new career', () async {
    store.failReads = true;
    await controller.load();
    expect(controller.loadError, isNotNull);
    expect(controller.canAct, isFalse);
    store.failReads = false;
    await controller.load();
    expect(controller.loadError, isNull);
    expect(controller.canAct, isTrue);
  });
}
