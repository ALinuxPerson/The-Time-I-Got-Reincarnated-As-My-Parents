import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Loops the track for the current age and crossfades when the era changes.
class GameplayMusic {
  static const _volume = 0.37;
  static const _fadeSteps = 16;
  static const _fadeInterval = Duration(milliseconds: 40);

  AudioPlayer? _player;
  String? _loadedTrack;
  String? _requestedTrack;
  bool _playing = false;
  bool _active = false;
  bool _disposed = false;
  Future<void> _pending = Future<void>.value();

  void update({required int? age, required bool active}) {
    final track = switch (age) {
      null => null,
      <= 5 => 'fallen-down-reprise',
      <= 10 => 'home',
      <= 13 => 'snowy',
      <= 17 => 'waterfall',
      <= 23 => 'its-raining-somewhere-else',
      _ => 'the-choice',
    };
    if (_disposed || (_requestedTrack == track && _active == active)) return;
    _requestedTrack = track;
    _active = active;
    _queueUpdate();
  }

  void dispose() {
    _disposed = true;
    _queueUpdate();
  }

  bool _matches(String? track) =>
      !_disposed && _active && _requestedTrack == track;

  void _queueUpdate() {
    // Keep native operations ordered while an asset is loading or fading.
    _pending = _pending.then((_) async {
      try {
        await _sync();
      } catch (error) {
        debugPrint('Gameplay music unavailable: $error');
      }
    });
  }

  Future<void> _sync() async {
    final player = _player;
    final track = _requestedTrack;
    if (_disposed) {
      _clearTrack();
    } else if (!_active) {
      if (player != null && _playing) {
        await player.pause();
        _playing = false;
      }
    } else if (track == null) {
      if (player != null && _playing) await _fade(null, outgoing: player);
      if (_matches(null)) _clearTrack();
    } else if (player != null && track == _loadedTrack) {
      if (player.volume != _volume) await player.setVolume(_volume);
      if (_matches(track) && !_playing) {
        await player.resume();
        _playing = true;
      }
    } else {
      await _startTrack(track);
    }
  }

  Future<void> _startTrack(String track) async {
    final previous = _player;
    final outgoing = _playing ? previous : null;
    final incoming = AudioPlayer()..positionUpdater = null;

    try {
      await incoming.setReleaseMode(ReleaseMode.loop);
      await incoming.setVolume(0);
      await incoming.setSource(AssetSource('audio/gameplay/$track.mp3'));
      if (!_matches(track)) return;
      await incoming.resume();
      if (!_matches(track)) return;

      _loadedTrack = track;
      _player = incoming;
      _playing = true;
      await _fade(track, outgoing: outgoing, incoming: incoming);
    } finally {
      _disposePlayer(_player == incoming ? previous : incoming);
    }
  }

  Future<void> _fade(
    String? track, {
    AudioPlayer? outgoing,
    AudioPlayer? incoming,
  }) async {
    final startVolume = outgoing?.volume ?? 0;
    final interval = incoming == null
        ? const Duration(milliseconds: 25)
        : _fadeInterval;
    for (var step = 1; step <= _fadeSteps; step++) {
      await Future<void>.delayed(interval);
      if (!_matches(track)) return;
      final progress = step / _fadeSteps;
      await Future.wait<void>([
        if (outgoing != null) outgoing.setVolume(startVolume * (1 - progress)),
        if (incoming != null) incoming.setVolume(_volume * progress),
      ]);
    }
  }

  void _clearTrack() {
    final player = _player;
    _player = null;
    _loadedTrack = null;
    _playing = false;
    _disposePlayer(player);
  }

  void _disposePlayer(AudioPlayer? player) {
    if (player == null) return;
    // A retired player's event stream can close independently of the next fade.
    unawaited(
      player.dispose().catchError((Object error) {
        debugPrint('Gameplay music cleanup failed: $error');
      }),
    );
  }
}
