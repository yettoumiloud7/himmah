import 'package:uuid/uuid.dart';

/// Generates entity identifiers (Database Architecture §2.2).
///
/// Injected (via Riverpod, ADR-009) into whatever creates entities, so tests
/// can substitute deterministic ids and the generation strategy stays
/// swappable behind one seam.
// ignore: one_member_abstracts — a deliberate single-capability seam for DI.
abstract interface class IdGenerator {
  /// Returns a new globally-unique identifier.
  String newId();
}

/// The production [IdGenerator]: **UUID v7** — time-ordered, 128-bit,
/// generated on-device so creation works fully offline (ADR-010).
///
/// The embedded millisecond timestamp gives ids chronological ordering for
/// free (sync-queue ordering, Hive key iteration) while per-user sharding
/// neutralizes Firestore hotspot concerns (Database Architecture §2.2).
final class UuidV7IdGenerator implements IdGenerator {
  /// Creates the generator. Safe to share; [Uuid] is stateless here.
  const UuidV7IdGenerator([this._uuid = const Uuid()]);

  final Uuid _uuid;

  @override
  String newId() => _uuid.v7();
}
