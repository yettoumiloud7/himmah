/// Application-level dependency wiring (ADR-009: Riverpod is the DI
/// container). `main()` opens the per-user Hive stores and binds the
/// leaf providers via `ProviderScope(overrides:)`; everything else
/// derives from them, so tests can override any single seam.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import 'package:himmah/core/domain/domain_clock.dart';
import 'package:himmah/core/sync/sync_operation.dart';
import 'package:himmah/core/sync/sync_queue.dart';
import 'package:himmah/core/utils/id_generator.dart';
import 'package:himmah/features/goals/data/models/goal_dto.dart';
import 'package:himmah/features/goals/data/models/goal_log_dto.dart';
import 'package:himmah/features/goals/data/repositories/goal_log_repository_impl.dart';
import 'package:himmah/features/goals/data/repositories/goal_repository_impl.dart';
import 'package:himmah/features/goals/domain/repositories/goal_log_repository.dart';
import 'package:himmah/features/goals/domain/repositories/goal_repository.dart';


/// The signed-in user's id. Milestone 1 runs fully offline under the
/// fixed local identity; Milestone 4 (Auth) overrides this with the
/// Firebase uid at sign-in.
final currentUidProvider = Provider<String>(
  (_) => throw UnimplementedError('bound in main()'),
);

/// The user's goals box — opened in `main()` before `runApp`.
final goalBoxProvider = Provider<Box<GoalDto>>(
  (_) => throw UnimplementedError('bound in main()'),
);

/// The user's goal-log history box — opened in `main()`. A LazyBox:
/// history grows without bound, so values load on demand (Database
/// Architecture §2.7, memory-flat law).
final goalLogBoxProvider = Provider<LazyBox<GoalLogDto>>(
  (_) => throw UnimplementedError('bound in main()'),
);

/// The user's offline sync-queue box — opened in `main()`.
final syncQueueBoxProvider = Provider<Box<SyncOperation>>(
  (_) => throw UnimplementedError('bound in main()'),
);

/// The offline delta queue (Database Architecture §2.9.2).
final syncQueueProvider = Provider<SyncQueue>(
  (ref) => SyncQueue(ref.watch(syncQueueBoxProvider)),
);

/// UUIDv7 identity source (Database Architecture §2.2).
final idGeneratorProvider = Provider<IdGenerator>(
  (_) => const UuidV7IdGenerator(),
);

/// The domain's time port — domain logic never calls `DateTime.now()`.
final domainClockProvider = Provider<DomainClock>(
  (_) => const SystemDomainClock(),
);

/// The goal-log repository over the user's real local stores.
final goalLogRepositoryProvider = Provider<GoalLogRepository>(
  (ref) => GoalLogRepositoryImpl(
    box: ref.watch(goalLogBoxProvider),
    syncQueue: ref.watch(syncQueueProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  ),
);

/// The goals repository over the user's real local stores.
final goalRepositoryProvider = Provider<GoalRepository>(
  (ref) => GoalRepositoryImpl(
    box: ref.watch(goalBoxProvider),
    syncQueue: ref.watch(syncQueueProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  ),
);
