/// Per-entity-type sync routing. Core defines the shape; **features**
/// construct and register configs (their `*_sync_bindings.dart`), so core
/// never imports feature code (System Architecture §2.4 dependency rule).
library;

/// Reads the local DTO JSON for an entity id (`null` when absent).
typedef ReadLocalJson = Future<Map<String, dynamic>?> Function(
  String entityId,
);

/// Writes DTO JSON into the local store.
typedef WriteLocalJson = Future<void> Function(
  String entityId,
  Map<String, dynamic> json,
);

/// Routing + apply closures for one entity type.
class SyncEntityConfig {
  /// Creates the config; built per signed-in user (uid is bound inside
  /// the path values/closures, Database Architecture D5).
  const SyncEntityConfig({
    required this.entityType,
    required this.documentPath,
    required this.readLocalJson,
    required this.writeLocalJson,
    this.collectionPath,
    this.highStakesFields = const {'deletedAt'},
  });

  /// One of `SyncEntityType`.
  final String entityType;

  /// Absolute collection path for checkpoint sweeps, or `null` when this
  /// type is not swept (V1: goal comments — pulled via M7 listeners; see
  /// close-out deferral table).
  final String? collectionPath;

  /// Builds the absolute document path; [parentId] for subcollections.
  final String Function(String entityId, String? parentId) documentPath;

  /// Fields whose concurrent modification must prompt, never silently
  /// merge (Database Architecture §2.9.3).
  final Set<String> highStakesFields;

  /// Local JSON reader.
  final ReadLocalJson readLocalJson;

  /// Local JSON writer.
  final WriteLocalJson writeLocalJson;
}

/// The engine's lookup table of registered entity types.
class SyncEntityRegistry {
  /// Creates the registry from feature-provided configs.
  SyncEntityRegistry(Iterable<SyncEntityConfig> configs)
      : _configs = {for (final c in configs) c.entityType: c};

  final Map<String, SyncEntityConfig> _configs;

  /// The config for [entityType]; throws [StateError] for unregistered
  /// types (a wiring bug, not a runtime condition).
  SyncEntityConfig configFor(String entityType) {
    final config = _configs[entityType];
    if (config == null) {
      throw StateError('no sync config registered for "$entityType"');
    }
    return config;
  }

  /// Configs eligible for checkpoint sweeps.
  Iterable<SyncEntityConfig> get sweepable =>
      _configs.values.where((c) => c.collectionPath != null);
}
