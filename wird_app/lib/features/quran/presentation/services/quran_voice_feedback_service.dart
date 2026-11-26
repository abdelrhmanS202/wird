import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class QuranVoiceFeedbackService {
  AudioPlayer? _player;

  QuranVoiceFeedbackService() {
    _initPlayer();
  }

  void _initPlayer() {
    try {
      _player?.dispose();
      _player = AudioPlayer();
      _player?.setReleaseMode(ReleaseMode.stop);
      _player?.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {
              AVAudioSessionOptions.defaultToSpeaker,
              AVAudioSessionOptions.mixWithOthers,
            },
          ),
        ),
      );
      _player?.setVolume(1.0);
    } catch (e) {
      debugPrint('QuranVoiceFeedback _initPlayer error: $e');
    }
  }

  Future<void> _playSound(String assetPath) async {
    try {
      if (_player == null) _initPlayer();
      await _player?.stop();
      await _player?.setVolume(1.0);
      await _player?.play(AssetSource(assetPath));
      debugPrint('QuranVoiceFeedback: played sound ($assetPath)');
    } catch (e) {
      debugPrint('QuranVoiceFeedback playSound error: $e, recreating player...');
      try {
        _initPlayer();
        await _player?.setVolume(1.0);
        await _player?.play(AssetSource(assetPath));
      } catch (e2) {
        debugPrint('QuranVoiceFeedback retry failed: $e2');
      }
    }
  }

  /// Plays a bright start chime and haptic feedback when the microphone begins listening
  Future<void> playStartSound() async {
    HapticFeedback.mediumImpact();
    await _playSound('audio/tone_ping.wav');
  }

  /// Plays a gentle tone and haptic feedback when the microphone stops
  Future<void> playStopSound() async {
    HapticFeedback.lightImpact();
    await _playSound('audio/tone_gentle.wav');
  }

  /// Plays a distinct error alert tone ("صوت رن إنها غلط") and heavy haptic feedback on recitation timeout
  Future<void> playErrorSound() async {
    HapticFeedback.heavyImpact();
    await _playSound('audio/tone_serene.wav');
  }

  /// Plays a gentle success chime and haptic feedback when an Ayah is completed correctly
  Future<void> playSuccessSound() async {
    HapticFeedback.lightImpact();
    await _playSound('audio/tone_ping.wav');
  }

  void dispose() {
    try {
      _player?.dispose();
    } catch (_) {}
    _player = null;
  }
}
