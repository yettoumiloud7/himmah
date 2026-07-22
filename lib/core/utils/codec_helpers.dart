/// Decode helpers for values that survive Hive/Firestore round-trips as
/// `List<dynamic>` of `Map<dynamic, dynamic>` — shared by every feature's
/// DTO layer (kept in core so features never import each other's data
/// code; System Architecture §2.4).
library;

/// Normalizes a decoded list-of-maps back to `List<Map<String, dynamic>>`.
List<Map<String, dynamic>> mapList(List<dynamic>? raw) => raw == null
    ? const []
    : raw
        .map((dynamic e) => Map<String, dynamic>.from(e as Map))
        .toList(growable: false);

/// Normalizes a decoded string list.
List<String> stringList(List<dynamic>? raw) => raw == null
    ? const []
    : raw.map((dynamic e) => e as String).toList(growable: false);
