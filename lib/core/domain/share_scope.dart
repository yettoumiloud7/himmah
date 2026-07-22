/// Who may see a shareable entity (Database Architecture §2.4; System
/// Architecture §2.9). Hive typeId: `HiveTypeIds.shareScope`.
///
/// Lives in `core/domain` because goals **and** habits share it and neither
/// base feature may import the other (System Architecture §2.4 DAG). A
/// **high-stakes sync field**: concurrent changes are surfaced to the user,
/// never silently merged (Database Architecture §2.9.3).
///
/// Named `ShareScope` (not `Visibility`) to avoid colliding with Flutter's
/// `Visibility` widget in presentation-layer and test imports.
enum ShareScope {
  /// Owner only — the default; invariant: `sharedWith` is empty.
  private,

  /// Visible read-only to the uids in the entity's `sharedWith` list.
  shared,
}
