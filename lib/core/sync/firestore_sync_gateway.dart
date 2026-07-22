import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:himmah/core/error/exceptions.dart';
import 'package:himmah/core/sync/remote_sync_gateway.dart';

/// Production [RemoteSyncGateway] over Cloud Firestore — the **only file
/// in Himmah that imports `cloud_firestore`** (Database Architecture
/// §2.1.5; enforced by a CI grep). Unit tests use a fake gateway; this
/// class is exercised by emulator integration tests (Testing Strategy).
class FirestoreSyncGateway implements RemoteSyncGateway {
  /// Creates the gateway over a Firestore instance.
  FirestoreSyncGateway(this._firestore);

  final FirebaseFirestore _firestore;

  /// Envelope keys stored as native [Timestamp]s (queryable ordering).
  static const List<String> _instantKeys = [
    'createdAt',
    'clientUpdatedAt',
    'deletedAt',
  ];

  @override
  Future<void> setMerged({
    required String documentPath,
    required Map<String, dynamic> data,
  }) async {
    try {
      final payload = <String, dynamic>{
        for (final entry in data.entries)
          entry.key: _toNative(entry.key, entry.value),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await _firestore
          .doc(documentPath)
          .set(payload, SetOptions(merge: true));
    } on FirebaseException catch (error, stackTrace) {
      throw _map(error, stackTrace);
    }
  }

  @override
  Future<RemoteDocument?> fetchDocument(String documentPath) async {
    try {
      final snapshot = await _firestore.doc(documentPath).get();
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        return null;
      }
      return _toRemote(snapshot.id, data);
    } on FirebaseException catch (error, stackTrace) {
      throw _map(error, stackTrace);
    }
  }

  @override
  Future<List<RemoteDocument>> fetchUpdatedSince({
    required String collectionPath,
    String? sinceIso,
    required int limit,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(collectionPath)
          .orderBy('updatedAt')
          .limit(limit);
      if (sinceIso != null) {
        query = query.where(
          'updatedAt',
          isGreaterThan: Timestamp.fromDate(DateTime.parse(sinceIso)),
        );
      }
      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => _toRemote(doc.id, doc.data()))
          .toList(growable: false);
    } on FirebaseException catch (error, stackTrace) {
      throw _map(error, stackTrace);
    }
  }

  dynamic _toNative(String key, dynamic value) =>
      _instantKeys.contains(key) && value is String
          ? Timestamp.fromDate(DateTime.parse(value))
          : value;

  RemoteDocument _toRemote(String id, Map<String, dynamic> raw) {
    final data = <String, dynamic>{
      for (final entry in raw.entries)
        entry.key: entry.value is Timestamp
            ? (entry.value as Timestamp).toDate().toUtc().toIso8601String()
            : entry.value,
    };
    return RemoteDocument(
      id: id,
      data: data,
      serverUpdatedAtIso: data['updatedAt'] as String?,
      writerDeviceId: data['by'] as String?,
    );
  }

  AppException _map(FirebaseException error, StackTrace stackTrace) {
    const unreachable = {'unavailable', 'deadline-exceeded'};
    if (unreachable.contains(error.code)) {
      return NetworkException(
        error.message ?? 'Firestore unreachable (${error.code})',
        cause: error,
        stackTrace: stackTrace,
      );
    }
    return ServerException(
      error.message ?? 'Firestore error (${error.code})',
      code: error.code,
      cause: error,
      stackTrace: stackTrace,
    );
  }
}
