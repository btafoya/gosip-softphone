import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/utils/logger.dart';

/// Audio service provider
final audioServiceProvider = Provider<AudioService>((ref) {
  return AudioService();
});

/// Audio output mode
enum AudioOutputMode {
  earpiece,
  speaker,
  bluetooth,
}

/// Audio service for managing audio routing and playback
class AudioService {
  AudioPlayer? _voicemailPlayer;
  AudioPlayer? _ringtonePlayer;
  AudioSession? _audioSession;

  AudioOutputMode _currentOutput = AudioOutputMode.earpiece;

  /// Current audio output mode
  AudioOutputMode get currentOutput => _currentOutput;

  /// Initialize audio service
  Future<void> initialize() async {
    _audioSession = await AudioSession.instance;
    await _audioSession!.configure(const AudioSessionConfiguration.speech());

    _voicemailPlayer = AudioPlayer();
    _ringtonePlayer = AudioPlayer();

    AppLogger.info('Audio service initialized', tag: 'AUDIO');
  }

  /// Set audio output mode
  Future<void> setAudioOutput(AudioOutputMode mode) async {
    _currentOutput = mode;

    if (_audioSession == null) return;

    switch (mode) {
      case AudioOutputMode.speaker:
        await _audioSession!.configure(
          const AudioSessionConfiguration(
            avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
            avAudioSessionMode: AVAudioSessionMode.voiceChat,
            avAudioSessionRouteSharingPolicy:
                AVAudioSessionRouteSharingPolicy.defaultPolicy,
            avAudioSessionSetActiveOptions:
                AVAudioSessionSetActiveOptions.none,
            androidAudioAttributes: AndroidAudioAttributes(
              contentType: AndroidAudioContentType.speech,
              usage: AndroidAudioUsage.voiceCommunication,
            ),
            androidAudioFocusGainType:
                AndroidAudioFocusGainType.gainTransientExclusive,
            androidWillPauseWhenDucked: true,
          ),
        );
        break;
      case AudioOutputMode.earpiece:
      case AudioOutputMode.bluetooth:
        await _audioSession!.configure(
          const AudioSessionConfiguration.speech(),
        );
        break;
    }

    AppLogger.info('Audio output set to: ${mode.name}', tag: 'AUDIO');
  }

  /// Toggle between speaker and earpiece
  Future<void> toggleSpeaker() async {
    if (_currentOutput == AudioOutputMode.speaker) {
      await setAudioOutput(AudioOutputMode.earpiece);
    } else {
      await setAudioOutput(AudioOutputMode.speaker);
    }
  }

  /// Play ringtone for incoming call
  Future<void> playRingtone() async {
    try {
      // Use default system ringtone or bundled asset
      await _ringtonePlayer?.setAsset('assets/sounds/ringtone.mp3');
      await _ringtonePlayer?.setLoopMode(LoopMode.one);
      await _ringtonePlayer?.play();
      AppLogger.info('Playing ringtone', tag: 'AUDIO');
    } catch (e) {
      AppLogger.error('Failed to play ringtone', tag: 'AUDIO', error: e);
    }
  }

  /// Stop ringtone
  Future<void> stopRingtone() async {
    await _ringtonePlayer?.stop();
  }

  /// Play DTMF tone
  Future<void> playDtmfTone(String digit) async {
    // Platform-specific DTMF playback
    // Most SIP libraries handle this internally
    AppLogger.debug('DTMF tone: $digit', tag: 'AUDIO');
  }

  /// Play voicemail audio from URL
  Future<void> playVoicemail(String audioUrl) async {
    try {
      await _voicemailPlayer?.setUrl(audioUrl);
      await _voicemailPlayer?.play();
      AppLogger.info('Playing voicemail', tag: 'AUDIO');
    } catch (e) {
      AppLogger.error('Failed to play voicemail', tag: 'AUDIO', error: e);
      rethrow;
    }
  }

  /// Pause voicemail playback
  Future<void> pauseVoicemail() async {
    await _voicemailPlayer?.pause();
  }

  /// Resume voicemail playback
  Future<void> resumeVoicemail() async {
    await _voicemailPlayer?.play();
  }

  /// Stop voicemail playback
  Future<void> stopVoicemail() async {
    await _voicemailPlayer?.stop();
  }

  /// Seek voicemail to position
  Future<void> seekVoicemail(Duration position) async {
    await _voicemailPlayer?.seek(position);
  }

  /// Get voicemail player stream for UI updates
  Stream<Duration?>? get voicemailPositionStream =>
      _voicemailPlayer?.positionStream;

  /// Get voicemail duration stream
  Stream<Duration?>? get voicemailDurationStream =>
      _voicemailPlayer?.durationStream;

  /// Get voicemail player state stream
  Stream<PlayerState>? get voicemailPlayerStateStream =>
      _voicemailPlayer?.playerStateStream;

  /// Get current voicemail position
  Duration? get voicemailPosition => _voicemailPlayer?.position;

  /// Get voicemail duration
  Duration? get voicemailDuration => _voicemailPlayer?.duration;

  /// Check if voicemail is playing
  bool get isVoicemailPlaying => _voicemailPlayer?.playing ?? false;

  /// Activate audio session for call
  Future<void> activateCallAudio() async {
    if (_audioSession == null) return;

    await _audioSession!.setActive(true);
    AppLogger.info('Call audio activated', tag: 'AUDIO');
  }

  /// Deactivate audio session after call
  Future<void> deactivateCallAudio() async {
    if (_audioSession == null) return;

    await _audioSession!.setActive(false);
    AppLogger.info('Call audio deactivated', tag: 'AUDIO');
  }

  /// Dispose resources
  Future<void> dispose() async {
    await _voicemailPlayer?.dispose();
    await _ringtonePlayer?.dispose();
    _voicemailPlayer = null;
    _ringtonePlayer = null;
  }
}
