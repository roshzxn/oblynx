#!/usr/bin/env python3
"""
Oblynx Audio Relay Host Companion
---------------------------------
Low-latency audio streaming bridge for remote audio monitoring in Oblynx.
Captures OBS Studio's audio monitoring output or system audio loopback
and streams it via HTTP (chunked MP3/AAC) to Oblynx clients on port 4456.

Zero external Python dependencies (pure standard library + ffmpeg).
Zero CPU usage when idle (audio capture starts on-demand when clients connect).
"""

import argparse
import json
import logging
import os
import platform
import queue
import shutil
import signal
import socket
import subprocess
import sys
import threading
import time
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Dict, List, Optional, Set

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
logger = logging.getLogger("audio_relay")

DEFAULT_PORT = 4456
DEFAULT_HOST = "0.0.0.0"
CHUNK_SIZE = 512


def detect_default_capture_params() -> tuple[str, str]:
    """
    Returns (ffmpeg_format, input_device) suitable for the current host OS.
    """
    system = platform.system().lower()
    if system == "linux":
        # Check if PulseAudio / PipeWire is active
        pulse_sink = os.environ.get("PULSE_SINK")
        if pulse_sink:
            return "pulse", f"{pulse_sink}.monitor"
        return "pulse", "default.monitor"
    elif system == "darwin":  # macOS
        # BlackHole or Soundflower or default AVFoundation audio device
        return "avfoundation", ":0"
    elif system == "windows":
        return "dshow", "audio=virtual-audio-capturer"
    return "pulse", "default"


class StreamBroadcaster:
    """
    Manages the FFmpeg audio capture process and distributes audio chunks
    to all actively connected HTTP clients. Captures on-demand.
    """

    def __init__(
        self,
        input_format: str,
        input_device: str,
        sample_rate: int = 48000,
        bitrate: str = "128k",
        codec: str = "mp3",
    ):
        self.input_format = input_format
        self.input_device = input_device
        self.sample_rate = sample_rate
        self.bitrate = bitrate
        self.codec = codec

        self._clients_lock = threading.Lock()
        self._clients: Set[queue.Queue] = set()
        self._process: Optional[subprocess.Popen] = None
        self._reader_thread: Optional[threading.Thread] = None
        self._running = False
        self.start_time = time.time()

    @property
    def client_count(self) -> int:
        with self._clients_lock:
            return len(self._clients)

    def register_client(self) -> queue.Queue:
        q: queue.Queue = queue.Queue(maxsize=3)
        with self._clients_lock:
            self._clients.add(q)
            count = len(self._clients)
            logger.info("Client connected. Total active listeners: %d", count)
            if count == 1 and not self._running:
                self._start_capture()
        return q

    def unregister_client(self, q: queue.Queue) -> None:
        with self._clients_lock:
            if q in self._clients:
                self._clients.remove(q)
            count = len(self._clients)
            logger.info("Client disconnected. Remaining active listeners: %d", count)
            if count == 0 and self._running:
                self._stop_capture()

    def _start_capture(self) -> None:
        if self._running:
            return
        self._running = True

        ffmpeg_bin = shutil.which("ffmpeg")
        if not ffmpeg_bin:
            logger.error("FFmpeg not found in PATH! Audio capture cannot start.")
            self._running = False
            return

        cmd = [
            ffmpeg_bin,
            "-hide_banner",
            "-loglevel", "error",
            "-nostdin",
            "-fflags", "nobuffer",
            "-flags", "low_delay",
            "-probesize", "32",
            "-analyzeduration", "0",
            "-f", self.input_format,
        ]
        if self.input_format == "pulse":
            cmd.extend(["-fragment_size", "512"])
        cmd.extend([
            "-i", self.input_device,
            "-ac", "2",
            "-ar", str(self.sample_rate),
            "-c:a", "libmp3lame" if self.codec == "mp3" else "aac",
            "-b:a", self.bitrate,
        ])
        if self.codec == "mp3":
            cmd.extend(["-reservoir", "0"])
        cmd.extend([
            "-f", "mp3" if self.codec == "mp3" else "adts",
            "-flush_packets", "1",
            "pipe:1",
        ])

        logger.info("Starting audio capture: %s", " ".join(cmd))
        try:
            self._process = subprocess.Popen(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                bufsize=0,
            )
        except Exception as e:
            logger.error("Failed to spawn ffmpeg: %s", e)
            self._running = False
            return

        self._reader_thread = threading.Thread(
            target=self._broadcast_loop,
            daemon=True,
            name="AudioBroadcasterThread",
        )
        self._reader_thread.start()

    def _broadcast_loop(self) -> None:
        logger.info("Audio broadcast loop started.")
        proc = self._process
        if not proc or not proc.stdout:
            return

        while self._running and proc.poll() is None:
            try:
                chunk = proc.stdout.read(CHUNK_SIZE)
                if not chunk:
                    break
                with self._clients_lock:
                    for q in list(self._clients):
                        try:
                            # Drop old backlog if client is falling behind live audio
                            if q.full():
                                while not q.empty():
                                    try:
                                        q.get_nowait()
                                    except queue.Empty:
                                        break
                            q.put_nowait(chunk)
                        except queue.Full:
                            pass
            except Exception as e:
                logger.debug("Error reading audio chunk: %s", e)
                break

        logger.info("Audio broadcast loop ended.")
        if proc.poll() is not None:
            stderr_out = proc.stderr.read().decode("utf-8", errors="replace") if proc.stderr else ""
            if stderr_out.strip():
                logger.warning("FFmpeg stderr: %s", stderr_out.strip())

    def _stop_capture(self) -> None:
        self._running = False
        if self._process:
            logger.info("Stopping audio capture (no active listeners).")
            try:
                self._process.terminate()
                self._process.wait(timeout=1.0)
            except Exception:
                try:
                    self._process.kill()
                except Exception:
                    pass
            self._process = None
        self._reader_thread = None

    def shutdown(self) -> None:
        with self._clients_lock:
            self._clients.clear()
        self._stop_capture()


broadcaster: Optional[StreamBroadcaster] = None


class AudioRelayHandler(BaseHTTPRequestHandler):
    """
    HTTP request handler supporting live chunked audio streaming (/stream)
    and JSON telemetry/status (/status).
    """

    def send_cors_headers(self) -> None:
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, OPTIONS, HEAD")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Range")

    def do_OPTIONS(self) -> None:
        self.send_response(HTTPStatus.NO_CONTENT)
        self.send_cors_headers()
        self.end_headers()

    def do_HEAD(self) -> None:
        path = self.path.split("?")[0]
        if path == "/stream":
            self.send_response(HTTPStatus.OK)
            self.send_cors_headers()
            self.send_header("Content-Type", "audio/mpeg")
            self.send_header("Cache-Control", "no-cache, no-store, must-revalidate")
            self.send_header("Pragma", "no-cache")
            self.end_headers()
        elif path == "/status":
            self.send_response(HTTPStatus.OK)
            self.send_cors_headers()
            self.send_header("Content-Type", "application/json")
            self.end_headers()
        else:
            self.send_response(HTTPStatus.NOT_FOUND)
            self.end_headers()

    def do_GET(self) -> None:
        path = self.path.split("?")[0]
        if path == "/stream":
            self._handle_stream()
        elif path == "/status":
            self._handle_status()
        elif path == "/devices":
            self._handle_devices()
        elif path in ("/", "/index.html"):
            self._handle_web_ui()
        else:
            self.send_response(HTTPStatus.NOT_FOUND)
            self.send_cors_headers()
            self.send_header("Content-Type", "text/plain")
            self.end_headers()
            self.wfile.write(b"Not Found")

    def _handle_status(self) -> None:
        assert broadcaster is not None
        status_data = {
            "status": "online",
            "app": "Oblynx Audio Relay",
            "version": "1.0.0",
            "clients": broadcaster.client_count,
            "device": broadcaster.input_device,
            "format": broadcaster.input_format,
            "codec": broadcaster.codec,
            "sample_rate": broadcaster.sample_rate,
            "bitrate": broadcaster.bitrate,
            "uptime_seconds": int(time.time() - broadcaster.start_time),
        }
        body = json.dumps(status_data, indent=2).encode("utf-8")
        self.send_response(HTTPStatus.OK)
        self.send_cors_headers()
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _handle_devices(self) -> None:
        devices: List[Dict[str, str]] = []
        if platform.system().lower() == "linux" and shutil.which("pactl"):
            try:
                out = subprocess.check_output(
                    ["pactl", "list", "short", "sinks"],
                    stderr=subprocess.DEVNULL,
                    text=True,
                )
                for line in out.strip().splitlines():
                    parts = line.split()
                    if len(parts) >= 2:
                        devices.append({
                            "name": parts[1],
                            "monitor": f"{parts[1]}.monitor",
                            "state": parts[4] if len(parts) > 4 else "UNKNOWN",
                        })
            except Exception as e:
                logger.debug("Failed to list pactl sinks: %s", e)

        body = json.dumps({"sinks": devices}, indent=2).encode("utf-8")
        self.send_response(HTTPStatus.OK)
        self.send_cors_headers()
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _handle_stream(self) -> None:
        assert broadcaster is not None
        # Set low-latency TCP options on client socket
        try:
            self.connection.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        except Exception:
            pass
        try:
            self.connection.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 4096)
        except Exception:
            pass

        q = broadcaster.register_client()
        try:
            self.send_response(HTTPStatus.OK)
            self.send_cors_headers()
            self.send_header("Content-Type", "audio/mpeg" if broadcaster.codec == "mp3" else "audio/aac")
            self.send_header("Cache-Control", "no-cache, no-store, must-revalidate")
            self.send_header("Pragma", "no-cache")
            self.send_header("Connection", "close")
            self.end_headers()

            while True:
                try:
                    chunk = q.get(timeout=2.0)
                    self.wfile.write(chunk)
                    self.wfile.flush()
                except queue.Empty:
                    # Keep connection alive if stream is temporarily quiet
                    continue
        except (BrokenPipeError, ConnectionResetError, ConnectionAbortedError):
            pass
        except Exception as e:
            logger.debug("Client stream connection closed: %s", e)
        finally:
            broadcaster.unregister_client(q)

    def _handle_web_ui(self) -> None:
        assert broadcaster is not None
        html = f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>Oblynx Audio Relay</title>
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <style>
    body {{
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
      background: #0f172a;
      color: #f8fafc;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      min-height: 100vh;
      margin: 0;
      padding: 20px;
      box-sizing: border-box;
    }}
    .card {{
      background: #1e293b;
      border: 1px solid #334155;
      border-radius: 16px;
      padding: 32px;
      max-width: 520px;
      width: 100%;
      box-shadow: 0 10px 25px rgba(0,0,0,0.5);
    }}
    h1 {{
      margin-top: 0;
      font-size: 24px;
      display: flex;
      align-items: center;
      gap: 10px;
    }}
    .badge {{
      display: inline-block;
      padding: 4px 10px;
      border-radius: 12px;
      font-size: 12px;
      font-weight: 600;
      background: #059669;
      color: #ecfdf5;
    }}
    audio {{
      width: 100%;
      margin: 20px 0;
    }}
    .info {{
      background: #0f172a;
      border-radius: 8px;
      padding: 12px 16px;
      font-family: monospace;
      font-size: 13px;
      line-height: 1.6;
      color: #94a3b8;
    }}
    .steps {{
      margin-top: 24px;
      font-size: 14px;
      color: #cbd5e1;
      line-height: 1.5;
    }}
    .steps ol {{
      padding-left: 20px;
      margin-top: 8px;
    }}
    .steps li {{
      margin-bottom: 6px;
    }}
  </style>
</head>
<body>
  <div class="card">
    <h1>
      <span>🎧 Oblynx Audio Relay</span>
      <span class="badge">LIVE</span>
    </h1>
    <p style="color: #94a3b8; font-size: 14px;">
      Low-latency audio monitoring stream for Oblynx.
    </p>

    <audio controls preload="none" src="/stream"></audio>

    <div class="info">
      <div><strong>Status:</strong> Online (Port {self.server.server_port})</div>
      <div><strong>Active Listeners:</strong> {broadcaster.client_count}</div>
      <div><strong>Capture Device:</strong> {broadcaster.input_device}</div>
      <div><strong>Codec:</strong> {broadcaster.codec.upper()} @ {broadcaster.bitrate}</div>
    </div>

    <div class="steps">
      <strong>How to monitor in OBS:</strong>
      <ol>
        <li>Open OBS Studio &gt; <em>Settings</em> &gt; <em>Audio</em> &gt; <em>Advanced</em>.</li>
        <li>Set <em>Monitoring Device</em> to your default playback device.</li>
        <li>Right click any Audio Mixer slider &gt; <em>Advanced Audio Properties</em>.</li>
        <li>Change <em>Audio Monitoring</em> to <strong>Monitor and Output</strong>.</li>
      </ol>
    </div>
  </div>
</body>
</html>
"""
        body = html.encode("utf-8")
        self.send_response(HTTPStatus.OK)
        self.send_cors_headers()
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, format: str, *args) -> None:
        # Suppress noisy periodic HTTP access logs
        if "GET /stream" in (args[0] if args else ""):
            return
        logger.debug("%s - %s", self.address_string(), format % args)


def main() -> None:
    global broadcaster

    default_fmt, default_dev = detect_default_capture_params()

    parser = argparse.ArgumentParser(description="Oblynx Audio Relay Companion")
    parser.add_argument("--port", type=int, default=DEFAULT_PORT, help="Port to listen on (default: 4456)")
    parser.add_argument("--host", type=str, default=DEFAULT_HOST, help="Host/IP to bind (default: 0.0.0.0)")
    parser.add_argument("--format", type=str, default=default_fmt, help=f"FFmpeg input format (default: {default_fmt})")
    parser.add_argument("--device", type=str, default=default_dev, help=f"FFmpeg input device (default: {default_dev})")
    parser.add_argument("--codec", type=str, choices=["mp3", "aac"], default="mp3", help="Audio codec (default: mp3)")
    parser.add_argument("--bitrate", type=str, default="128k", help="Audio bitrate (default: 128k)")
    parser.add_argument("--rate", type=int, default=48000, help="Audio sample rate (default: 48000)")
    args = parser.parse_args()

    broadcaster = StreamBroadcaster(
        input_format=args.format,
        input_device=args.device,
        sample_rate=args.rate,
        bitrate=args.bitrate,
        codec=args.codec,
    )

    server = ThreadingHTTPServer((args.host, args.port), AudioRelayHandler)
    logger.info("Oblynx Audio Relay server listening on http://%s:%d", args.host, args.port)
    logger.info("Audio stream endpoint: http://%s:%d/stream", args.host, args.port)
    logger.info("Default capture device: [%s] %s", args.format, args.device)

    def sig_handler(signum, frame):
        logger.info("Shutdown signal received. Stopping server...")
        broadcaster.shutdown()
        threading.Thread(target=server.shutdown).start()

    signal.signal(signal.SIGINT, sig_handler)
    signal.signal(signal.SIGTERM, sig_handler)

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        broadcaster.shutdown()
        server.server_close()
        logger.info("Oblynx Audio Relay server stopped.")


if __name__ == "__main__":
    main()
