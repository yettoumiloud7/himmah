import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';

part 'partnership.freezed.dart';

/// Lifecycle of a [Partnership]
/// (Hive typeId: `HiveTypeIds.partnershipStatus`).
enum PartnershipStatus {
  /// Invitation sent, awaiting the other member's response.
  pending,

  /// Both members connected; sharing is possible.
  active,

  /// Ended by either member. Kept as a tombstoned record; previously
  /// shared entities revert to private (System Architecture §5).
  dissolved,
}

/// The couple connection (PRD FR-11; Database Architecture §2.4
/// `partnerships/{pairId}`; Hive typeId: `HiveTypeIds.partnership`).
///
/// **Natural-key aggregate:** identity is the sorted-pair id
/// ([memberUids] joined with `_`), matching
/// `FirestorePaths.partnershipId` — duplicate connections are impossible
/// by construction. Members are stored **sorted** by invariant so the
/// derived [pairId] is deterministic on every device.
@freezed
abstract class Partnership with _$Partnership {
  @Assert('memberUids.length == 2', 'a partnership has exactly two members')
  @Assert(
    'memberUids.length != 2 || '
        'memberUids[0].compareTo(memberUids[1]) < 0',
    'memberUids are stored sorted and distinct (deterministic pairId)',
  )
  @Assert(
    'memberUids.contains(requestedBy)',
    'the requester must be one of the members',
  )
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory Partnership({
    /// Sync envelope.
    required SyncMeta meta,

    /// The two member uids, sorted ascending (invariant).
    required List<String> memberUids,

    /// Connection lifecycle.
    @Default(PartnershipStatus.pending) PartnershipStatus status,

    /// Which member initiated the invitation.
    required String requestedBy,

    /// When the invitee responded (accepted or declined→dissolved).
    DateTime? respondedAt,
  }) = _Partnership;

  const Partnership._();

  /// Identity: the deterministic sorted-pair id.
  String get pairId => memberUids.join('_');

  /// The other member's uid, given [myUid].
  String partnerOf(String myUid) =>
      memberUids.first == myUid ? memberUids.last : memberUids.first;

  /// Whether sharing is currently possible.
  bool get isActive => status == PartnershipStatus.active;
}
