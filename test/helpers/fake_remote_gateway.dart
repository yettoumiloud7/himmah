import 'package:himmah/core/error/exceptions.dart';
import 'package:himmah/core/sync/remote_sync_gateway.dart';

/// In-memory [RemoteSyncGateway] for engine tests: merge semantics, a
/// monotonic fake server clock for `updatedAt`, and scriptable failures.
class FakeRemoteSyncGateway implements RemoteSyncGateway {
  /// Backing store: absolute document path → data (ISO instants).
  final Map<String, Map<String, dynamic>> documents = {};

  /// Every path written via [setMerged], in order.
  final List<String> mergedPaths = [];

  /// When set, the next [setMerged] throws it once.
  Object? failNextWith;

  int _tick = 0;

  /// Seeds a remote document with a server timestamp.
  void seed(String path, Map<String, dynamic> data) {
    documents[path] = {...data, 'updatedAt': _nextServerIso()};
  }

  String _nextServerIso() => DateTime.utc(2026, 1, 1)
      .add(Duration(seconds: ++_tick))
      .toIso8601String();

  @override
  Future<void> setMerged({
    required String documentPath,
    required Map<String, dynamic> data,
  }) async {
    final scripted = failNextWith;
    if (scripted != null) {
      failNextWith = null;
      if (scripted is Exception) {
        throw scripted;
      }
      if (scripted is Error) {
        throw scripted;
      }
      throw const NetworkException('scripted failure');
    }
    final existing = documents[documentPath] ?? const <String, dynamic>{};
    documents[documentPath] = {
      ...existing,
      ...data,
      'updatedAt': _nextServerIso(),
    };
    mergedPaths.add(documentPath);
  }

  @override
  Future<RemoteDocument?> fetchDocument(String documentPath) async {
    final data = documents[documentPath];
    if (data == null) {
      return null;
    }
    return _toRemote(documentPath, data);
  }

  @override
  Future<List<RemoteDocument>> fetchUpdatedSince({
    required String collectionPath,
    String? sinceIso,
    required int limit,
  }) async {
    final prefix = '$collectionPath/';
    final matches = documents.entries
        .where(
          (e) =>
              e.key.startsWith(prefix) &&
              !e.key.substring(prefix.length).contains('/'),
        )
        .map((e) => _toRemote(e.key, e.value))
        .where(
          (d) =>
              d.serverUpdatedAtIso != null &&
              (sinceIso == null ||
                  d.serverUpdatedAtIso!.compareTo(sinceIso) > 0),
        )
        .toList()
      ..sort(
        (a, b) => a.serverUpdatedAtIso!.compareTo(b.serverUpdatedAtIso!),
      );
    return matches.length <= limit ? matches : matches.sublist(0, limit);
  }

  RemoteDocument _toRemote(String path, Map<String, dynamic> data) =>
      RemoteDocument(
        id: path.split('/').last,
        data: Map<String, dynamic>.from(data),
        serverUpdatedAtIso: data['updatedAt'] as String?,
        writerDeviceId: data['by'] as String?,
      );
}
