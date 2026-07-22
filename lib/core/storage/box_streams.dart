/// Watch helpers turning Hive boxes into snapshot streams — the plumbing
/// behind every repository `watch*` method (ADR-010: Hive serves the UI).
///
/// Each call returns a fresh single-subscription stream (repositories
/// create one per watcher; Hive's underlying `box.watch()` is broadcast).
library;

import 'package:hive_ce/hive.dart';


/// Emits the box's full value list now and after every change.
Stream<List<T>> watchBoxValues<T>(Box<T> box) async* {
  yield box.values.toList(growable: false);
  await for (final _ in box.watch()) {
    yield box.values.toList(growable: false);
  }
}

/// Emits the lazy box's full value list now and after every change.
/// Values are read on demand (memory-flat history law, Database
/// Architecture §2.7).
Stream<List<T>> watchLazyBoxValues<T>(LazyBox<T> box) async* {
  yield await readAllLazy(box);
  await for (final _ in box.watch()) {
    yield await readAllLazy(box);
  }
}

/// One-shot full read of a lazy box.
Future<List<T>> readAllLazy<T>(LazyBox<T> box) async {
  final values = <T>[];
  for (final key in box.keys) {
    final value = await box.get(key);
    if (value != null) {
      values.add(value);
    }
  }
  return values;
}
