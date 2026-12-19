import 'dart:async';
import 'dart:io';

import 'package:luncheon_crawler/game/save_store.dart';
import 'package:luncheon_crawler/game/story.dart';

Story loadStory() =>
    Story.decode(File('assets/story/week_one.json').readAsStringSync());

Map<Attribute, int> balanced() => {for (final a in Attribute.values) a: 3};

class MemoryStore implements SaveStore {
  String? source;
  bool failWrites = false;
  bool failReads = false;
  bool failClear = false;
  int writes = 0;
  Completer<void>? pendingWrite;
  @override
  Future<String?> read() async {
    if (failReads) throw StateError('Disk unavailable');
    return source;
  }

  @override
  Future<void> write(String value) async {
    writes++;
    await pendingWrite?.future;
    if (failWrites) throw StateError('Disk full');
    source = value;
  }

  @override
  Future<void> clear() async {
    if (failClear) throw StateError('Read only');
    source = null;
  }
}
