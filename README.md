<p align="center">
  <img src="fastlane/metadata/play/en-US/images/featureGraphic.png" alt="Oblynx - OBS Studio Remote" width="100%">
</p>

<h1 align="center">Oblynx</h1>
<p align="center"><b>The Modern, Open-Source Companion and Remote Control for OBS Studio</b></p>

<p align="center">
  <a href="https://github.com/roshzxn/oblynx"><img src="https://img.shields.io/badge/GitHub-roshzxn%2Foblynx-blue?style=for-the-badge&logo=github" alt="GitHub"></a>
  <a href="https://obsproject.com/"><img src="https://img.shields.io/badge/OBS_WebSocket-v5.0+-0A84FF?style=for-the-badge&logo=obsstudio&logoColor=white" alt="OBS WebSocket v5"></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Built_With-Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Built with Flutter"></a>
  <a href="LICENSE.md"><img src="https://img.shields.io/badge/License-GPL_v3-green.svg?style=for-the-badge" alt="License: GPL v3"></a>
</p>

<p align="center">
  <a href="#key-features"><b>Features</b></a> •
  <a href="#quick-start"><b>Quick Start</b></a> •
  <a href="#audio-relay-companion"><b>Audio Relay</b></a> •
  <a href="#build-from-source"><b>Build Guide</b></a> •
  <a href="#license"><b>License</b></a>
</p>

---

## Overview

**Oblynx** gives you complete, untethered wireless control over your [OBS Studio](https://obsproject.com/) setup directly from your mobile phone, tablet, or desktop. Built with **Flutter**, it connects seamlessly via **OBS WebSocket v5** to manage scenes, mix audio, monitor real-time stream health, and interact with multi-platform streaming chats.

**100% Free & Open Source:** All features are unlocked out of the box with zero subscriptions, no in-app purchases, no locked gates, and no advertisements.

---

## Screenshots

<p align="center">
  <img src="fastlane/screenshots/en-US/iphone69_1_hero.png" width="13.8%" alt="Live Control">
  <img src="fastlane/screenshots/en-US/iphone69_2_control-room.png" width="13.8%" alt="Studio Mode">
  <img src="fastlane/screenshots/en-US/iphone69_3_mixer.png" width="13.8%" alt="Audio Mixer">
  <img src="fastlane/screenshots/en-US/iphone69_4_chat.png" width="13.8%" alt="Live Chat">
  <img src="fastlane/screenshots/en-US/iphone69_5_stats.png" width="13.8%" alt="Telemetry Stats">
  <img src="fastlane/screenshots/en-US/iphone69_6_anywhere.png" width="13.8%" alt="Responsive Layout">
  <img src="fastlane/screenshots/en-US/iphone69_7_custom.png" width="13.8%" alt="Custom Themes">
</p>

---

## Key Features

### 🎛️ Full Broadcast Production Control
- **Scene Management:** Switch scenes instantly, trigger transitions, and toggle source visibility.
- **Studio Mode & T-Bar:** Fine-tune transitions with Preview & Program views and an interactive manual **T-Bar Crossfader**.
- **Audio Mixer:** Accurate real-time dB peak volume meters, volume faders, audio sync offsets, and one-tap mute toggles.
- **Output Control:** Live status and toggling for **Streaming**, **Recording**, **Virtual Camera**, and **Replay Buffer**.
- **Multi-Canvas Support:** Native support for OBS 32.1+ extra canvases (including Aitum Vertical).

### 📱 Tactile Stream Deck & Action Deck
- **Macro Grid:** Transform your phone or tablet into a tactile control surface.
- **Action Triggers:** Execute scene switches, audio mute toggles, recording/streaming controls, and transitions in a single tap.
- **Visual Customization:** Configure custom colors, icons, and live scene thumbnails.
- **Switch Protection:** Prevent accidental live scene switches during high-stakes broadcasts.

### 🎧 Low-Latency Audio Relay Companion
- **Wireless Audio Monitoring:** Listen to your OBS audio mix or monitoring output directly on your phone or headphones with **sub-40ms latency**.
- **Zero Configuration:** Included standalone Python companion (`tool/audio_relay`) auto-discovers your network and streams chunked audio over HTTP with `TCP_NODELAY`.
- **Low Overhead:** Native PulseAudio/PipeWire loopback on Linux, CoreAudio/BlackHole on macOS, and WASAPI on Windows; shuts down FFmpeg capture when idle.

### 📊 Real-Time Telemetry & 120Hz Display
- **Live Performance Dashboard:** Interactive telemetry charts tracking CPU load, memory utilization, output bitrate, and dropped frames.
- **Ultra-Smooth UI:** Built-in platform channel unlocks **120Hz high refresh rate** on supported Android and iOS devices.
- **Stream Health Alerts:** Real-time health pills and modal alerts notify you immediately if frames start dropping or CPU spikes.

### 💬 Multi-Platform Native Chat
- **Unified Timeline:** Read and chat on **Twitch**, **YouTube**, and **Kick** simultaneously using native APIs (Twitch EventSub, YouTube gRPC `liveChatMessages.streamList`, and Kick Pusher).
- **Emotes & Badges:** Full support for 7TV, BTTV, and FFZ third-party emotes, animated emotes, and platform badges.
- **Chat TTS:** Reads chat messages aloud using on-device text-to-speech with spam collapsing and multi-language detection.
- **Pocket Moderation:** Delete messages, timeout offenders, and issue bans directly from the chat feed.

### 🎨 Curated Design & Tablet First
- **Glassmorphic Navigation:** Floating frosted-glass capsule tab bar.
- **Curated Themes:** Built-in high-contrast and OLED dark themes, plus an integrated custom theme designer.
- **Adaptive Layouts:** Seamlessly adapts between a compact phone cockpit, tablet split-view, and widescreen landscape multi-view.

---

## Quick Start

### 1. Enable WebSocket in OBS Studio
1. Open **OBS Studio** (v28.0 or newer).
2. Go to **Tools** → **WebSocket Server Settings**.
3. Check **Enable WebSocket server**.
4. Note down the **Server Port** (default: `4455`) and the **Server Password** (if authentication is enabled).

### 2. Connect Oblynx
1. Connect your device (phone, tablet, or PC) to the same local network as the OBS host.
2. Launch **Oblynx**.
3. Use **Auto-Discovery** to find your OBS machine automatically, or tap **Manual Connect** to enter the IP address and password.

---

## Audio Relay Companion

To enable wireless live audio monitoring in Oblynx:

1. Ensure `python3` and `ffmpeg` are installed on your host computer:
   ```bash
   # Linux (Ubuntu/Debian)
   sudo apt install ffmpeg python3
   
   # macOS
   brew install ffmpeg
   ```
2. Start the relay companion from the repository root:
   ```bash
   ./tool/audio_relay/start.sh
   ```
   *(Or run directly with `python3 tool/audio_relay/audio_relay.py`)*
3. In Oblynx, tap the **Headphone Monitor** icon in the dashboard or audio mixer to start listening live!

---

## Build from Source

Oblynx is built with Flutter. Follow the steps below to compile it locally:

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.12+ recommended)
- Android Studio / Xcode / Linux build essentials (depending on target platform)

### Build Instructions
```bash
# 1. Clone the repository
git clone https://github.com/roshzxn/oblynx.git
cd oblynx

# 2. Install dependencies
flutter pub get

# 3. (Optional) Run code generation if modifying MobX stores or Hive models
dart run build_runner build --delete-conflicting-outputs

# 4. Launch the application
flutter run
```

### Running Tests
```bash
flutter test
```

---

## Contributing

Contributions, bug reports, and feature suggestions are always welcome!
Feel free to open an issue or submit a pull request on [GitHub Issues](https://github.com/roshzxn/oblynx/issues).

---

## License

Created and maintained by **[roshzxn](https://github.com/roshzxn)**.

Released under the **[GNU General Public License v3.0 (GPL-3.0)](LICENSE.md)**.
