import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/animations.dart';
import 'home_screen.dart';

/// The sign-in screen shown when the user opens the app and is not
/// yet authenticated. Two choices:
///   - Sign in with Google (recommended — persistent identity, can
///     play across devices, display name + photo auto-loaded)
///   - Continue as guest (anonymous — works fine but identity is
///     tied to this browser's cookies; clearing cookies loses your
///     game history)
///
/// After successful sign-in (either method), the screen navigates
/// to the HomeScreen with a pushReplacement.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final AuthService _auth = AuthService();
  bool _working = false;
  String? _error;

  Future<void> _signInWithGoogle() async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });

    try {
      await _auth.signInWithGoogle();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        AppTheme.pageRoute(const HomeScreen()),
      );
    } catch (error) {
      if (!mounted) return;
      final msg = error.toString();
      setState(() {
        _working = false;
        if (msg.contains('cancelled')) {
          _error = null; // silent — user just closed the popup
        } else if (msg.contains('network') || msg.contains('unavailable')) {
          _error = 'Network error. Check your connection and try again.';
        } else {
          _error =
              'Could not sign in with Google. Try again or continue as guest.';
        }
      });
    }
  }

  Future<void> _continueAsGuest() async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });

    try {
      await _auth.signInAnonymously();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        AppTheme.pageRoute(const HomeScreen()),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = 'Could not start guest session. Check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: AppTheme.offWhite,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final pagePadding = constraints.maxWidth >= 600 ? 32.0 : 20.0;
            return SingleChildScrollView(
              padding: EdgeInsets.all(pagePadding),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - (pagePadding * 2),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: AppTheme.outlineVariant),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.deepTeal.withValues(alpha: 0.12),
                            blurRadius: 34,
                            offset: const Offset(0, 16),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _BrandPanel(),
                          _AuthPanel(
                            theme: theme,
                            isWorking: _working,
                            error: _error,
                            onGoogle: _signInWithGoogle,
                            onGuest: _continueAsGuest,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 270),
      padding: const EdgeInsets.all(28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.deepTeal, Color(0xFF087FA3)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -75,
            top: -85,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.brightCyan.withValues(alpha: 0.16),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FadeSlideIn(
                child: Text(
                  'GUESS MY NUMBER',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.72),
                        letterSpacing: 1.7,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              const SizedBox(height: 15),
              FadeSlideIn(
                delay: const Duration(milliseconds: 100),
                child: Text(
                  'A number is hiding.',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                ),
              ),
              const SizedBox(height: 7),
              FadeSlideIn(
                delay: const Duration(milliseconds: 180),
                child: Text(
                  'Guess it, challenge a friend, or race to find it first.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                        height: 1.45,
                      ),
                ),
              ),
              const SizedBox(height: 22),
              const FadeSlideIn(
                delay: Duration(milliseconds: 260),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _GuessTrail(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GuessTrail extends StatelessWidget {
  const _GuessTrail();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _GuessTile(value: '17'),
        SizedBox(width: 10),
        _GuessTile(value: '42', highlighted: true),
        SizedBox(width: 10),
        _GuessTile(value: '68'),
      ],
    );
  }
}

class _GuessTile extends StatelessWidget {
  final String value;
  final bool highlighted;

  const _GuessTile({
    required this.value,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = highlighted ? 66.0 : 54.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color:
            highlighted ? Colors.white : Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: highlighted
            ? null
            : Border.all(color: Colors.white.withValues(alpha: 0.24)),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: AppTheme.nearBlack.withValues(alpha: 0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Center(
        child: Text(
          value,
          style: TextStyle(
            color: highlighted ? AppTheme.deepTeal : Colors.white,
            fontSize: highlighted ? 26 : 20,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _AuthPanel extends StatelessWidget {
  final ThemeData theme;
  final bool isWorking;
  final String? error;
  final VoidCallback onGoogle;
  final VoidCallback onGuest;

  const _AuthPanel({
    required this.theme,
    required this.isWorking,
    required this.error,
    required this.onGoogle,
    required this.onGuest,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FadeSlideIn(
            delay: const Duration(milliseconds: 100),
            child: Text(
              'WELCOME TO',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppTheme.deepTeal,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          FadeSlideIn(
            delay: const Duration(milliseconds: 180),
            child: Text(
              'Guess My Number',
              style: theme.textTheme.headlineLarge?.copyWith(
                color: AppTheme.nearBlack,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 10),
          FadeSlideIn(
            delay: const Duration(milliseconds: 240),
            child: Text(
              'Sign in to save your progress, compete on leaderboards, '
              'and keep your game history across devices.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppTheme.mutedText,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 26),
          FadeSlideIn(
            delay: const Duration(milliseconds: 300),
            child: FilledButton.icon(
              onPressed: isWorking ? null : onGoogle,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: isWorking
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.g_mobiledata, size: 22),
              label: const Text('Sign in with Google'),
            ),
          ),
          const SizedBox(height: 12),
          FadeSlideIn(
            delay: const Duration(milliseconds: 360),
            child: OutlinedButton.icon(
              onPressed: isWorking ? null : onGuest,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                side: const BorderSide(color: AppTheme.outlineVariant),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.person_outline, size: 21),
              label: const Text('Continue as guest'),
            ),
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: error == null
                ? const SizedBox.shrink()
                : Padding(
                    key: ValueKey(error),
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      error!,
                      style: const TextStyle(
                        color: AppTheme.crimson,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
          ),
          FadeSlideIn(
            delay: const Duration(milliseconds: 420),
            child: Text(
              'By continuing you agree to our Privacy Policy.\n'
              'Guest mode stores no personal data.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.mutedText,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
