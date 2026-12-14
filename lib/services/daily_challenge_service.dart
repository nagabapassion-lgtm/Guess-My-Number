import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../game_config.dart';
import 'bot_game_engine.dart';

/// Reads and writes the Daily Challenge leaderboard + attempts.
///
/// Schema:
///   dailyChallenge/{dateStr}/entries/{uid}
///     uid:          string    - Firebase Auth UID of the player
///     displayName: string    - name typed at submit time
///     guessCount:   number    - fewer is better
///     durationSec:  number    - how long the win took (tie-breaker)
///     submittedAt:  timestamp
///
///   dailyChallenge/{dateStr}/attempts/{uid}   (NEW in v2.5)
///     uid:          string
///     result:       string    - "won" | "lost"
///     guessCount:   number
///     durationSec:  number
///     attemptedAt:  timestamp
///
/// The attempts subcollection is the KEY to fixing the "play unlimited
/// times after losing" bug. Previously, hasSubmittedToday() only
/// checked the entries subcollection — which only got a doc when the
/// player WON and submitted. Losses were never recorded, so the player
/// could play again after losing.
///
/// Now, the moment the daily game ends (win OR lose), we write an
/// attempt doc. hasSubmittedToday() checks for EITHER an attempt OR
/// an entry — so one play per day, regardless of outcome.
class DailyChallengeService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<String> _ensureUid() async {
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      final credential = await FirebaseAuth.instance.signInAnonymously();
      user = credential.user;
    }
    if (user == null) {
      throw Exception('Could not sign in. Please try again.');
    }
    return user.uid;
  }

  /// Record that the player attempted today's challenge. Called the
  /// moment the daily game ends — win OR lose. This is what prevents
  /// the "play again after losing" bug.
  ///
  /// Idempotent: if an attempt doc already exists for today, this
  /// is a no-op (the player already played).
  Future<void> recordAttempt({
    required bool won,
    required int guessCount,
    required int durationSec,
  }) async {
    final uid = await _ensureUid();
    final dateStr = dailyChallengeDateKey(DateTime.now());

    final attemptRef = _db
        .collection('dailyChallenge')
        .doc(dateStr)
        .collection('attempts')
        .doc(uid);

    final existing = await attemptRef.get();
    if (existing.exists) {
      // Already attempted today — no-op. Don't overwrite the first
      // attempt's data.
      return;
    }

    await attemptRef.set({
      'uid': uid,
      'result': won ? 'won' : 'lost',
      'guessCount': guessCount,
      'durationSec': durationSec,
      'attemptedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Submit today's winning score to the leaderboard. Throws with a
  /// friendly message if the player has already submitted today.
  Future<void> submitScore({
    required String displayName,
    required int guessCount,
    required int durationSec,
  }) async {
    final uid = await _ensureUid();
    final dateStr = dailyChallengeDateKey(DateTime.now());

    final entryRef = _db
        .collection('dailyChallenge')
        .doc(dateStr)
        .collection('entries')
        .doc(uid);

    final existing = await entryRef.get();
    if (existing.exists) {
      throw Exception('You already submitted today. Come back tomorrow.');
    }

    await entryRef.set({
      'uid': uid,
      'displayName': displayName.trim(),
      'guessCount': guessCount,
      'durationSec': durationSec,
      'submittedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Whether the signed-in player has already PLAYED today (attempted,
  /// regardless of win/lose). This is the gate that prevents unlimited
  /// plays. Checks the attempts subcollection first (set the moment
  /// the game ends), then falls back to entries (for backward compat
  /// with players who played before v2.5).
  Future<bool> hasPlayedToday() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final dateStr = dailyChallengeDateKey(DateTime.now());

    // Check attempts first (v2.5+).
    final attemptSnapshot = await _db
        .collection('dailyChallenge')
        .doc(dateStr)
        .collection('attempts')
        .doc(user.uid)
        .get();
    if (attemptSnapshot.exists) return true;

    // Fall back to entries (pre-v2.5 backward compat).
    final entrySnapshot = await _db
        .collection('dailyChallenge')
        .doc(dateStr)
        .collection('entries')
        .doc(user.uid)
        .get();
    return entrySnapshot.exists;
  }

  /// Legacy alias for hasPlayedToday — kept for backward compat with
  /// any code that still calls hasSubmittedToday().
  Future<bool> hasSubmittedToday() async => hasPlayedToday();

  /// The top entries for today, best (fewest guesses) first.
  Stream<List<DailyLeaderboardEntry>> watchTodayTop() async* {
    await _ensureUid();
    final dateStr = dailyChallengeDateKey(DateTime.now());
    yield* _db
        .collection('dailyChallenge')
        .doc(dateStr)
        .collection('entries')
        .orderBy('guessCount')
        .limit(GameConfig.dailyLeaderboardLimit)
        .snapshots()
        .map((query) =>
            query.docs.map(DailyLeaderboardEntry.fromFirestore).toList());
  }

  Future<List<DailyLeaderboardEntry>> getTodayTop() async {
    await _ensureUid();
    final dateStr = dailyChallengeDateKey(DateTime.now());
    final query = await _db
        .collection('dailyChallenge')
        .doc(dateStr)
        .collection('entries')
        .orderBy('guessCount')
        .limit(GameConfig.dailyLeaderboardLimit)
        .get();
    return query.docs.map(DailyLeaderboardEntry.fromFirestore).toList();
  }
}

class DailyLeaderboardEntry {
  final String uid;
  final String displayName;
  final int guessCount;
  final int durationSec;
  final DateTime? submittedAt;

  const DailyLeaderboardEntry({
    required this.uid,
    required this.displayName,
    required this.guessCount,
    required this.durationSec,
    this.submittedAt,
  });

  factory DailyLeaderboardEntry.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    return DailyLeaderboardEntry(
      uid: data['uid'] as String? ?? doc.id,
      displayName: data['displayName'] as String? ?? 'Player',
      guessCount: (data['guessCount'] as num?)?.toInt() ?? 0,
      durationSec: (data['durationSec'] as num?)?.toInt() ?? 0,
      submittedAt: (data['submittedAt'] as Timestamp?)?.toDate(),
    );
  }
}
