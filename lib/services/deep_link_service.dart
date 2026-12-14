import 'package:flutter/foundation.dart';

/// Handles deep links for multiplayer room joins.
///
/// URL format: https://guessmynumber-n-black.vercel.app/?join=ABC123
///
/// When a user opens this URL:
///   1. The app boots normally
///   2. After the user signs in, _DeepLinkGate checks for a ?join=
///      parameter in the current URL
///   3. If found, auto-fills the room code and navigates to the Join
///      screen with the code pre-filled
///
/// This eliminates the "type a 6-character code" friction — friends
/// just click a link and they're in the room.
class DeepLinkService {
  /// Extract the room code from the current browser URL.
  /// Returns null if no ?join= parameter is present.
  ///
  /// On web, this reads window.location.search. On mobile, it would
  /// use app links / custom schemes (not implemented in v2.5).
  static String? getJoinCodeFromUrl() {
    if (!kIsWeb) return null;
    // We use JS interop to read window.location.search.
    // This is safe to call on web only.
    try {
      final uri = Uri.base;
      final joinParam = uri.queryParameters['join'];
      if (joinParam != null && joinParam.isNotEmpty) {
        return joinParam.toUpperCase();
      }
    } catch (_) {
      // Ignore — if we can't read the URL, just proceed normally.
    }
    return null;
  }

  /// Build an invite link for sharing.
  static String buildInviteLink(String roomCode) {
    return 'https://guessmynumber-n-black.vercel.app/?join=$roomCode';
  }
}
