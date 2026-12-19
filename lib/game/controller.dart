import 'package:flutter/foundation.dart';

import 'engine.dart';
import 'save_store.dart';
import 'state.dart';
import 'story.dart';

class GameController extends ChangeNotifier {
  GameController(this.engine, this.store);
  final GameEngine engine;
  final SaveStore store;
  GameState? state;
  bool loading = true;
  bool busy = false;
  String? loadError;
  String? saveError;
  int? nextRoll;
  bool get canAct =>
      !loading && !busy && loadError == null && saveError == null;

  Future<void> load() async {
    if (busy) return;
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      state = await loadSave(store, engine.story);
    } catch (_) {
      loadError =
          'Your personnel file could not be opened. Retry, or explicitly '
          'start over. Your stored file has not been changed.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> start(String name, Map<Attribute, int> attributes) async {
    if (!canAct || state != null) return;
    state = GameState.start(engine.story, name, attributes);
    await _persist();
  }

  Future<void> choose(String id) async {
    if (!canAct ||
        state == null ||
        state!.awaitingContinue ||
        state!.complete ||
        state!.dayComplete) {
      return;
    }
    final choice = engine.story.encounters[state!.encounterId]!.choices
        .firstWhere((choice) => choice.id == id);
    if (!choice.available(state!.flags, state!.trust)) return;
    state = engine.resolve(state!, id, forcedRoll: nextRoll);
    if (choice.resolution == Resolution.dice) nextRoll = null;
    await _persist();
  }

  Future<void> advance() async {
    if (!canAct || state?.awaitingContinue != true) return;
    state = engine.advance(state!);
    await _persist();
  }

  Future<void> beginDay() async {
    if (!canAct || state?.dayComplete != true) return;
    state = engine.beginDay(state!);
    await _persist();
  }

  Future<void> retrySave() async {
    if (busy || state == null) return;
    await _persist();
  }

  Future<void> _persist() async {
    busy = true;
    saveError = null;
    notifyListeners();
    try {
      await store.write(state!.encode());
    } catch (_) {
      // Keep the result in memory and block further actions. Retrying writes
      // this exact snapshot; it never calls the resolver or rolls again.
      saveError =
          'Progress could not be saved. Keep the app open and retry; '
          'your current result will stay the same.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> reset() async {
    if (busy) return;
    busy = true;
    notifyListeners();
    try {
      await store.clear();
      state = null;
      nextRoll = null;
      loadError = null;
      saveError = null;
    } catch (_) {
      if (loadError != null) {
        loadError = 'The stored file could not be removed. Please retry.';
      } else {
        saveError = 'The file could not be removed. Your career is still here.';
      }
    } finally {
      loading = false;
      busy = false;
      notifyListeners();
    }
  }

  Future<void> debugResources({int? energy, int? reputation}) async {
    if (!kDebugMode || !canAct || state == null) return;
    state = state!.copyWith(
      energy: energy?.clamp(0, 10),
      reputation: reputation?.clamp(0, 100),
    );
    await _persist();
  }

  void debugRoll(int? value) {
    if (!kDebugMode || !canAct) return;
    nextRoll = value;
    notifyListeners();
  }
}
