# Oblynx Audio Relay Companion 🎧

Low-latency live audio streaming bridge for remote audio monitoring in **Oblynx**.

Streams OBS Studio's audio monitoring output or system audio loopback to Oblynx mobile and desktop clients over local Wi-Fi or LAN.

---

## Features

- **Low Latency:** Tuned for real-time live monitoring ($<40\text{ms}$ latency) using chunked MP3/AAC audio over HTTP.
- **Zero Idle CPU:** Audio capture runs on-demand. When no clients are listening, the FFmpeg process is automatically stopped (0% CPU).
- **Zero Third-Party Python Dependencies:** Runs using Python standard library (`http.server`, `subprocess`) + `ffmpeg`.
- **Cross-Platform:**
  - **Linux:** Native PulseAudio / PipeWire monitor sink loopback (`default.monitor`).
  - **macOS:** BlackHole / Soundflower / AVFoundation.
  - **Windows:** WASAPI loopback / virtual audio capturer.
- **Auto-Discovery Ready:** Accessible at `http://<obs_host>:4456/stream` and reports telemetry via `http://<obs_host>:4456/status`.

---

## Quick Start

### 1. Requirements

- Python 3.8+
- FFmpeg (e.g., `sudo apt install ffmpeg` on Ubuntu/Debian, `brew install ffmpeg` on macOS)

### 2. Start the Relay

Run from the repository root:

```bash
./tool/audio_relay/start.sh
```

Or run directly with Python:

```bash
python3 tool/audio_relay/audio_relay.py
```

Options:
- `--port 4456`: Custom port (default: `4456`).
- `--host 0.0.0.0`: Interface to bind (default: `0.0.0.0`).
- `--device <name>`: Specific input device (e.g., `default.monitor` or virtual sink).
- `--codec mp3`: Audio codec (`mp3` or `aac`, default: `mp3`).
- `--bitrate 128k`: Audio bitrate (default: `128k`).

### 3. Configure OBS Studio

1. In OBS Studio, open **Settings** > **Audio** > **Advanced**.
2. Verify **Monitoring Device** is set to **Default** (or your preferred monitor output).
3. In the OBS Audio Mixer, right-click any audio slider (or click the gear icon) and select **Advanced Audio Properties**.
4. Set **Audio Monitoring** for the sources you want to hear to **Monitor and Output** (or *Monitor Only*).

### 4. Listen in Oblynx

1. Open Oblynx and connect to OBS.
2. In the Dashboard header or Audio Mixer, tap the **Headphone Monitor** icon.
3. Oblynx automatically connects to `http://<obs_host>:4456/stream` and plays real-time monitoring audio directly through your device's speakers or headphones!
