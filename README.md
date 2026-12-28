# Positive Phill

![Version](https://img.shields.io/badge/version-1.6.0-blue.svg)
![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS%20%7C%20Web-teal.svg)
![Flutter](https://img.shields.io/badge/Flutter-02569B.svg?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2.svg?logo=dart&logoColor=white)
![License](https://img.shields.io/badge/license-All%20Rights%20Reserved-lightgrey.svg)

Your daily habit of positivity.

Positive Phill is a Flutter wellness app for short daily affirmation practice. It combines mood-aware packs, a guided session, gentle gamification, and local-first settings so you can keep a calm routine on Android, iOS, or the web.

## Live demo

- Landing page: [positivephill.github.io/positive-phill](https://positivephill.github.io/positive-phill/)
- Web app: [positivephill.github.io/positive-phill/app](https://positivephill.github.io/positive-phill/app/)

## Screenshots

| Home (light) | Home (dark) | Custom board |
|:---:|:---:|:---:|
| <img src="assets/screenshots/home_light.png" width="240" alt="Home screen in light mode"> | <img src="assets/screenshots/home_dark.png" width="240" alt="Home screen in dark mode"> | <img src="assets/screenshots/board.png" width="240" alt="Home with custom inspirational board background"> |

## What it does

Each day you get a theme line, a five-card affirmation pack, a short “today’s energy” note, and optional mood chips that steer the pack toward categories like Calm, Focus, or Confidence. You can favorite and share cards, listen with device text-to-speech, run a guided daily session for XP and streak credit, or open a quick Reset moment when you need a shorter boost. Progress stays on the device.

## Features

- **Daily pack and theme** seeded by the calendar date, with 88 bundled affirmations across Confidence, Calm, Gratitude, Discipline, Healing, Focus, Social, and Money
- **Mood check-in** that suggests a matching category for the day’s pack
- **Daily fortune** card with a stable energy line and lucky focus for the day
- **Favorites, share, and TTS** on each card (share as text, clipboard, or PNG card)
- **Daily session** flow: pick a category, walk five affirmations, earn +20 XP and streak progress (once per day)
- **Reset moment (rescue)** with calm / hype / focus / healing / confidence intents, optional ritual timer (1 / 3 / 5 min), and sanctuary ambient loops
- **Gamification**: XP and levels (200 XP per level), streaks, confetti celebrations, daily quests (+5 XP each, +15 when all complete), and a monthly session heatmap
- **Focus mode** that quietens home chrome so the deck stays front and center
- **Inspirational board**: upload a photo, reposition it, pick a gradient, or use a looping video preset (rain, ocean, forest, campfire, cosmic). Fresh installs open on Forest Light.
- **Appearance**: light / dark theme, accent presets, text backlight for busy backgrounds
- **Daily reminders** via local notifications on mobile (scheduled time in Settings)
- **Extra packs**: one free extra pack per day; additional packs unlock through a rewarded ad on Android / iOS (ads are skipped on web)
- **YouImageFlip** link-out / in-app WebView to a companion image game

## Tech stack

| Area | Choice |
|------|--------|
| UI | Flutter (Material 3), Google Fonts (Inter) |
| State | Provider |
| Routing | go_router |
| Persistence | shared_preferences |
| Media | flutter_tts, audioplayers, video_player, image_picker |
| Sharing | share_plus |
| Mobile ads | google_mobile_ads (rewarded + interstitial; not used on web) |
| Notifications | flutter_local_notifications + timezone |
| Hosting (demo) | GitHub Pages from `/docs` |

Requires Dart SDK `^3.6.0` (see `pubspec.yaml`). App version: **1.6.0**.

## How to run it locally

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) and make sure `flutter doctor` is happy for the platform you want (Chrome, Android, or iOS).
2. From the repo root:

```bash
flutter pub get
flutter run -d chrome
```

Other useful targets:

```bash
flutter devices
flutter run -d android
flutter run -d ios
```

Web release build used for GitHub Pages (matches `docs/DEPLOY_WEB.md`):

```bash
flutter build web --release --base-href "/positive-phill/app/" --no-tree-shake-icons
```

The checked-in web demo lives under `docs/app/` and is served from the Pages site above. Keep `docs/index.html` as the landing page when redeploying.

## Project structure

```text
lib/
  main.dart              # Providers, ads init (mobile only), router
  nav.dart               # go_router routes (home, session, rescue, settings, …)
  theme.dart             # Spacing, radius, light/dark themes, accents
  models/                # Affirmations, progress, quests, rescue, soundscapes
  providers/             # Theme, user, TTS, quests, ritual, sanctuary audio
  screens/               # Home, session, rescue, favorites, settings, webview
  services/              # Affirmations, storage, ads, notifications, haptics, share
  widgets/               # Cards, mood bar, streak UI, board video, sheets
  platform/              # IO vs web background helpers
assets/
  affirmations/          # JSON packs (core + themed packs)
  audio/                 # Sanctuary loop MP3s
  videos/                # Board background loops
  screenshots/           # README images
docs/                    # GitHub Pages landing + built web app
```

## Privacy and data

- No accounts and no cloud sync for progress. XP, streaks, favorites, mood, quests, and most settings use `shared_preferences` on the device.
- Custom board images stay on the device (file path on mobile, stored data on web).
- Text-to-speech and local reminders use the device’s own engines; reminders are not scheduled on web.
- Core affirmation browsing works offline after install. Ads, external links (studio site, privacy page, YouImageFlip), and web hosting still need the network when those paths are used.
- On Android and iOS, Google Mobile Ads may load for user-initiated rewarded packs and an optional interstitial after a completed daily session. Ads are not initialized on web.
- Full policy text: [PRIVACY.md](PRIVACY.md) and the live [privacy page](https://positivephill.github.io/positive-phill/privacy.html).

Positive Phill is for everyday wellbeing support. It is not a substitute for professional care.

## Roadmap

Honest near-term work, based on the current codebase and open prep:

- Ship production AdMob unit IDs before a public store release (debug / Google test IDs are still wired today)
- Keep polishing the guided daily session and web audio / video edge cases
- Tighten store listing and support docs as the 1.6 line lands

## Author

Built by **Phillip Mattern** ([PositivePhill](https://github.com/PositivePhill)), CS student and founder of [Possum Mattern Studios](https://possummatternstudios.com).

Portfolio: [positivephill.github.io/portfolio](https://positivephill.github.io/portfolio/)

Contact for the app: [possummattern@gmail.com](mailto:possummattern@gmail.com)

## License

All rights reserved. © 2026 Possum Mattern Studios.

This repository is provided for portfolio and demonstration purposes. See [LICENSE](LICENSE).
