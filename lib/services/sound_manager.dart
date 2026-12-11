import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

enum OscillatorWave { sine, sawtooth, triangle, square }

class _ToneVoice {
  final OscillatorWave wave;
  final double startFreq;
  final double endFreq;
  final double startTime;
  final double duration;
  final double freqRampDuration;
  final double startGain;
  final double endGain;
  final bool exponentialFreq;

  const _ToneVoice({
    required this.wave,
    required this.startFreq,
    required this.endFreq,
    this.startTime = 0.0,
    required this.duration,
    double? freqRampDuration,
    required this.startGain,
    required this.endGain,
    this.exponentialFreq = true,
  }) : freqRampDuration = freqRampDuration ?? duration;
}

class SoundManager {
  bool muted = false;
  bool enabledInTests = false;

  final Map<String, Uint8List> _wavCache = {};
  final List<AudioPlayer> _pool = [];
  int _poolIndex = 0;
  bool _poolDisposed = false;

  void _playVoices(String key, List<_ToneVoice> voices) {
    if (muted || _poolDisposed) return;

    final wavBytes = _wavCache.putIfAbsent(key, () => _synthesizeWav(voices));
    _playWavBytes(wavBytes);
  }

  Future<void> _playWavBytes(Uint8List bytes) async {
    try {
      if (_pool.length < 4) {
        final player = AudioPlayer();
        await player.setReleaseMode(ReleaseMode.stop);
        _pool.add(player);
      }
      final player = _pool[_poolIndex % _pool.length];
      _poolIndex = (_poolIndex + 1) % _pool.length;
      await player.stop();
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (_) {
      // Ignore audio hardware/plugin errors in headless test environments
    }
  }

  static Uint8List _synthesizeWav(List<_ToneVoice> voices) {
    const sampleRate = 22050;
    var totalDuration = 0.05;
    for (final v in voices) {
      totalDuration = max(totalDuration, v.startTime + v.duration);
    }

    final numSamples = (totalDuration * sampleRate).ceil();
    final samples = Float64List(numSamples);

    for (final v in voices) {
      final startSample = (v.startTime * sampleRate).round();
      final endSample = min(
        numSamples,
        ((v.startTime + v.duration) * sampleRate).round(),
      );
      var phase = 0.0;

      for (var i = startSample; i < endSample; i++) {
        final localT = (i - startSample) / sampleRate;
        final freqProgress = (localT / v.freqRampDuration).clamp(0.0, 1.0);
        final gainProgress = (localT / v.duration).clamp(0.0, 1.0);

        final double freq;
        if (v.exponentialFreq && v.startFreq > 0 && v.endFreq > 0) {
          freq = v.startFreq * pow(v.endFreq / v.startFreq, freqProgress);
        } else {
          freq = v.startFreq + (v.endFreq - v.startFreq) * freqProgress;
        }

        final safeEndGain = max(0.0001, v.endGain);
        final gain =
            v.startGain * pow(safeEndGain / max(0.0001, v.startGain), gainProgress);

        final double raw;
        switch (v.wave) {
          case OscillatorWave.sine:
            raw = sin(2 * pi * phase);
          case OscillatorWave.sawtooth:
            raw = 2.0 * (phase - phase.floorToDouble()) - 1.0;
          case OscillatorWave.triangle:
            final p = phase - phase.floorToDouble();
            raw = 1.0 - 4.0 * (p - 0.5).abs();
          case OscillatorWave.square:
            final p = phase - phase.floorToDouble();
            raw = p < 0.5 ? 1.0 : -1.0;
        }

        samples[i] += raw * gain;
        phase += freq / sampleRate;
      }
    }

    final dataSize = numSamples * 2;
    final buffer = ByteData(44 + dataSize);

    // RIFF header
    buffer.setUint8(0, 0x52); // 'R'
    buffer.setUint8(1, 0x49); // 'I'
    buffer.setUint8(2, 0x46); // 'F'
    buffer.setUint8(3, 0x46); // 'F'
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    buffer.setUint8(8, 0x57); // 'W'
    buffer.setUint8(9, 0x41); // 'A'
    buffer.setUint8(10, 0x56); // 'V'
    buffer.setUint8(11, 0x45); // 'E'

    // fmt subchunk
    buffer.setUint8(12, 0x66); // 'f'
    buffer.setUint8(13, 0x6D); // 'm'
    buffer.setUint8(14, 0x74); // 't'
    buffer.setUint8(15, 0x20); // ' '
    buffer.setUint32(16, 16, Endian.little); // PCM chunk size
    buffer.setUint16(20, 1, Endian.little); // AudioFormat = 1 (PCM)
    buffer.setUint16(22, 1, Endian.little); // NumChannels = 1 (Mono)
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little); // ByteRate
    buffer.setUint16(32, 2, Endian.little); // BlockAlign
    buffer.setUint16(34, 16, Endian.little); // BitsPerSample = 16

    // data subchunk
    buffer.setUint8(36, 0x64); // 'd'
    buffer.setUint8(37, 0x61); // 'a'
    buffer.setUint8(38, 0x74); // 't'
    buffer.setUint8(39, 0x61); // 'a'
    buffer.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < numSamples; i++) {
      final clamped = samples[i].clamp(-1.0, 1.0);
      final pcm = (clamped * 32767).round();
      buffer.setInt16(44 + i * 2, pcm, Endian.little);
    }

    return buffer.buffer.asUint8List();
  }

  void playRadarPing() {
    _playVoices('radar_ping', const [
      _ToneVoice(
        wave: OscillatorWave.sine,
        startFreq: 1400,
        endFreq: 700,
        duration: 0.35,
        startGain: 0.2,
        endGain: 0.001,
      ),
    ]);
  }

  void playHit() {
    _playVoices('hit', const [
      _ToneVoice(
        wave: OscillatorWave.sawtooth,
        startFreq: 160,
        endFreq: 30,
        duration: 0.4,
        startGain: 0.3,
        endGain: 0.01,
      ),
    ]);
  }

  void playMiss() {
    _playVoices('miss', const [
      _ToneVoice(
        wave: OscillatorWave.triangle,
        startFreq: 400,
        endFreq: 250,
        duration: 0.2,
        startGain: 0.12,
        endGain: 0.01,
        exponentialFreq: false,
      ),
    ]);
  }

  void playNuke() {
    _playVoices('nuke', const [
      _ToneVoice(
        wave: OscillatorWave.sawtooth,
        startFreq: 90,
        endFreq: 20,
        duration: 0.8,
        startGain: 0.4,
        endGain: 0.01,
      ),
    ]);
  }

  void playShipPlace() {
    _playVoices('ship_place', const [
      _ToneVoice(
        wave: OscillatorWave.triangle,
        startFreq: 320,
        endFreq: 540,
        duration: 0.15,
        freqRampDuration: 0.12,
        startGain: 0.2,
        endGain: 0.001,
      ),
    ]);
  }

  void playRotate() {
    _playVoices('rotate', const [
      _ToneVoice(
        wave: OscillatorWave.sine,
        startFreq: 600,
        endFreq: 900,
        duration: 0.08,
        startGain: 0.12,
        endGain: 0.001,
      ),
    ]);
  }

  void playBattleStart() {
    const freqs = [180.0, 270.0, 360.0];
    final voices = <_ToneVoice>[];
    for (var i = 0; i < freqs.length; i++) {
      final f = freqs[i];
      voices.add(
        _ToneVoice(
          wave: OscillatorWave.sawtooth,
          startFreq: f,
          endFreq: f * 0.8,
          startTime: i * 0.08,
          duration: 0.7,
          freqRampDuration: 0.6,
          startGain: 0.15,
          endGain: 0.001,
        ),
      );
    }
    _playVoices('battle_start', voices);
  }

  void playClick() {
    _playVoices('click', const [
      _ToneVoice(
        wave: OscillatorWave.sine,
        startFreq: 800,
        endFreq: 400,
        duration: 0.05,
        startGain: 0.1,
        endGain: 0.001,
      ),
    ]);
  }

  void playShield() {
    _playVoices('shield', const [
      _ToneVoice(
        wave: OscillatorWave.triangle,
        startFreq: 440,
        endFreq: 880,
        duration: 0.3,
        startGain: 0.2,
        endGain: 0.01,
      ),
    ]);
  }

  void playShieldAbsorb() {
    _playVoices('shield_absorb', const [
      _ToneVoice(
        wave: OscillatorWave.square,
        startFreq: 300,
        endFreq: 100,
        duration: 0.4,
        startGain: 0.25,
        endGain: 0.01,
      ),
    ]);
  }

  void playOvercharge() {
    const freqs = [520.0, 650.0, 780.0, 1040.0];
    final voices = <_ToneVoice>[];
    for (var i = 0; i < freqs.length; i++) {
      final f = freqs[i];
      voices.add(
        _ToneVoice(
          wave: OscillatorWave.sawtooth,
          startFreq: f,
          endFreq: f * 1.5,
          startTime: i * 0.05,
          duration: 0.3,
          freqRampDuration: 0.2,
          startGain: 0.15,
          endGain: 0.001,
        ),
      );
    }
    _playVoices('overcharge', voices);
  }

  Future<void> dispose() async {
    _poolDisposed = true;
    for (final player in _pool) {
      try {
        await player.dispose();
      } catch (_) {}
    }
    _pool.clear();
  }
}

final SoundManager sounds = SoundManager();
