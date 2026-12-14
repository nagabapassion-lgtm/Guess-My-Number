import 'package:share_plus/share_plus.dart';

import '../models/feedback_type.dart';

/// Generates spoiler-free share cards and shares them via the native
/// share sheet.
///
/// Share format (Daily Challenge):
///   Guess My Number #14 · 4/7 tries 🔥7
///   ⬆️⬇️⬆️🎯
///   Play: https://guessmynumber-n-black.vercel.app
///
/// Share format (Race):
///   Guess My Number Race · 1st place 🏆
///   Solved in 5 tries
///   Play: https://guessmynumber-n-black.vercel.app
///
/// The directional emojis (⬆️⬇️🎯) show the PATH of guesses without
/// revealing the secret number. ⬆️ = too low (guess higher), ⬇️ = too
/// high (guess lower), 🎯 = correct.
class ShareService {
  static const String _appUrl = 'https://guessmynumber-n-black.vercel.app';

  /// Build a spoiler-free share string for a Solo Daily Challenge game.
  /// [guesses] is the list of feedback for each guess (in order).
  /// [guessCount] is the total number of guesses.
  /// [maxLives] is the total lives (7 for daily).
  /// [dayNumber] is the puzzle number (days since epoch).
  /// [streak] is the current streak (optional, shows 🔥 if > 0).
  static String buildDailyShareText({
    required List<FeedbackType> guesses,
    required int guessCount,
    required int maxLives,
    int? dayNumber,
    int? streak,
  }) {
    final buffer = StringBuffer();
    buffer.write('Guess My Number');
    if (dayNumber != null) buffer.write(' #$dayNumber');
    buffer.write(' · $guessCount/$maxLives tries');
    if (streak != null && streak > 0) buffer.write(' 🔥$streak');
    buffer.writeln();

    // Build the emoji grid — one emoji per guess.
    for (final feedback in guesses) {
      buffer.write(_feedbackToEmoji(feedback));
    }
    buffer.writeln();

    buffer.write('Play: $_appUrl');
    return buffer.toString();
  }

  /// Build a spoiler-free share string for a Practice game.
  static String buildPracticeShareText({
    required List<FeedbackType> guesses,
    required int guessCount,
    required int range,
  }) {
    final buffer = StringBuffer();
    buffer.write('Guess My Number · Practice');
    buffer.write(' · $guessCount tries (1-$range)');
    buffer.writeln();

    for (final feedback in guesses) {
      buffer.write(_feedbackToEmoji(feedback));
    }
    buffer.writeln();

    buffer.write('Play: $_appUrl');
    return buffer.toString();
  }

  /// Build a share string for a Race result.
  static String buildRaceShareText({
    required bool won,
    required String? position,
    required int guessCount,
    required String winnerName,
  }) {
    final buffer = StringBuffer();
    if (won) {
      buffer.write('Guess My Number Race · WINNER 🏆');
    } else {
      buffer.write('Guess My Number Race · $winnerName won');
    }
    buffer.writeln();

    if (position != null) {
      buffer.write('Finished $position');
      buffer.writeln();
    }
    buffer.write('Solved in $guessCount ${guessCount == 1 ? "try" : "tries"}');
    buffer.writeln();

    buffer.write('Play: $_appUrl');
    return buffer.toString();
  }

  /// Build a share string for a Classic multiplayer game.
  static String buildClassicShareText({
    required bool won,
    required int guessCount,
    required String opponentName,
    required List<FeedbackType> guesses,
  }) {
    final buffer = StringBuffer();
    buffer.write('Guess My Number');
    buffer.write(won ? ' · Beat $opponentName!' : ' · Lost to $opponentName');
    buffer.write(' · $guessCount ${guessCount == 1 ? "try" : "tries"}');
    buffer.writeln();

    for (final feedback in guesses) {
      buffer.write(_feedbackToEmoji(feedback));
    }
    buffer.writeln();

    buffer.write('Play: $_appUrl');
    return buffer.toString();
  }

  /// Build an invite link for a multiplayer room.
  /// Format: https://guessmynumber-n-black.vercel.app/?join=ABC123
  static String buildInviteLink(String roomCode) {
    return '$_appUrl/?join=$roomCode';
  }

  /// Open the native share sheet with the given text.
  static Future<void> shareText(String text) async {
    await Share.share(text);
  }

  /// Copy text to the clipboard (fallback if share sheet isn't available).
  static String _feedbackToEmoji(FeedbackType feedback) {
    switch (feedback) {
      case FeedbackType.tooLow:
        return '⬆️'; // guess higher
      case FeedbackType.tooHigh:
        return '⬇️'; // guess lower
      case FeedbackType.correct:
        return '🎯';
      case FeedbackType.outOfBounds:
        return '❌';
    }
  }
}
