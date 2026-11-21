#!/usr/bin/env bash
set -e

# Oblynx Audio Relay Launcher
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Check python3
if ! command -v python3 >/dev/null 2>&1; then
    echo "[!] python3 is required to run the Oblynx Audio Relay."
    exit 1
fi

# Check ffmpeg
if ! command -v ffmpeg >/dev/null 2>&1; then
    echo "[!] ffmpeg is required to capture and stream audio."
    echo "    Install ffmpeg via your package manager (e.g., sudo apt install ffmpeg / brew install ffmpeg)."
    exit 1
fi

chmod +x "${SCRIPT_DIR}/audio_relay.py"
exec python3 "${SCRIPT_DIR}/audio_relay.py" "$@"
