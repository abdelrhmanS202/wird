import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja;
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
      id: 'ali_jaber',
      name: 'علي عبد الله جابر',
      englishName: 'Ali Abdullah Jaber',
      subfolder: 'Ali_Jaber_64kbps',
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
      id: 'minshawy_mujawwad',
      name: 'محمد صديق المنشاوي (مجود)',
      englishName: 'Mohamed Siddiq El-Minshawi (Mujawwad)',
      subfolder: 'Minshawy_Mujawwad_192kbps',
    ),
    ReciterModel(
      id: 'husary',
      name: 'محمود خليل الحصري (مرتل)',
      englishName: 'Mahmoud Khalil Al-Husary',
      subfolder: 'Husary_128kbps',
    ),
    ReciterModel(
      id: 'husary_muallim',
      name: 'محمود خليل الحصري (المعلم)',
      englishName: 'Mahmoud Khalil Al-Husary (Muallim)',
      subfolder: 'Husary_Muallim_128kbps',
    ),
    ReciterModel(
      id: 'abdulbasit',
      name: 'عبد الباسط عبد الصمد (مرتل)',
      englishName: 'Abdul Basit Abdul Samad',
      subfolder: 'Abdul_Basit_Murattal_192kbps',
    ),
    ReciterModel(
      id: 'abdulbasit_mujawwad',
      name: 'عبد الباسط عبد الصمد (مجود)',
      englishName: 'Abdul Basit Abdul Samad (Mujawwad)',
      subfolder: 'Abdul_Basit_Mujawwad_128kbps',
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
    ReciterModel(
      id: 'ayyoub',
      name: 'محمد أيوب',
      englishName: 'Muhammad Ayyoub',
      subfolder: 'Muhammad_Ayyoub_128kbps',
    ),
    ReciterModel(
      id: 'rifai',
      name: 'هاني الرفاعي',
      englishName: 'Hani Ar-Rifai',
      subfolder: 'Hani_Rifai_192kbps',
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

  /// Word-by-word Quranic pronunciation MP3 URL (1-based wordPosition).
  static String getWordAudioUrl({
    required int surahNumber,
    required int ayahNumber,
    required int wordPosition,
  }) {
    final s = surahNumber.toString().padLeft(3, '0');
    final a = ayahNumber.toString().padLeft(3, '0');
    final w = wordPosition.toString().padLeft(3, '0');
    return 'https://audio.qurancdn.com/wbw/${s}_${a}_$w.mp3';
  }

  /// Checks whether a split Uthmani token is a standalone decorative/waqf symbol
  /// (excluded from Quran.com 1-based word indexing).
  static bool isDecorativeOrWaqfToken(String token) {
    final cleaned = token.trim();
    if (cleaned.isEmpty) return true;
    // Strip standard Quranic pause/ornament signs; if nothing remains it is not a spoken word.
    final stripped = cleaned.replaceAll(
      RegExp(r'[\u06D6-\u06ED\u06DE\u06E9۞۩\s\d٠-٩]+'),
      '',
    );
    return stripped.isEmpty;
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
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      },
    ),
  );
  static Directory? _cacheDir;
  static final Map<String, Future<String?>> _inFlightDownloads = {};
  static const int _maxCacheBytes = 150 * 1024 * 1024; // ~150 MB LRU cap
  static int _downloadsSinceEviction = 0;

  static Future<Directory> getCacheDir() async {
    if (_cacheDir != null) return _cacheDir!;
    final tempDir = await getTemporaryDirectory();
    final dir = Directory('${tempDir.path}/quran_audio_cache');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cacheDir = dir;
    return dir;
  }

  static Future<void> _enforceCacheSizeCap() async {
    try {
      final dir = await getCacheDir();
      final files = <({File file, int size, DateTime modified})>[];
      int totalBytes = 0;
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          try {
            final stat = await entity.stat();
            totalBytes += stat.size;
            files.add((file: entity, size: stat.size, modified: stat.modified));
          } catch (_) {}
        }
      }
      if (totalBytes <= _maxCacheBytes) return;
      files.sort((a, b) => a.modified.compareTo(b.modified));
      for (final item in files) {
        if (totalBytes <= (_maxCacheBytes * 0.85).toInt()) break;
        try {
          await item.file.delete();
          totalBytes -= item.size;
        } catch (_) {}
      }
    } catch (_) {}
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

  /// Ensures the ayah audio is cached locally and returns its file path (or null on failure).
  /// Deduplicates concurrent requests for the same ayah.
  static Future<String?> ensureCached({
    required String subfolder,
    required int surahNumber,
    required int ayahNumber,
  }) async {
    final existing = await getCachedPath(
      subfolder: subfolder,
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
    );
    if (existing != null) return existing;

    final key = '${subfolder}_${surahNumber}_$ayahNumber';
    final inflight = _inFlightDownloads[key];
    if (inflight != null) {
      return inflight;
    }

    final future = () async {
      try {
        final file = await getFile(
          subfolder: subfolder,
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
        );
        if (await file.exists() && await file.length() > 2048) {
          return file.path;
        }
        final url = QuranAudioService.getAyahAudioUrl(
          subfolder: subfolder,
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
        );
        debugPrint('[QuranAudio][Cache] Downloading $url -> ${file.path}');
        final tempFile = File('${file.path}.tmp');
        await _dio.download(url, tempFile.path);
        if (await tempFile.exists() && await tempFile.length() > 2048) {
          if (await file.exists()) {
            await file.delete();
          }
          await tempFile.rename(file.path);
          debugPrint('[QuranAudio][Cache] Downloaded OK: ${file.path} (${await file.length()} bytes)');
          _downloadsSinceEviction++;
          if (_downloadsSinceEviction >= 20) {
            _downloadsSinceEviction = 0;
            unawaited(_enforceCacheSizeCap());
          }
          return file.path;
        }
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (e) {
        debugPrint('[QuranAudio][Cache] Download error for ${subfolder}_${surahNumber}_$ayahNumber: $e');
      }
      return null;
    }();

    _inFlightDownloads[key] = future;
    try {
      return await future;
    } finally {
      _inFlightDownloads.remove(key);
    }
  }

  static Future<void> prefetchAyah({
    required String subfolder,
    required int surahNumber,
    required int ayahNumber,
  }) async {
    await ensureCached(
      subfolder: subfolder,
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
    );
  }

  /// High-speed parallel batch prefetcher for entire pages or reading sessions
  static Future<void> batchPrefetchAyahs({
    required String subfolder,
    required List<({int surahNumber, int ayahNumber})> items,
  }) async {
    final queue = List.of(items);
    const concurrency = 4;
    final workers = List.generate(concurrency, (_) async {
      while (queue.isNotEmpty) {
        final item = queue.removeAt(0);
        await prefetchAyah(
          subfolder: subfolder,
          surahNumber: item.surahNumber,
          ayahNumber: item.ayahNumber,
        );
      }
    });
    await Future.wait(workers);
  }
}

/// Central reactive audio controller for the entire Quran experience.
/// Uses just_audio (Android ExoPlayer / iOS AVQueuePlayer) playlist for true native gapless playback.
class QuranAudioController extends ChangeNotifier {
  static final QuranAudioController _instance = QuranAudioController._internal();
  static QuranAudioController get instance => _instance;

  final ja.AudioPlayer _player = ja.AudioPlayer();

  ReciterModel _selectedReciter = QuranAudioService.availableReciters[2]; // Default: Mishary Alafasy
  int? _currentSurahNumber;
  String _currentSurahName = '';
  int? _currentAyahNumber;
  int _fromAyah = 1;
  int _toAyah = 1;
  int _totalAyahs = 7;

  int _repeatCountPerAyah = 1; // 1 = play once, 2 = repeat twice, etc.
  int _currentAyahRepeatCounter = 1;
  bool _isRangeLoop = false;
  double _playbackSpeed = 1.0;

  bool _isPlaying = false;
  bool _isLoading = false;
  bool _isPlaybackActive = false;

  int _sessionGen = 0;
  List<({int ayahNumber, int repeatIndex})> _playlistMeta = [];
  final List<StreamSubscription> _subs = [];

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
  double get playbackSpeed => _playbackSpeed;

  void _initAudio() {
    _subs.add(
      _player.playerStateStream.listen((state) {
        final playing = state.playing;
        final processing = state.processingState;

        if (processing == ja.ProcessingState.completed) {
          _isPlaying = false;
          _isLoading = false;
          _isPlaybackActive = false;
          notifyListeners();
          return;
        }

        final loading = processing == ja.ProcessingState.loading ||
            processing == ja.ProcessingState.buffering;

        if (_isPlaying != playing || _isLoading != loading) {
          _isPlaying = playing && processing != ja.ProcessingState.idle;
          _isLoading = loading && _isPlaybackActive;
          notifyListeners();
        }
      }),
    );

    _subs.add(
      _player.currentIndexStream.listen((index) {
        if (index == null || index < 0 || index >= _playlistMeta.length) return;
        final meta = _playlistMeta[index];
        if (_currentAyahNumber != meta.ayahNumber ||
            _currentAyahRepeatCounter != meta.repeatIndex) {
          _currentAyahNumber = meta.ayahNumber;
          _currentAyahRepeatCounter = meta.repeatIndex;
          notifyListeners();
          _prefetchAround(meta.ayahNumber);
        }
      }),
    );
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
    _player.setLoopMode(_isRangeLoop ? ja.LoopMode.all : ja.LoopMode.off);
    notifyListeners();
  }

  void setPlaybackSpeed(double speed) {
    _playbackSpeed = speed;
    _player.setSpeed(speed);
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
    final gen = ++_sessionGen;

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
    _isPlaybackActive = true;
    _isLoading = true;
    _isPlaying = true;
    notifyListeners();

    final subfolder = _selectedReciter.subfolder;
    final List<({int ayahNumber, int repeatIndex})> metaList = [];
    final List<ja.AudioSource> sources = [];

    // Ensure the first 2 ayahs are checked/cached immediately for instant start
    for (int a = _fromAyah; a <= _toAyah; a++) {
      final cachedPath = await QuranAudioCacheManager.getCachedPath(
        subfolder: subfolder,
        surahNumber: surahNumber,
        ayahNumber: a,
      );
      if (gen != _sessionGen) return;

      final uri = cachedPath == null
          ? Uri.parse(
              QuranAudioService.getAyahAudioUrl(
                subfolder: subfolder,
                surahNumber: surahNumber,
                ayahNumber: a,
              ),
            )
          : null;

      for (int r = 1; r <= _repeatCountPerAyah; r++) {
        metaList.add((ayahNumber: a, repeatIndex: r));
        // Always create a fresh AudioSource instance per playlist slot
        sources.add(
          cachedPath != null
              ? ja.AudioSource.file(cachedPath)
              : ja.AudioSource.uri(uri!),
        );
      }
    }

    if (gen != _sessionGen || sources.isEmpty) return;
    _playlistMeta = metaList;

    // Kick off background cache prefetch for upcoming ayahs
    _prefetchAround(_fromAyah);

    try {
      await _player.stop();
      await _player.setAudioSources(
        sources,
        initialIndex: 0,
        initialPosition: Duration.zero,
        preload: true,
      );
      await _player.setLoopMode(_isRangeLoop ? ja.LoopMode.all : ja.LoopMode.off);
      if (_playbackSpeed != 1.0) {
        await _player.setSpeed(_playbackSpeed);
      }
      if (gen != _sessionGen || !_isPlaybackActive) return;
      await _player.play();
    } catch (e) {
      debugPrint('[QuranAudio] startPlayback error: $e');
      if (gen == _sessionGen) {
        _isLoading = false;
        _isPlaying = false;
        _isPlaybackActive = false;
        notifyListeners();
      }
    }
  }

  void _prefetchAround(int currentAyah) {
    if (_currentSurahNumber == null) return;
    final subfolder = _selectedReciter.subfolder;
    final surahNum = _currentSurahNumber!;

    final List<({int surahNumber, int ayahNumber})> batch = [];
    final end = (currentAyah + 15).clamp(currentAyah, _toAyah);
    for (int a = currentAyah; a <= end; a++) {
      batch.add((surahNumber: surahNum, ayahNumber: a));
    }
    if (batch.isNotEmpty) {
      unawaited(
        QuranAudioCacheManager.batchPrefetchAyahs(
          subfolder: subfolder,
          items: batch,
        ),
      );
    }
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      _isPlaybackActive = false;
      await _player.pause();
      _isPlaying = false;
      notifyListeners();
    } else {
      if (_currentAyahNumber != null && _currentSurahNumber != null) {
        _isPlaybackActive = true;
        _isPlaying = true;
        notifyListeners();
        if (_player.processingState == ja.ProcessingState.completed) {
          await _player.seek(Duration.zero, index: 0);
        }
        await _player.play();
      }
    }
  }

  Future<void> stop() async {
    _sessionGen++;
    _isPlaybackActive = false;
    await _player.stop();
    _playlistMeta = [];
    _isPlaying = false;
    _isLoading = false;
    _currentAyahNumber = null;
    notifyListeners();
  }

  bool get hasNextAyah {
    if (_playlistMeta.isEmpty || _currentAyahNumber == null) return false;
    return _playlistMeta.any((m) => m.ayahNumber > _currentAyahNumber!);
  }

  bool get hasPreviousAyah {
    if (_playlistMeta.isEmpty || _currentAyahNumber == null) return false;
    return _playlistMeta.any((m) => m.ayahNumber < _currentAyahNumber!);
  }

  Future<void> skipNext() async {
    if (_playlistMeta.isEmpty) return;
    final currentAyah = _currentAyahNumber ?? _fromAyah;
    final targetIdx = _playlistMeta.indexWhere((m) => m.ayahNumber > currentAyah);
    if (targetIdx != -1) {
      _isPlaybackActive = true;
      await _player.seek(Duration.zero, index: targetIdx);
      if (!_player.playing) {
        await _player.play();
      }
    }
  }

  Future<void> skipPrevious() async {
    if (_playlistMeta.isEmpty) return;
    final currentAyah = _currentAyahNumber ?? _fromAyah;
    final prevAyah = currentAyah - 1;
    final targetIdx = _playlistMeta.indexWhere(
      (m) => m.ayahNumber == prevAyah && m.repeatIndex == 1,
    );
    if (targetIdx != -1) {
      _isPlaybackActive = true;
      await _player.seek(Duration.zero, index: targetIdx);
      if (!_player.playing) {
        await _player.play();
      }
    } else if (_playlistMeta.isNotEmpty) {
      _isPlaybackActive = true;
      await _player.seek(Duration.zero, index: 0);
      if (!_player.playing) {
        await _player.play();
      }
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
