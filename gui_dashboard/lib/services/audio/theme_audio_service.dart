import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Optional, locally bundled sound effects for the ULTRAKILL visual style.
///
/// Audio assets are original PCM/WAV effects encoded as text so they remain
/// reviewable in Git and can be loaded consistently on all Flutter targets.
class HWControlThemeAudioService {
  HWControlThemeAudioService({AudioPlayer? player})
      : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  bool _enabled = false;
  bool _muted = false;
  bool _disposed = false;
  double _masterVolume = 0.75;
  final Map<String, DateTime> _lastPlayedAt = <String, DateTime>{};

  static const Map<String, String> _eventAssets = <String, String>{
    'app.startup':
        'assets/themes/ultrakill/audio/startup.wav.b64',
    'menu.open':
        'assets/themes/ultrakill/audio/select.wav.b64',
    'menu.select':
        'assets/themes/ultrakill/audio/select.wav.b64',
    'action.success':
        'assets/themes/ultrakill/audio/confirm.wav.b64',
    'action.failed':
        'assets/themes/ultrakill/audio/error.wav.b64',
    'system.warning':
        'assets/themes/ultrakill/audio/error.wav.b64',
    'bridge.connected':
        'assets/themes/ultrakill/audio/bridge_online.wav.b64',
    'bridge.disconnected':
        'assets/themes/ultrakill/audio/bridge_offline.wav.b64',
    'diagnostics.completed':
        'assets/themes/ultrakill/audio/confirm.wav.b64',
    'game_mode.enabled':
        'assets/themes/ultrakill/audio/confirm.wav.b64',
    'game_mode.disabled':
        'assets/themes/ultrakill/audio/select.wav.b64',
  };

  static const Map<String, int> _cooldownsMs = <String, int>{
    'app.startup': 1500,
    'menu.open': 90,
    'menu.select': 75,
    'action.success': 180,
    'action.failed': 350,
    'system.warning': 700,
    'bridge.connected': 1200,
    'bridge.disconnected': 1200,
    'diagnostics.completed': 800,
  };

  bool get enabled => _enabled;
  bool get muted => _muted;
  double get masterVolume => _masterVolume;

  Future<void> configure({
    required bool enabled,
    bool? muted,
    double? masterVolume,
  }) async {
    if (_disposed) return;
    _enabled = enabled;
    if (muted != null) _muted = muted;
    if (masterVolume != null) {
      _masterVolume = masterVolume.clamp(0.0, 1.0).toDouble();
    }
    if (!_enabled || _muted) {
      await stop();
    }
  }

  Future<void> setMuted(bool value) async {
    if (_disposed) return;
    _muted = value;
    if (value) await stop();
  }

  Future<void> setMasterVolume(double value) async {
    if (_disposed) return;
    _masterVolume = value.clamp(0.0, 1.0).toDouble();
  }

  Future<void> playEvent(
    String eventId, {
    double gain = 1.0,
    bool bypassCooldown = false,
  }) async {
    if (_disposed || !_enabled || _muted || _masterVolume <= 0) return;
    final asset = _eventAssets[eventId];
    if (asset == null) return;

    final now = DateTime.now();
    final previous = _lastPlayedAt[eventId];
    final cooldown = _cooldownsMs[eventId] ?? 250;
    if (!bypassCooldown &&
        previous != null &&
        now.difference(previous).inMilliseconds < cooldown) {
      return;
    }
    _lastPlayedAt[eventId] = now;

    try {
      final encoded = await rootBundle.loadString(asset);
      final bytes = base64Decode(encoded.trim());
      if (!_isPcmWave(bytes)) return;

      await _player.stop();
      await _player.play(
        BytesSource(bytes, mimeType: 'audio/wav'),
        volume: (_masterVolume * gain.clamp(0.0, 1.0))
            .clamp(0.0, 1.0)
            .toDouble(),
      );
    } catch (_) {
      // Audio is decorative: an unavailable audio backend must never affect
      // hardware monitoring, fan control, diagnostics, or application startup.
    }
  }

  bool _isPcmWave(List<int> bytes) {
    if (bytes.length < 44) return false;
    return bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x41 &&
        bytes[10] == 0x56 &&
        bytes[11] == 0x45 &&
        bytes[20] == 1 &&
        bytes[21] == 0;
  }

  Future<void> stop() async {
    if (_disposed) return;
    try {
      await _player.stop();
    } catch (_) {
      // Best-effort cleanup.
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      await _player.stop();
      await _player.dispose();
    } catch (_) {
      // Best-effort cleanup during application shutdown.
    }
  }
}
