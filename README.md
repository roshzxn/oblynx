<p align="center">
  <img src="fastlane/metadata/play/en-US/images/featureGraphic.png" alt="Oblynx - Your OBS, in your pocket." width="100%">
</p>

<h3 align="center">The open source remote for OBS Studio, on iPhone, iPad and Android.</h3>

<p align="center">
  <img src="https://img.shields.io/badge/OBS_WebSocket-v5-0A84FF" alt="OBS WebSocket v5">
  <img src="https://img.shields.io/badge/built_with-Flutter-02569B?logo=flutter" alt="Built with Flutter">
  <a href="LICENSE.md"><img src="https://img.shields.io/github/license/oblynx/oblynx?color=555" alt="License"></a>
</p>

<p align="center">
  <a href="https://github.com/oblynx/oblynx"><b>GitHub</b></a> ·
  <a href="#preparation"><b>Setup</b></a> ·
  <a href="#build-it-yourself"><b>Build</b></a> ·
  <a href="https://github.com/oblynx/oblynx/issues"><b>Issues</b></a>
</p>

<p align="center"><img src="fastlane/screenshots/en-US/iphone69_1_hero.png" width="14.2%" alt="Your OBS, in your pocket"><img src="fastlane/screenshots/en-US/iphone69_2_control-room.png" width="14.2%" alt="Your control room"><img src="fastlane/screenshots/en-US/iphone69_3_mixer.png" width="14.2%" alt="Every fader, every source"><img src="fastlane/screenshots/en-US/iphone69_4_chat.png" width="14.2%" alt="All your chats, one feed"><img src="fastlane/screenshots/en-US/iphone69_5_stats.png" width="14.2%" alt="Know how it went"><img src="fastlane/screenshots/en-US/iphone69_6_anywhere.png" width="14.2%" alt="Built for the big screen too"><img src="fastlane/screenshots/en-US/iphone69_7_custom.png" width="14.2%" alt="Make it yours"></p>

<details>
<summary><b>On iPad</b></summary>
<br>
<p align="center"><img src="fastlane/screenshots/en-US/ipad13_1_hero.png" width="24.9%" alt="Your OBS, in your pocket"><img src="fastlane/screenshots/en-US/ipad13_2_control-room.png" width="24.9%" alt="Your control room"><img src="fastlane/screenshots/en-US/ipad13_3_mixer.png" width="24.9%" alt="Every fader, every source"><img src="fastlane/screenshots/en-US/ipad13_4_chat.png" width="24.9%" alt="All your chats, one feed"><br><img src="fastlane/screenshots/en-US/ipad13_5_stats.png" width="24.9%" alt="Know how it went"><img src="fastlane/screenshots/en-US/ipad13_6_anywhere.png" width="24.9%" alt="Your pocket cockpit"><img src="fastlane/screenshots/en-US/ipad13_7_custom.png" width="24.9%" alt="Make it yours"></p>
</details>

> [!NOTE]
> Oblynx is an unofficial app. It is not affiliated with [OBS Studio](https://github.com/obsproject/obs-studio) or the OBS Project. Forked and rebranded from [OBS Blade](https://github.com/Kounex/obs_blade).

## Run your whole show from your phone

Oblynx connects to OBS Studio over your network, so you can switch scenes, mix audio, watch your stream health and keep up with chat without leaving your game or your camera. It's built for phones and tablets alike: a focused cockpit on the phone, side-by-side layouts on the big screen.

<table>
<tr>
<th width="50%">Free, forever</th>
<th width="50%">Oblynx Pro</th>
</tr>
<tr>
<td valign="top">

- **Go live:** start and stop your stream, recording, replay buffer and virtual camera
- **Scenes:** switch scenes, with Studio Mode and transitions, and show or hide any source
- **Audio:** mix with live volume meters, or mute in one tap
- **Preview:** watch a live preview of the current scene
- **Canvases** (OBS 32.1+): browse vertical and extra canvases, and run Aitum Vertical's own stream, recording and replay buffer
- **Control:** switch profiles and scene collections, trigger hotkeys
- **Stream health:** FPS, CPU, bitrate and dropped frames, live
- **Statistics:** look back on every past stream and recording
- **Chat:** Twitch, YouTube, Kick and Owncast in their own tab, or next to your controls while you're live
- **Your layout:** arrange the dashboard your way

</td>
<td valign="top">

- **Every chat, one place:** native Twitch, Kick and YouTube chat, on their own or merged into one live timeline where replies land on the right platform
- **Chat that keeps up:** 7TV, BTTV and FFZ emotes, an emote picker, autocomplete, role badges, highlights, mute words and search
- **Never miss a supporter:** an activity feed for your own channels, with follows, subs, raids, cheers, Super Chats and KICKs in one list and a to-thank queue for shout-outs
- **Hear your chat:** messages read out loud while you play, in each message's own language if you like
- **Moderate from your pocket:** delete, timeout and ban on every platform, plus AutoMod, unban requests and chat modes on Twitch
- **Your own themes:** design custom color themes for the whole app

Monthly, yearly or a one-time lifetime unlock.

</td>
</tr>
</table>

## Get the app

| Where | What you get |
|---|---|
| [App Store](https://apps.apple.com/app/obs-blade/id1523915884) | The current release for iPhone and iPad ![App Store version](https://img.shields.io/itunes/v/1523915884?label=&color=FF4654) |
## Preparation

Oblynx talks to OBS Studio through the **OBS WebSocket** server.

1. **OBS Studio 28 or newer** ships with OBS WebSocket built in. Older versions need the [obs-websocket](https://github.com/obsproject/obs-websocket/releases) plugin, **version 5.x or newer** (upgrading OBS Studio is the better route).
2. In OBS, open **Tools → WebSocket Server Settings**, tick **Enable WebSocket server**, and note the port (default `4455`) and the password if authentication is on.
3. Put your phone or tablet on the **same network** as the computer running OBS.
4. Open Oblynx. Autodiscovery finds running OBS instances on its own. You can also type in the computer's [local IP address](https://www.whatismybrowser.com/detect/what-is-my-local-ip-address) or a domain name.

> [!TIP]
> Can't connect? Check that the port isn't blocked by the computer's firewall, and that both devices really are on the same network (guest Wi-Fi often isolates devices).

## Build it yourself

Oblynx is a [Flutter](https://flutter.dev) app. Install Flutter by following the [official guide](https://docs.flutter.dev/get-started/install) and make sure your target platform shows up as ready:

```bash
flutter doctor -v
```

Then fetch the dependencies and run it:

```bash
flutter pub get
flutter run
```

Generated code (MobX stores, Hive adapters, freezed models) is checked in. If you change any of those sources, regenerate it:

```bash
dart run build_runner build --delete-conflicting-outputs
```

**Contributing:** issues and pull requests are welcome.

## Feedback

Found a bug or have an idea? Please open an issue on GitHub.

## License

Oblynx is licensed under the [GNU GPL v3](LICENSE.md). Forked from [OBS Blade](https://github.com/Kounex/obs_blade).
