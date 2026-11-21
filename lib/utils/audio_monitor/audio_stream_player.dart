import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../general_helper.dart';

/// Cross-platform player for live audio monitoring HTTP streams.
///
/// On mobile (Android & iOS), delegates to the native platform channel
/// (`com.oblynx.app/audio_monitor`) using Android MediaPlayer and iOS AVPlayer.
/// On desktop (Linux/macOS/Windows), runs a low-latency `ffplay` / `mpv` process.
abstract class AudioStreamPlayer {
  Future<void> play(String streamUrl, {double volume = 1.0});
  Future<void> setVolume(double volume);
  Future<void> stop();
  void dispose();

  factory AudioStreamPlayer.create() {
    if (kIsWeb) {
      return NoOpAudioStreamPlayer();
    }
    // Check if running in a unit/widget test environment
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return NoOpAudioStreamPlayer();
    }
    if (Platform.isAndroid || Platform.isIOS) {
      return PlatformChannelAudioPlayer();
    }
    return DesktopProcessAudioPlayer();
  }
}

/// No-op implementation for web or test environments.
class NoOpAudioStreamPlayer implements AudioStreamPlayer {
  String? activeUrl;
  double currentVolume = 1.0;
  bool isPlaying = false;

  @override
  Future<void> play(String streamUrl, {double volume = 1.0}) async {
    activeUrl = streamUrl;
    currentVolume = volume;
    isPlaying = true;
  }

  @override
  Future<void> setVolume(double volume) async {
    currentVolume = volume;
  }

  @override
  Future<void> stop() async {
    isPlaying = false;
    activeUrl = null;
  }

  @override
  void dispose() {
    isPlaying = false;
  }
}

/// Mobile platform channel implementation using native media frameworks.
class PlatformChannelAudioPlayer implements AudioStreamPlayer {
  static const MethodChannel _channel = MethodChannel(
    'com.oblynx.app/audio_monitor',
  );

  @override
  Future<void> play(String streamUrl, {double volume = 1.0}) async {
    try {
      await _channel.invokeMethod<void>('play', {
        'url': streamUrl,
        'volume': volume.clamp(0.0, 1.0),
      });
    } on MissingPluginException catch (e) {
      GeneralHelper.logFailure(
        'AudioMonitor plugin channel missing on this platform',
        e,
      );
    } catch (e) {
      GeneralHelper.logFailure('AudioMonitor play error', e);
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    try {
      await _channel.invokeMethod<void>('setVolume', {
        'volume': volume.clamp(0.0, 1.0),
      });
    } catch (e) {
      GeneralHelper.logFailure('AudioMonitor setVolume error', e);
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (e) {
      GeneralHelper.logFailure('AudioMonitor stop error', e);
    }
  }

  @override
  void dispose() {
    stop();
  }
}

/// Desktop process implementation using ffplay or mpv for low-latency streaming.
class DesktopProcessAudioPlayer implements AudioStreamPlayer {
  Process? _process;
  String? _lastUrl;
  double _volume = 1.0;

  @override
  Future<void> play(String streamUrl, {double volume = 1.0}) async {
    await stop();
    _lastUrl = streamUrl;
    _volume = volume.clamp(0.0, 1.0);
    final volInt = (_volume * 100).round();

    try {
      // Try ffplay first (standard with ffmpeg suite)
      _process = await Process.start('ffplay', [
        '-nodisp',
        '-autoexit',
        '-loglevel',
        'quiet',
        '-fflags',
        'nobuffer',
        '-flags',
        'low_delay',
        '-probesize',
        '32',
        '-analyzeduration',
        '0',
        '-volume',
        '$volInt',
        streamUrl,
      ]);
    } catch (_) {
      try {
        // Fallback to mpv
        _process = await Process.start('mpv', [
          '--no-video',
          '--profile=low-latency',
          '--volume=$volInt',
          streamUrl,
        ]);
      } catch (e) {
        GeneralHelper.logFailure(
          'Desktop audio playback failed (neither ffplay nor mpv found)',
          e,
        );
      }
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    // On desktop processes that don't have interactive IPC, if active, update process
    if (_process != null && _lastUrl != null) {
      // Quick restart with new volume
      await play(_lastUrl!, volume: _volume);
    }
  }

  @override
  Future<void> stop() async {
    if (_process != null) {
      try {
        _process!.kill(ProcessSignal.sigterm);
      } catch (_) {}
      _process = null;
    }
    _lastUrl = null;
  }

  @override
  void dispose() {
    stop();
  }
}
