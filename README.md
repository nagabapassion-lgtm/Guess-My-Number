# v2.5 — Daily Challenge Fix + Share Cards + Deep Links + OG Tags

This delivery bundles 4 features:
1. **Daily Challenge bug fix** — losses now count as "played" (no more unlimited replays)
2. **Emoji Share Cards** — spoiler-free share text after solo games
3. **One-Tap Deep Links** — `?join=ABC123` URL auto-fills the join code
4. **Open Graph tags** — link previews in WhatsApp, X, Discord

## What's in this folder

```
guessmynumber_v2_5/
├── README.md
├── pubspec.yaml                                ← UPDATED (added share_plus)
├── firestore.rules                             ← UPDATED (added attempts subcollection rules)
├── web/
│   ├── index.html                              ← UPDATED (added OG + Twitter card tags)
│   └── og-image.png                            ← NEW (1200x630 banner for link previews)
└── lib/
    ├── main.dart                               ← UPDATED (deep link gate)
    ├── services/
    │   ├── daily_challenge_service.dart         ← UPDATED (recordAttempt + hasPlayedToday)
    │   ├── share_service.dart                   ← NEW (emoji share card generation)
    │   └── deep_link_service.dart               ← NEW (?join=ABC123 URL handler)
    └── screens/
        ├── home_screen.dart                    ← UPDATED (accepts initialJoinCode, auto-navigates)
        ├── player_join_screen.dart              ← UPDATED (accepts initialCode, pre-fills code field)
        └── solo_game_screen.dart               ← UPDATED (recordAttempt on game end, hasPlayedToday)
```

## How to install

### Step 1 — Copy all files

Copy everything over your existing project (overwrite):
- `pubspec.yaml`
- `firestore.rules`
- `web/index.html`
- `web/og-image.png` (NEW)
- `lib/main.dart`
- `lib/services/daily_challenge_service.dart`
- `lib/services/share_service.dart` (NEW)
- `lib/services/deep_link_service.dart` (NEW)
- `lib/screens/home_screen.dart`
- `lib/screens/player_join_screen.dart`
- `lib/screens/solo_game_screen.dart`

### Step 2 — Install the new dependency

```
cd C:\Users\user\Desktop\guessmynumber1
flutter pub get
```

This installs `share_plus` (for the native share sheet).

### Step 3 — Deploy updated Firestore rules

```
firebase deploy --only firestore:rules
```

This adds the `attempts` subcollection rules (required for the Daily Challenge fix).

### Step 4 — Verify it compiles

```
flutter analyze
```

### Step 5 — Rebuild + push

```
flutter build web --release
git add .
git commit -m "v2.5: Daily fix + share cards + deep links + OG tags"
git push
```

### Step 6 — Test each feature

**Daily Challenge fix**:
1. Play the Daily Challenge → LOSE (run out of lives)
2. Go back to home → tap Play Solo → Daily Challenge
3. You should see "You already played today!" screen (not a new game)
4. Come back tomorrow → you can play again

**Deep links**:
1. Host a game (Classic or Race) → copy the 6-char code
2. Open `https://guessmynumber-n-black.vercel.app/?join=ABC123` (replace ABC123 with your code)
3. The app should auto-navigate to the Join screen with the code pre-filled
4. Enter your name → tap Join → you're in the game

**OG tags**:
1. After pushing to Vercel, paste your Vercel URL into WhatsApp, X, or Discord
2. You should see a rich link preview with the title "Guess My Number — Race Your Friends", description, and the og-image banner

**Share cards** (partially implemented — see note below):
1. The ShareService is ready but the "Share" button hasn't been added to the end-game dialogs yet
2. To add it, you'd call `ShareService.shareText(ShareService.buildDailyShareText(...))` from the solo end-game dialog
3. I can deliver this as a quick follow-up if you want the button wired up

## What's NOT included in this delivery

- **Share buttons on the end-game dialogs** — the ShareService is ready, but I didn't modify the end-game dialogs to add the "Share Result" button. This is a small change I can do as a follow-up. The service is ready to use — you just need to add a button that calls `ShareService.shareText(...)`.

- **"Copy Invite Link" button on the host waiting screen** — the `ShareService.buildInviteLink(roomCode)` method is ready, but I didn't add the button to the host waiting screen. Same — quick follow-up if you want it.

## How each feature works

### 1. Daily Challenge fix
- **Root cause**: `hasSubmittedToday()` only checked the `entries` subcollection, which only got a doc when the player WON and submitted. Losses were never recorded.
- **Fix**: Added a new `attempts` subcollection. The moment the daily game ends (win OR lose), `recordAttempt()` writes a doc. `hasPlayedToday()` checks for EITHER an attempt OR an entry.
- **Result**: One play per day, regardless of outcome. Lose → can't replay. Win → can't replay. Come back tomorrow.

### 2. Emoji Share Cards
- `ShareService.buildDailyShareText(...)` generates:
  ```
  Guess My Number #14 · 4/7 tries 🔥7
  ⬆️⬇️⬆️🎯
  Play: https://guessmynumber-n-black.vercel.app
  ```
- Directional emojis show the guess path (⬆️ = too low, ⬇️ = too high, 🎯 = correct) without revealing the secret
- Uses `share_plus` to open the native share sheet (WhatsApp, X, Discord, clipboard, etc.)

### 3. One-Tap Deep Links
- URL format: `https://guessmynumber-n-black.vercel.app/?join=ABC123`
- `DeepLinkService.getJoinCodeFromUrl()` reads the `?join=` parameter from the browser URL
- If found, the HomeScreen auto-navigates to the Join screen with the code pre-filled
- The player just enters their name and taps Join — no manual code entry

### 4. Open Graph tags
- Added `og:title`, `og:description`, `og:image`, `og:url`, `og:site_name` to `web/index.html`
- Added `twitter:card`, `twitter:title`, `twitter:description`, `twitter:image`
- Generated `og-image.png` (1200x630 banner with the game's branding)
- When you paste the Vercel URL into WhatsApp, X, or Discord, you'll see a rich preview card instead of raw text

## Reply with:

1. **"Installed + all features working + pushed to Vercel"** → I'll deliver the Share buttons + Copy Invite Link button as a quick follow-up
2. **"Got a compile error: <paste>"** → I'll fix
3. **"Daily fix doesn't work — I can still replay after losing"** → check that you deployed the rules + the `recordAttempt` call is in solo_game_screen.dart
4. **"Deep link doesn't auto-navigate"** → check the browser URL has `?join=ABC123` (uppercase). The DeepLinkService reads `Uri.base.queryParameters['join']`
5. **"OG tags don't show in WhatsApp"** → WhatsApp caches previews aggressively. Try using the Vercel URL with a cache-buster query param (e.g. `?v=2`) or wait 24h for the cache to expire
