import 'package:shared_preferences/shared_preferences.dart';

import 'state.dart';
import 'story.dart';

abstract interface class SaveStore {
  Future<String?> read();
  Future<void> write(String source);
  Future<void> clear();
}

/// One versioned JSON snapshot includes the pending outcome and every die roll.
/// Prototype storage, scoped to this installation/browser origin.
class PreferencesSaveStore implements SaveStore {
  PreferencesSaveStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  static const key = 'luncheon_crawler.save.v1';
  final SharedPreferencesAsync _preferences;
  @override
  Future<String?> read() => _preferences.getString(key);
  @override
  Future<void> write(String source) => _preferences.setString(key, source);
  @override
  Future<void> clear() => _preferences.remove(key);
}

Future<GameState?> loadSave(SaveStore store, Story story) async {
  final source = await store.read();
  return source == null ? null : GameState.decode(source, story);
}
