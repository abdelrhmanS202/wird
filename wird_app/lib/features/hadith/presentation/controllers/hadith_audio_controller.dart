import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import '../../data/models/hadith_item_model.dart';

/// Central reactive audio controller for Hadith recitation playback.
///
/// Supports background playback, position tracking, speed adjusting,
/// and streaming authentic recitations from verified audio CDN sources.
class HadithAudioController extends ChangeNotifier {
  static final HadithAudioController _instance = HadithAudioController._internal();
  static HadithAudioController get instance => _instance;

  final AudioPlayer _player = AudioPlayer();

  String? _currentHadithId;
  String? _currentHadithTitle;
  int? _currentHadithNumber;
  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isLoading = false;
  double _speed = 1.0;
  String? _lastError;
  bool _isInitialized = false;

  StreamSubscription? _stateSub;
  StreamSubscription? _posSub;
  StreamSubscription? _durSub;
  StreamSubscription? _completeSub;

  HadithAudioController._internal() {
    _init();
  }

  // Getters
  String? get currentHadithId => _currentHadithId;
  String? get currentHadithTitle => _currentHadithTitle;
  int? get currentHadithNumber => _currentHadithNumber;
  PlayerState get playerState => _playerState;
  Duration get position => _position;
  Duration get duration => _duration;
  bool get isLoading => _isLoading;
  double get speed => _speed;
  String? get lastError => _lastError;
  bool get isPlaying => _playerState == PlayerState.playing;
  bool get hasActiveAudio =>
      _playerState == PlayerState.playing || _playerState == PlayerState.paused;

  bool isHadithPlaying(String hadithId) =>
      _currentHadithId == hadithId && _playerState == PlayerState.playing;

  bool isHadithActive(String hadithId) =>
      _currentHadithId == hadithId &&
      (_playerState == PlayerState.playing || _playerState == PlayerState.paused);

  Future<void> _init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: {
              AVAudioSessionOptions.duckOthers,
            },
          ),
        ),
      );
    } catch (e) {
      debugPrint('⚠️ [HadithAudioController] AudioContext init error: $e');
    }

    _stateSub = _player.onPlayerStateChanged.listen((state) {
      _playerState = state;
      if (state == PlayerState.playing) {
        _isLoading = false;
      }
      notifyListeners();
    });

    _posSub = _player.onPositionChanged.listen((pos) {
      _position = pos;
      notifyListeners();
    });

    _durSub = _player.onDurationChanged.listen((dur) {
      _duration = dur;
      notifyListeners();
    });

    _completeSub = _player.onPlayerComplete.listen((_) {
      _playerState = PlayerState.completed;
      _position = Duration.zero;
      notifyListeners();
    });
  }

  /// Resolves the authentic audio URL for a given hadith
  static String? getAudioUrl(HadithItemModel hadith) {
    if (hadith.book == 'nawawi_40' || hadith.id.startsWith('nawawi_')) {
      final padNum = hadith.number.toString().padLeft(2, '0');
      return 'https://archive.org/download/nawawi_Book-audio-mp3/nawawi$padNum.mp3';
    }
    // Add additional books or default audio mappings as needed
    return null;
  }

  /// Plays or resumes audio for the specified hadith
  Future<void> playHadith(HadithItemModel hadith) async {
    final audioUrl = getAudioUrl(hadith);
    if (audioUrl == null) {
      _lastError = 'التسجيل الصوتي لهذا الحديث قيد الإعداد والإضافة قريباً إن شاء الله';
      notifyListeners();
      return;
    }

    // If same hadith is paused, just resume
    if (_currentHadithId == hadith.id && _playerState == PlayerState.paused) {
      await resume();
      return;
    }

    _isLoading = true;
    _lastError = null;
    _currentHadithId = hadith.id;
    _currentHadithTitle = hadith.chapter;
    _currentHadithNumber = hadith.number;
    _position = Duration.zero;
    _duration = Duration.zero;
    notifyListeners();

    try {
      debugPrint('🎵 [HadithAudioController] Streaming hadith audio: $audioUrl');
      await _player.stop();
      await _player.setPlaybackRate(_speed);
      await _player.play(UrlSource(audioUrl));
    } catch (e) {
      debugPrint('❌ [HadithAudioController] Playback error: $e');
      _isLoading = false;
      _playerState = PlayerState.stopped;
      _lastError = 'تعذر تشغيل الصوت من السيرفر، يرجى التحقق من الاتصال بالإنترنت.';
      notifyListeners();
    }
  }

  /// Toggles between play and pause for the given hadith
  Future<void> togglePlayPause(HadithItemModel hadith) async {
    if (_currentHadithId == hadith.id) {
      if (_playerState == PlayerState.playing) {
        await pause();
      } else {
        await resume();
      }
    } else {
      await playHadith(hadith);
    }
  }

  Future<void> pause() async {
    try {
      await _player.pause();
    } catch (e) {
      debugPrint('⚠️ [HadithAudioController] Pause error: $e');
    }
  }

  Future<void> resume() async {
    try {
      await _player.resume();
    } catch (e) {
      debugPrint('⚠️ [HadithAudioController] Resume error: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _player.stop();
      _playerState = PlayerState.stopped;
      _position = Duration.zero;
      _currentHadithId = null;
      notifyListeners();
    } catch (e) {
      debugPrint('⚠️ [HadithAudioController] Stop error: $e');
    }
  }

  Future<void> seek(Duration pos) async {
    try {
      await _player.seek(pos);
    } catch (e) {
      debugPrint('⚠️ [HadithAudioController] Seek error: $e');
    }
  }

  Future<void> rewind(int seconds) async {
    final target = _position - Duration(seconds: seconds);
    await seek(target < Duration.zero ? Duration.zero : target);
  }

  Future<void> forward(int seconds) async {
    final target = _position + Duration(seconds: seconds);
    await seek(target > _duration ? _duration : target);
  }

  Future<void> setSpeed(double newSpeed) async {
    _speed = newSpeed;
    try {
      await _player.setPlaybackRate(newSpeed);
    } catch (e) {
      debugPrint('⚠️ [HadithAudioController] SetSpeed error: $e');
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _completeSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
