<p align="center">
  <img src="assets/screenshots/icon.png" width="88" alt="Positive Phill icon">
</p>

<h1 align="center">Positive Phill</h1>

<p align="center">
  <em>A brighter start for a calmer day.</em>
</p>

<p align="center">
  A short daily affirmation practice for Android, iOS, and the web.<br>
  Mood check-in, a five-card pack, and a guided session. Progress stays on the device.
</p>

<p align="center">
  <a href="https://positivephill.github.io/positive-phill/">Landing page</a>
  ·
  <a href="https://positivephill.github.io/positive-phill/app/">Open the web app</a>
  ·
  <a href="https://positivephill.github.io/portfolio/">Portfolio</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/version-1.6.0-6F5CFF?style=flat-square" alt="Version 1.6.0">
  <img src="https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/platforms-Android%20%C2%B7%20iOS%20%C2%B7%20Web-1FB8AE?style=flat-square" alt="Android, iOS, and Web">
  <img src="https://img.shields.io/badge/license-All%20Rights%20Reserved-1A1730?style=flat-square" alt="All rights reserved">
</p>

---

## The practice

Open the app, check in, and spend a few minutes with the cards. The rest is optional.

| | |
|---|---|
| **Mood and daily pack** | Choose how you feel. The pack leans toward Calm, Focus, Confidence, and the other built-in categories. |
| **Session and streak** | Finish the daily session for XP and streak credit. Small quests keep the habit visible without turning it into a chore. |
| **A room of your own** | Fresh installs open on the Ocean Calm loop. Switch videos, add a photo, play sanctuary sounds, or keep the screen quiet. |

The type pairing matches the landing page: **Fraunces** for quiet headings, **Outfit** for the rest. Cream surfaces, lavender, mint, and peach keep the app in the same calm wellness palette. Home stays open over the room: a centered title, today's line, the cards, and a short row for Reset, Stay, and Music. Categories scroll in one row. A new board video replaces the clip already playing; the close control still removes it. The line stays for the day and opens Glance. Mood, quests, and the calendar wait under **Today**.

## Screens

<p align="center">
  <img src="assets/screenshots/home_light.png" width="220" alt="Home screen in light mode">
  &nbsp;
  <img src="assets/screenshots/home_dark.png" width="220" alt="Home screen in dark mode">
  &nbsp;
  <img src="assets/screenshots/board.png" width="220" alt="Home with a custom photo background">
</p>

<p align="center"><sub>Home in light mode, home in dark mode, and a custom board. These repository screenshots predate the current restyle.</sub></p>

## What you can do

- **Daily pack and theme**, seeded by the calendar date, with 88 bundled affirmations across Confidence, Calm, Gratitude, Discipline, Healing, Focus, Social, and Money
- **Mood check-in** that suggests a matching category for the day’s pack
- **Today’s energy** card with a stable line and lucky focus for the day
- **Today's glance**: a quiet card for the day's line, plus an Android home-screen widget, a lock-screen widget where the phone allows it, and a web shortcut
- **Stay**: a black screen that keeps a chosen line visible, with calm music. Open it from the card in view, then swipe or choose from today's pack and favorites
- **Music**: Calm Music starts when the app opens. Switch sanctuary songs or upload your own track from Home, Stay, or Settings
- **Favorites, share, and voice** on each card. The share card follows the chosen card tint. Auto-Play starts when the app opens, and Loop still applies
- **Daily session**: pick a focus, take one breath, then walk five affirmations for +20 XP and streak credit, once per day
- **Reset moment** with calm, hype, focus, healing, and confidence intents, an optional 1, 3, or 5 minute timer, and sanctuary sounds, including the calm music loop
- **Gentle progress**: XP and levels, streaks, daily quests, and a monthly session calendar
- **Focus mode**, which quietens Home so the affirmation deck stays in front
- **Inspirational board**: a photo, a gradient, or a muted looping video. Choices include Rain Window, Ocean Calm, Forest Light, Canopy Light, Campfire Glow, and Cosmic Drift
- **Appearance**: light or dark theme, accent presets, card text size, named card tints, and text backlight for busy backgrounds. Cards breathe with a soft glow, and a quiet field of light sits behind Home, Stay, Glance, and the daily session. Reduce Motion keeps those still. A first open shows one welcome card. Home returns to the same card in today's pack.
- **Daily reminders** on Android and iOS
- **Extra packs**: one free extra pack each day; further packs unlock through a rewarded ad on Android and iOS. Ads are skipped on the web
- **YouImageFlip**, a companion image game, opened from Settings

Ocean Calm is a looping turquoise beach from [doktorkleinmusic on Pixabay](https://pixabay.com/videos/ai-generated-beach-loop-tropical-287096/). Canopy Light is a locked-camera canopy loop from [chayka1270 on Pixabay](https://pixabay.com/videos/sunlight-sunbeam-tree-canopy-leaf-9491/). Quiet credits in Settings open those source pages. The web app also ships the Kokoro Heart voice, so speech can stay on the device without a separate download.

## Built with

| Area | Choice |
|------|--------|
| Interface | Flutter Material 3, Fraunces and Outfit |
| State | Provider |
| Navigation | go_router |
| Local storage | shared_preferences |
| Media | flutter_tts, audioplayers, video_player, image_picker |
| Sharing | share_plus |
| Mobile ads | google_mobile_ads, unused on web |
| Reminders | flutter_local_notifications and timezone |
| Demo hosting | GitHub Pages from `/docs` |

Requires Dart SDK `^3.6.0`. Current app version: **1.6.0**.

## Run it locally

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install), then from the repository root:

```bash
flutter pub get
flutter run -d chrome
```

Other targets:

```bash
flutter devices
flutter run -d android
flutter run -d ios
```

Web release build used for GitHub Pages:

```bash
flutter build web --release --base-href "/positive-phill/app/" --no-tree-shake-icons
```

The checked-in web demo lives in `docs/app/`. Leave `docs/index.html` in place when redeploying; that file is the landing page.

## Project layout

```text
lib/
  main.dart              Providers, mobile ads, router
  nav.dart               Routes for home, glance, stay, session, reset, favorites, settings
  theme.dart             Spacing, radius, Fraunces and Outfit, accents
  models/                Affirmations, progress, quests, backgrounds
  providers/             Theme, user, voice, quests, ritual, sanctuary audio
  screens/               Home, glance, stay, session, reset, favorites, settings
  services/              Affirmations, storage, ads, reminders, share
  widgets/               Cards, mood, streaks, board video, sheets
assets/
  affirmations/          Bundled packs
  audio/                 Sanctuary loops
  videos/                Background loops
  screenshots/           README images
docs/                    Landing page and built web app
```

## Privacy

- No accounts and no cloud sync. XP, streaks, favorites, mood, quests, and most settings stay in local storage.
- Custom board images stay on the device.
- Voice and reminders use the device’s own engines. Reminders are not scheduled on the web.
- Affirmation browsing works offline after install. Ads, studio links, the privacy page, and YouImageFlip need a network connection when those paths are used.
- On Android and iOS, Google Mobile Ads may load for a user-started rewarded pack and an optional interstitial after a completed session. Ads are not started on the web.

Full notes: [PRIVACY.md](PRIVACY.md) and the live [privacy page](https://positivephill.github.io/positive-phill/privacy.html).

Positive Phill supports everyday wellbeing. It is not a substitute for professional care.

## Near-term work

- Sign the Android release with the Play upload key before the first store upload
- Keep polishing the guided session and web video playback
- Refresh store listing and support notes as the 1.6 line settles

## Author

Built by **Phillip Mattern** ([PositivePhill](https://github.com/PositivePhill)), founder of [Possum Mattern Studios](https://possummatternstudios.com).

Portfolio: [positivephill.github.io/portfolio](https://positivephill.github.io/portfolio/)  
App contact: [possummattern@gmail.com](mailto:possummattern@gmail.com)

## License

All rights reserved. © 2026 Possum Mattern Studios.

This repository is provided for portfolio and demonstration purposes. See [LICENSE](LICENSE).
