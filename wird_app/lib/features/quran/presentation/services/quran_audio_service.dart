import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class ReciterModel {
  final String id;
  final String name;
  final String englishName;
  final String subfolder;

  const ReciterModel({
    required this.id,
    required this.name,
    required this.englishName,
    required this.subfolder,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReciterModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class QuranAudioService {
  static const List<ReciterModel> availableReciters = [
    ReciterModel(
      id: 'dossari',
      name: 'ياسر الدوسري',
      englishName: 'Yasser Al-Dossari',
      subfolder: 'Yasser_Ad-Dussary_128kbps',
    ),
    ReciterModel(
      id: 'qatami',
      name: 'ناصر القطامي',
      englishName: 'Nasser Al-Qatami',
      subfolder: 'Nasser_Alqatami_128kbps',
    ),
    ReciterModel(
      id: 'alafasy',
      name: 'مشاري راشد العفاسي',
      englishName: 'Mishary Rashid Alafasy',
      subfolder: 'Alafasy_128kbps',
    ),
    ReciterModel(
      id: 'abkar',
      name: 'إدريس أبكر',
      englishName: 'Idrees Abkar',
      subfolder: 'Idrees_Abkar_128kbps',
    ),
    ReciterModel(
      id: 'shuraym',
      name: 'سعود الشريم',
      englishName: 'Saood Ash-Shuraym',
      subfolder: 'Saood_ash-Shuraym_128kbps',
    ),
    ReciterModel(
      id: 'sudais',
      name: 'عبد الرحمن السديس',
      englishName: 'Abdurrahman Al-Sudais',
      subfolder: 'Abdurrahmaan_As-Sudais_192kbps',
    ),
    ReciterModel(
      id: 'minshawy',
      name: 'محمد صديق المنشاوي (مرتل)',
      englishName: 'Mohamed Siddiq El-Minshawi',
      subfolder: 'Minshawy_Murattal_128kbps',
    ),
    ReciterModel(
      id: 'husary',
      name: 'محمود خليل الحصري (مرتل)',
      englishName: 'Mahmoud Khalil Al-Husary',
      subfolder: 'Husary_128kbps',
    ),
    ReciterModel(
      id: 'abdulbasit',
      name: 'عبد الباسط عبد الصمد (مرتل)',
      englishName: 'Abdul Basit Abdul Samad',
      subfolder: 'Abdul_Basit_Murattal_192kbps',
    ),
    ReciterModel(
      id: 'muaiqly',
      name: 'ماهر المعيقلي',
      englishName: 'Maher Al-Muaiqly',
      subfolder: 'Maher_AlMuaiqly_64kbps',
    ),
    ReciterModel(
      id: 'ghamadi',
      name: 'سعد الغامدي',
      englishName: 'Saad Al-Ghamdi',
      subfolder: 'Ghamadi_40kbps',
    ),
    ReciterModel(
      id: 'shatri',
      name: 'أبو بكر الشاطري',
      englishName: 'Abu Bakr Al-Shatri',
      subfolder: 'Abu_Bakr_Ash-Shaatree_128kbps',
    ),
  ];

  static String getAyahAudioUrl({
    required String subfolder,
    required int surahNumber,
    required int ayahNumber,
  }) {
    final s = surahNumber.toString().padLeft(3, '0');
    final a = ayahNumber.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/$subfolder/$s$a.mp3';
  }

  // Backwards compatibility
  final AudioPlayer _player = AudioPlayer();
  AudioPlayer get player => _player;

  QuranAudioService() {
    _initAudio();
  }

  Future<void> _initAudio() async {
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
            options: const {AVAudioSessionOptions.defaultToSpeaker},
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> playUrl(String url) async {
    try {
      await _player.stop();
      await _player.play(UrlSource(url));
    } catch (e) {
      await _player.setSourceUrl(url);
      await _player.resume();
    }
  }

  Future<void> pause() async => await _player.pause();
  Future<void> resume() async => await _player.resume();
  Future<void> stop() async => await _player.stop();
  void dispose() => _player.dispose();
}

/// High-speed local cache and prefetcher to ensure ZERO GAP continuous recitation
class QuranAudioCacheManager {
  static final Dio _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8)));
  static Directory? _cacheDir;
  static final Set<String> _inFlightDownloads = {};

  static Future<Directory> getCacheDir() async {
    if (_cacheDir != null) return _cacheDir!;
    final temp = await getTemporaryDirectory();
    final dir = Directory('${temp.path}/quran_audio_cache');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cacheDir = dir;
    return dir;
  }

  static Future<File> getFile({
    required String subfolder,
    required int surahNumber,
    required int ayahNumber,
  }) async {
    final dir = await getCacheDir();
    final s = surahNumber.toString().padLeft(3, '0');
    final a = ayahNumber.toString().padLeft(3, '0');
    return File('${dir.path}/${subfolder}_${s}_$a.mp3');
  }

  static Future<String?> getCachedPath({
    required String subfolder,
    required int surahNumber,
    required int ayahNumber,
  }) async {
    try {
      final file = await getFile(
        subfolder: subfolder,
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
      );
      if (await file.exists() && await file.length() > 2048) {
        return file.path;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> prefetchAyah({
    required String subfolder,
    required int surahNumber,
    required int ayahNumber,
  }) async {
    final key = '${subfolder}_${surahNumber}_$ayahNumber';
    if (_inFlightDownloads.contains(key)) return;
    _inFlightDownloads.add(key);

    try {
      final file = await getFile(
        subfolder: subfolder,
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
      );
      if (await file.exists() && await file.length() > 2048) {
        return;
      }
      final url = QuranAudioService.getAyahAudioUrl(
        subfolder: subfolder,
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
      );
      final tempFile = File('${file.path}.tmp');
      await _dio.download(url, tempFile.path);
      if (await tempFile.exists() && await tempFile.length() > 2048) {
        await tempFile.rename(file.path);
      }
    } catch (_) {
      // Quiet fallback
    } finally {
      _inFlightDownloads.remove(key);
    }
  }
}

/// Central reactive audio controller for the entire Quran experience
class QuranAudioController extends ChangeNotifier {
  static final QuranAudioController _instance = QuranAudioController._internal();
  static QuranAudioController get instance => _instance;

  final AudioPlayer _player = AudioPlayer();

  ReciterModel _selectedReciter = QuranAudioService.availableReciters[0];
  int? _currentSurahNumber;
  String _currentSurahName = '';
  int? _currentAyahNumber;
  int _fromAyah = 1;
  int _toAyah = 1;
  int _totalAyahs = 7;

  int _repeatCountPerAyah = 1; // 1 = play once, 2 = repeat twice, etc.
  int _currentAyahRepeatCounter = 1;
  bool _isRangeLoop = false;

  bool _isPlaying = false;
  bool _isLoading = false;

  StreamSubscription? _completeSub;
  StreamSubscription? _stateSub;

  QuranAudioController._internal() {
    _initAudio();
  }

  // Getters
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get hasActiveAudio => _currentAyahNumber != null;
  int? get currentSurahNumber => _currentSurahNumber;
  int? get currentAyahNumber => _currentAyahNumber;
  String get currentSurahName => _currentSurahName;
  ReciterModel get selectedReciter => _selectedReciter;
  int get fromAyah => _fromAyah;
  int get toAyah => _toAyah;
  int get totalAyahs => _totalAyahs;
  int get repeatCountPerAyah => _repeatCountPerAyah;
  int get currentAyahRepeatCounter => _currentAyahRepeatCounter;
  bool get isRangeLoop => _isRangeLoop;

  Future<void> _initAudio() async {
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
            options: const {AVAudioSessionOptions.defaultToSpeaker},
          ),
        ),
      );
    } catch (_) {}

    _completeSub = _player.onPlayerComplete.listen((_) => _onAyahCompleted());
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      final playing = state == PlayerState.playing;
      if (_isPlaying != playing) {
        _isPlaying = playing;
        if (playing) _isLoading = false;
        notifyListeners();
      }
    });
  }

  void setReciter(ReciterModel reciter) {
    _selectedReciter = reciter;
    notifyListeners();
  }

  void setRange(int from, int to) {
    _fromAyah = from;
    _toAyah = to;
    notifyListeners();
  }

  void setRepeatCountPerAyah(int count) {
    _repeatCountPerAyah = count.clamp(1, 10);
    notifyListeners();
  }

  void toggleRangeLoop() {
    _isRangeLoop = !_isRangeLoop;
    notifyListeners();
  }

  Future<void> startPlayback({
    required int surahNumber,
    required String surahName,
    required int fromAyah,
    required int toAyah,
    required int totalAyahs,
    ReciterModel? reciter,
    int? repeatCount,
    bool? isRangeLoop,
  }) async {
    _currentSurahNumber = surahNumber;
    _currentSurahName = surahName;
    _fromAyah = fromAyah;
    _toAyah = toAyah;
    _totalAyahs = totalAyahs;
    if (reciter != null) _selectedReciter = reciter;
    if (repeatCount != null) _repeatCountPerAyah = repeatCount.clamp(1, 10);
    if (isRangeLoop != null) _isRangeLoop = isRangeLoop;

    _currentAyahNumber = _fromAyah;
    _currentAyahRepeatCounter = 1;
    await _playCurrentAyah();
  }

  Future<void> _playCurrentAyah() async {
    if (_currentSurahNumber == null || _currentAyahNumber == null) return;
    _isLoading = true;
    _isPlaying = true;
    notifyListeners();

    final surahNum = _currentSurahNumber!;
    final ayahNum = _currentAyahNumber!;
    final subfolder = _selectedReciter.subfolder;

    final cachedPath = await QuranAudioCacheManager.getCachedPath(
      subfolder: subfolder,
      surahNumber: surahNum,
      ayahNumber: ayahNum,
    );

    final Source source;
    if (cachedPath != null) {
      source = DeviceFileSource(cachedPath);
      _isLoading = false;
    } else {
      final url = QuranAudioService.getAyahAudioUrl(
        subfolder: subfolder,
        surahNumber: surahNum,
        ayahNumber: ayahNum,
      );
      source = UrlSource(url);
      // Cache this ayah in background for instant replays
      QuranAudioCacheManager.prefetchAyah(
        subfolder: subfolder,
        surahNumber: surahNum,
        ayahNumber: ayahNum,
      );
    }

    try {
      await _player.play(source);
    } catch (_) {
      try {
        await _player.setSource(source);
        await _player.resume();
      } catch (e) {
        _isLoading = false;
        _isPlaying = false;
        notifyListeners();
      }
    }

    // Prefetch upcoming 3 ayahs immediately in parallel while current ayah is playing
    _prefetchUpcomingAyahs();
  }

  void _prefetchUpcomingAyahs() {
    if (_currentSurahNumber == null || _currentAyahNumber == null) return;
    final subfolder = _selectedReciter.subfolder;
    final surahNum = _currentSurahNumber!;
    final current = _currentAyahNumber!;

    for (int offset = 1; offset <= 3; offset++) {
      final nextAyah = current + offset;
      if (nextAyah <= _toAyah) {
        QuranAudioCacheManager.prefetchAyah(
          subfolder: subfolder,
          surahNumber: surahNum,
          ayahNumber: nextAyah,
        );
      }
    }
  }

  void _onAyahCompleted() {
    if (!_isPlaying || _currentAyahNumber == null) return;

    // Check repeat count per ayah first (تكرار كل آية للحفظ)
    if (_currentAyahRepeatCounter < _repeatCountPerAyah) {
      _currentAyahRepeatCounter++;
      notifyListeners();
      _playCurrentAyah();
      return;
    }

    // Done repeating this ayah, reset counter for next ayah
    _currentAyahRepeatCounter = 1;

    // Advance to next ayah in range
    if (_currentAyahNumber! < _toAyah) {
      _currentAyahNumber = _currentAyahNumber! + 1;
      notifyListeners();
      _playCurrentAyah();
    } else {
      // Reached the end of the range
      if (_isRangeLoop) {
        _currentAyahNumber = _fromAyah;
        notifyListeners();
        _playCurrentAyah();
      } else {
        _isPlaying = false;
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await _player.pause();
      _isPlaying = false;
      notifyListeners();
    } else {
      if (_currentAyahNumber != null && _currentSurahNumber != null) {
        await _player.resume();
        _isPlaying = true;
        notifyListeners();
      }
    }
  }

  Future<void> stop() async {
    await _player.stop();
    _isPlaying = false;
    _isLoading = false;
    _currentAyahNumber = null;
    notifyListeners();
  }

  Future<void> skipNext() async {
    if (_currentAyahNumber != null && _currentAyahNumber! < _totalAyahs) {
      _currentAyahNumber = _currentAyahNumber! + 1;
      _currentAyahRepeatCounter = 1;
      await _playCurrentAyah();
    }
  }

  Future<void> skipPrevious() async {
    if (_currentAyahNumber != null && _currentAyahNumber! > 1) {
      _currentAyahNumber = _currentAyahNumber! - 1;
      _currentAyahRepeatCounter = 1;
      await _playCurrentAyah();
    }
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
