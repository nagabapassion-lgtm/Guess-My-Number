import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../controllers/host_controller.dart';
import '../controllers/player_controller.dart';
import '../controllers/race_controller.dart';
import '../services/share_service.dart';
import '../widgets/animations.dart';
import 'host_setup_screen.dart';
import 'player_join_screen.dart';
import 'profile_screen.dart';
import 'race_host_setup_screen.dart';
import 'solo_setup_screen.dart';

/// The first screen the user sees after signing in.
///
/// Three paths, ordered by friction (lowest first):
///   1. Play Solo - no friends needed, instant start.
///   2. Host a New Game - set a secret, share an invite code.
///   3. Join a Game - enter a friend's code.
///
/// The solo card sits on top with a distinct gradient treatment because
/// it is the mode anyone can play at any time, even alone at 2am.
///
/// The AppBar shows a profile chip on the right: tap it to open the
/// Profile screen (where you can edit your username and sign out).
class HomeScreen extends StatefulWidget {
  /// If non-null, the app was opened via a deep link (?join=ABC123).
  /// The home screen auto-navigates to the Join screen with this code
  /// pre-filled after the first frame.
  final String? initialJoinCode;

  const HomeScreen({super.key, this.initialJoinCode});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _deepLinkHandled = false;

  @override
  void initState() {
    super.initState();
    // If we were opened via a deep link (?join=ABC123), auto-navigate
    // to the Join screen with the code pre-filled.
    if (widget.initialJoinCode != null && !_deepLinkHandled) {
      _deepLinkHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        PlayerController.instance.leaveRoom();
        Navigator.of(context).push(
          AppTheme.pageRoute(PlayerJoinScreen(
            initialCode: widget.initialJoinCode,
          )),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.offWhite,
      appBar: AppBar(
        title: const Text('Guess My Number'),
        actions: const [_ProfileChip()],
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(child: _Hero()),
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, 8, 24, 8),
                    child: FadeSlideIn(
                      delay: Duration(milliseconds: 260),
                      child: _SoloCard(),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, 18, 24, 10),
                    child: FadeSlideIn(
                      delay: Duration(milliseconds: 340),
                      child: _SectionLabel('Play with friends'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: FadeSlideIn(
                      delay: const Duration(milliseconds: 400),
                      child: _RoleCard(
                        label: 'Host a New Game',
                        description:
                            'Pick a secret number and invite a friend.',
                        icon: Icons.lock_outline,
                        accent: AppTheme.deepTeal,
                        onTap: () => _goToHostSetup(context),
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: FadeSlideIn(
                      delay: const Duration(milliseconds: 430),
                      child: _RoleCard(
                        label: 'Host a Race',
                        description:
                            'Race 2–5 players to find the secret first.',
                        icon: Icons.groups,
                        accent: AppTheme.brightCyan,
                        onTap: () => _goToRaceHostSetup(context),
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: FadeSlideIn(
                      delay: const Duration(milliseconds: 460),
                      child: _RoleCard(
                        label: 'Join a Game',
                        description: 'Enter your friend’s 6-character code.',
                        icon: Icons.key,
                        accent: AppTheme.brightCyan,
                        onTap: () => _goToPlayerJoin(context),
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, 22, 24, 8),
                    child: FadeSlideIn(
                      delay: Duration(milliseconds: 520),
                      child: _HowItWorksCard(),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _goToHostSetup(BuildContext context) {
    // Reset any stale state from a previous session.
    HostController.instance.reset();
    Navigator.of(context).push(
      AppTheme.pageRoute(const HostSetupScreen()),
    );
  }

  void _goToRaceHostSetup(BuildContext context) {
    // Reset any stale race state from a previous session.
    RaceHostController.instance.leaveRoom();
    Navigator.of(context).push(
      AppTheme.pageRoute(const RaceHostSetupScreen()),
    );
  }

  void _goToPlayerJoin(BuildContext context) {
    PlayerController.instance.leaveRoom();
    Navigator.of(context).push(
      AppTheme.pageRoute(const PlayerJoinScreen()),
    );
  }
}

/// The profile chip in the AppBar. Tapping it opens the Profile
/// screen where the user can edit their username and sign out.
///
/// Shows the user's display name (or "Guest" for anonymous users)
/// with a dropdown arrow. Reads the auth state live so it updates
/// immediately when the user signs in or out.
class _ProfileChip extends StatelessWidget {
  const _ProfileChip();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        final displayName = user?.displayName ?? 'Guest';
        final isGuest = user == null || user.isAnonymous;
        final photoUrl = user?.photoURL;

        return InkWell(
          onTap: () {
            Navigator.of(context).push(
              AppTheme.pageRoute(const ProfileScreen()),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (photoUrl != null && !isGuest)
                  ClipOval(
                    child: Image.network(
                      photoUrl,
                      width: 22,
                      height: 22,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.account_circle,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  )
                else
                  Icon(
                    isGuest ? Icons.person_outline : Icons.account_circle,
                    color: Colors.white,
                    size: 22,
                  ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: Text(
                    isGuest ? 'Guest' : displayName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right, color: Colors.white, size: 18),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The top of the home screen: the app icon, the title, and the intro.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const FadeSlideIn(
            child: _AppIconBadge(),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FadeSlideIn(
                  delay: const Duration(milliseconds: 100),
                  child: Text(
                    'Ready to guess?',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.nearBlack,
                          height: 1.1,
                        ),
                  ),
                ),
                const SizedBox(height: 8),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 180),
                  child: Text(
                    'Choose a mode and start a new game.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppTheme.mutedText,
                          height: 1.45,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The app icon badge: a "?" on the teal-to-cyan gradient.
class _AppIconBadge extends StatelessWidget {
  const _AppIconBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.deepTeal, AppTheme.brightCyan],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepTeal.withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Center(
        child: Text(
          '?',
          style: TextStyle(
            color: AppTheme.offWhite,
            fontSize: 40,
            fontWeight: FontWeight.w800,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}

/// Small uppercase section label used between card groups.
class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          text.toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppTheme.mutedText,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Divider(
            color: AppTheme.outlineVariant,
            height: 1,
            thickness: 1,
          ),
        ),
      ],
    );
  }
}

/// The solo mode card. Distinct gradient treatment so it reads as the
/// "always available" option, not just another button.
class _SoloCard extends StatelessWidget {
  const _SoloCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ScaleTap(
      onTap: () => _openSolo(context),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.deepTeal, AppTheme.brightCyan],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppTheme.deepTeal.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.computer, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Play Solo',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Daily challenge or free practice against the computer.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.92),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white, size: 28),
          ],
        ),
      ),
    );
  }

  void _openSolo(BuildContext context) {
    Navigator.of(context).push(
      AppTheme.pageRoute(const SoloSetupScreen()),
    );
  }
}

/// A large tappable card that lets the user pick the host or player role.
class _RoleCard extends StatelessWidget {
  final String label;
  final String description;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _RoleCard({
    required this.label,
    required this.description,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ScaleTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.outlineVariant, width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14040F16),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: accent, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.nearBlack,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.mutedText,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right,
                color: accent.withValues(alpha: 0.75), size: 28),
          ],
        ),
      ),
    );
  }
}

/// A short explainer at the bottom of the home screen.
class _HowItWorksCard extends StatelessWidget {
  const _HowItWorksCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.outlineVariant, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline,
                  color: AppTheme.brightCyan, size: 22),
              const SizedBox(width: 8),
              Text(
                'How it works',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.nearBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _HowItem(
            number: '1',
            text:
                'Solo: race the Daily Challenge or practice freely against the computer.',
          ),
          const SizedBox(height: 12),
          const _HowItem(
            number: '2',
            text:
                'With friends: the host hides a number and shares a 6-letter code.',
          ),
          const SizedBox(height: 12),
          const _HowItem(
            number: '3',
            text:
                'Guessers get feedback after every try - "too low" or "too high" - and the safe range narrows.',
          ),
          const SizedBox(height: 12),
          const _HowItem(
            number: '4',
            text:
                'Find the secret before your lives run out. Fewer guesses means a better score.',
          ),
        ],
      ),
    );
  }
}

class _HowItem extends StatelessWidget {
  final String number;
  final String text;

  const _HowItem({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppTheme.deepTeal,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.nearBlack,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
