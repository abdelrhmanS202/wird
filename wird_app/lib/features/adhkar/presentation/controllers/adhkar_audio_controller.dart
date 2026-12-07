import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../prayer_times/services/notification_service.dart';
import '../../data/models/reciter_model.dart';

/// Central reactive audio controller for Adhkar playback.
///
/// Keeps audio playing in the background even if the sheet, screen, or app widget is closed,
/// and preserves the user's preferred reciter across sessions.
class AdhkarAudioController extends ChangeNotifier {
  static final AdhkarAudioController _instance = AdhkarAudioController._internal();
  static AdhkarAudioController get instance => _instance;

  final AudioPlayer _player = AudioPlayer();

  AdhkarReciter _selectedReciter = kAdhkarReciters.first;
  String _activeCategory = 'sabah';
  String _activeCategoryDisplayName = 'أذكار الصباح';
  PlayerState _playerState = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _isLoading = false;
  String? _lastError;
  bool _isInitialized = false;

  StreamSubscription? _stateSub;
  StreamSubscription? _posSub;
  StreamSubscription? _durSub;
  StreamSubscription? _completeSub;
  StreamSubscription? _logSub;

  AdhkarAudioController._internal() {
    _init();
  }

  // Getters
  AdhkarReciter get selectedReciter => _selectedReciter;
  String get activeCategory => _activeCategory;
  String get activeCategoryDisplayName => _activeCategoryDisplayName;
  PlayerState get playerState => _playerState;
  Duration get duration => _duration;
  Duration get position => _position;
  bool get isLoading => _isLoading;
  bool get isPlaying => _playerState == PlayerState.playing;
  bool get hasActiveAudio =>
      _playerState == PlayerState.playing || _playerState == PlayerState.paused;
  String? get lastError => _lastError;

  Future<void> _init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    // Load saved preferred reciter from SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getString('preferred_adhkar_reciter');
      if (savedId != null) {
        final match = kAdhkarReciters.firstWhere(
          (r) => r.id == savedId,
          orElse: () => kAdhkarReciters.first,
        );
        _selectedReciter = match;
        notifyListeners();
      }
    } catch (_) {}

    // Setup AudioContext for background & screen-off playback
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
          ),
        ),
      );
    } catch (e) {
      debugPrint('⚠️ [AdhkarAudioController] فشل ضبط AudioContext: $e');
    }

    _logSub = _player.onLog.listen((msg) {
      debugPrint('🔊 [AdhkarAudio Log]: $msg');
    });

    _stateSub = _player.onPlayerStateChanged.listen((state) {
      debugPrint('▶️ [AdhkarAudio State]: $state');
      _playerState = state;
      if (state == PlayerState.playing) {
        _isLoading = false;
        _lastError = null;
      }
      _syncNotification();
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
      debugPrint('✅ [AdhkarAudio]: اكتمل تشغيل المقطع الصوتي للأذكار');
      _playerState = PlayerState.completed;
      _position = Duration.zero;
      _syncNotification();
      notifyListeners();
    });
  }

  /// Sets the preferred reciter and saves to SharedPreferences immediately.
  Future<void> selectReciter(AdhkarReciter reciter) async {
    _selectedReciter = reciter;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('preferred_adhkar_reciter', reciter.id);
    } catch (_) {}
  }

  /// Plays the given or current reciter's audio for the specified category.
  Future<void> playReciter({
    AdhkarReciter? reciter,
    String? category,
    String? categoryDisplayName,
  }) async {
    if (reciter != null) {
      _selectedReciter = reciter;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('preferred_adhkar_reciter', reciter.id);
      } catch (_) {}
    }
    if (category != null) _activeCategory = category;
    if (categoryDisplayName != null) _activeCategoryDisplayName = categoryDisplayName;

    _isLoading = true;
    _lastError = null;
    notifyListeners();

    final url = _selectedReciter.getAudioUrl(_activeCategory);
    debugPrint('══════════════════════════════════════════════════════════');
    debugPrint('🎵 [AdhkarAudioController] محاولة تشغيل الصوت في الخلفية:');
    debugPrint('   📌 القارئ: ${_selectedReciter.name} (${_selectedReciter.id})');
    debugPrint('   📂 القسم: $_activeCategory ($_activeCategoryDisplayName)');
    debugPrint('   🔗 الرابط: $url');
    debugPrint('══════════════════════════════════════════════════════════');

    try {
      await _player.stop();
      try {
        await _player.play(UrlSource(url));
      } catch (innerError) {
        debugPrint('⚠️ [AdhkarAudioController] المحاولة الأولى فشلت ($innerError)، جاري محاولة setSourceUrl + resume...');
        await _player.setSourceUrl(url);
        await _player.resume();
      }
      debugPrint('🚀 [AdhkarAudioController] تم إرسال أمر التشغيل بنجاح للمشغل');
    } catch (e, stack) {
      debugPrint('❌ [AdhkarAudioController Error] فشل نهائي في تشغيل الصوت: $e');
      debugPrint('❌ [AdhkarAudioController StackTrace]: $stack');
      _isLoading = false;
      _lastError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> resume() async {
    await _player.resume();
  }

  Future<void> togglePlayPause({String? category, String? categoryDisplayName}) async {
    if (category != null) _activeCategory = category;
    if (categoryDisplayName != null) _activeCategoryDisplayName = categoryDisplayName;

    if (_playerState == PlayerState.playing) {
      await pause();
    } else if (_playerState == PlayerState.paused) {
      await resume();
    } else {
      await playReciter();
    }
  }

  Future<void> seekBy(int seconds) async {
    final target = _position + Duration(seconds: seconds);
    final clamped = Duration(
      milliseconds: target.inMilliseconds.clamp(
        0,
        _duration.inMilliseconds > 0 ? _duration.inMilliseconds : 0,
      ),
    );
    await _player.seek(clamped);
  }

  Future<void> seekTo(Duration target) async {
    await _player.seek(target);
  }

  Future<void> stop() async {
    await _player.stop();
    _playerState = PlayerState.stopped;
    _position = Duration.zero;
    _syncNotification();
    notifyListeners();
  }

  void _syncNotification() {
    try {
      if (hasActiveAudio) {
        NotificationService.instance.updateAdhkarAudioNotification(
          title: 'الاستماع إلى $_activeCategoryDisplayName',
          reciterName: _selectedReciter.name,
          isPlaying: isPlaying,
        );
      } else {
        NotificationService.instance.cancelAdhkarAudioNotification();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _completeSub?.cancel();
    _logSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
