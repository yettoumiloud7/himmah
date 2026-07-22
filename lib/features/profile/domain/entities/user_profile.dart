import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';

part 'user_profile.freezed.dart';

/// The user's profile (PRD FR-1.2; Database Architecture §2.4
/// `users/{uid}`; Hive typeId: `HiveTypeIds.userProfile`).
///
/// **Identity is the Firebase Auth [uid]** — the documented exception to
/// UUIDv7: this aggregate's identity is *assigned by the identity
/// provider*, and every other collection nests under it.
///
/// Device/app settings (theme, onboarding flags) are **not** profile —
/// they live in the global settings store and do not sync; the profile
/// carries only cross-device user facts.
@freezed
abstract class UserProfile with _$UserProfile {
  @Assert('uid.trim().isNotEmpty', 'a profile needs its auth uid')
  @Assert('displayName.trim().isNotEmpty', 'a profile needs a display name')
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory UserProfile({
    /// Identity: the Firebase Auth uid.
    required String uid,

    /// Sync envelope.
    required SyncMeta meta,

    /// How the user is addressed across the app and to their partner.
    required String displayName,

    /// Account email, when the auth method provides one.
    String? email,

    /// Profile photo — an `Attachment` id once the attachments feature
    /// ships; a direct URL string is tolerated meanwhile.
    String? photoRef,

    /// Preferred locale as a BCP-47 tag; Arabic-first default (PRD).
    @Default('ar') String locale,
  }) = _UserProfile;
}
