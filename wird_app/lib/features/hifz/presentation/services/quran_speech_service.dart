import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../../protection/data/datasources/protection_native_data_source.dart';

class QuranSpeechService {
  final SpeechToText _speech = SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;
  bool _userWantsListening = false;
  bool _isStartingOrStopping = false;
  bool _isDisposed = false;
  int _consecutiveFatalErrors = 0;
  static const int _maxFatalRetries = 4;
  Timer? _restartDebounceTimer;
  Function(String recognizedWords)? _activeResultCallback;
  String _currentLocaleId = 'ar_SA';

  final ValueNotifier<bool> isListeningNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String?> errorNotifier = ValueNotifier<String?>(null);

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;

  /// Initializes speech recognition engine with Arabic locale preference
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    try {
      _isInitialized = await _speech.initialize(
        onError: (val) {
          debugPrint('Speech error: ${val.errorMsg}');
          _handleSpeechError(val.errorMsg);
        },
        onStatus: (status) {
          debugPrint('Speech status: $status');
          _handleSpeechStatus(status);
        },
        debugLogging: false,
      );

      if (!_isInitialized) {
        // Fallback: check microphone permission, request if needed, then re-initialize
        try {
          final hasPerm = await _speech.hasPermission;
          if (!hasPerm) {
            await ProtectionNativeDataSourceImpl().requestMicrophonePermission();
            _isInitialized = await _speech.initialize(
              onError: (val) {
                debugPrint('Speech error: ${val.errorMsg}');
                _handleSpeechError(val.errorMsg);
              },
              onStatus: (status) {
                debugPrint('Speech status: $status');
                _handleSpeechStatus(status);
              },
              debugLogging: false,
            );
          }
        } catch (_) {}
      }

      if (_isInitialized) {
        await _resolveBestArabicLocale();
      }

      return _isInitialized;
    } catch (e) {
      debugPrint('Speech initialization failed: $e');
      errorNotifier.value = 'تعذر تهيئة محرك التعرّف الصوتي: $e';
      return false;
    }
  }

  Future<void> _resolveBestArabicLocale() async {
    try {
      final available = await _speech.locales();
      if (available.isNotEmpty) {
        LocaleName? bestAr;
        for (final l in available) {
          final id = l.localeId.toLowerCase().replaceAll('-', '_');
          if (id.startsWith('ar_sa')) {
            bestAr = l;
            break;
          } else if (id.startsWith('ar_eg') || id.startsWith('ar_ae')) {
            bestAr = l;
          } else if (bestAr == null && id.startsWith('ar')) {
            bestAr = l;
          }
        }

        if (bestAr != null) {
          _currentLocaleId = bestAr.localeId;
        } else {
          _currentLocaleId = 'ar_SA';
        }
        debugPrint('Selected speech locale: $_currentLocaleId');
      }
    } catch (_) {
      _currentLocaleId = 'ar_SA';
    }
  }

  void _handleSpeechStatus(String status) {
    if (_isDisposed) return;
    if (status == 'listening') {
      _consecutiveFatalErrors = 0;
      _isListening = true;
      isListeningNotifier.value = true;
      errorNotifier.value = null;
    } else if (status == 'done' || status == 'notListening') {
      _isListening = false;
      isListeningNotifier.value = false;

      // Debounced safe resume
      _scheduleRestart();
    }
  }

  void _handleSpeechError(String errorMsg) {
    if (_isDisposed) return;
    if (errorMsg == 'error_speech_timeout' || errorMsg == 'error_no_match') {
      // Normal pause during recitation or silence between Ayahs: auto-restart safely
      _consecutiveFatalErrors = 0;
      _scheduleRestart();
    } else if (errorMsg == 'error_permission') {
      _isListening = false;
      _userWantsListening = false;
      isListeningNotifier.value = false;
      errorNotifier.value = 'يرجى منح تطبيق وِرد إذن الوصول للميكروفون من إعدادات الهاتف';
    } else if (errorMsg == 'error_network' ||
        errorMsg == 'error_audio' ||
        errorMsg == 'error_server') {
      _consecutiveFatalErrors++;
      if (_consecutiveFatalErrors > _maxFatalRetries) {
        _restartDebounceTimer?.cancel();
        _isListening = false;
        _userWantsListening = false;
        isListeningNotifier.value = false;
        errorNotifier.value = 'تعذر الاتصال بخدمة التعرف الصوتي، يرجى المحاولة لاحقاً';
      } else {
        final backoffMs = 500 * (1 << (_consecutiveFatalErrors - 1));
        _scheduleRestart(delay: Duration(milliseconds: backoffMs));
      }
    } else {
      // Non-fatal transient errors: attempt graceful recovery with modest backoff
      _scheduleRestart(delay: const Duration(milliseconds: 600));
    }
  }

  /// Debounced restart ensuring only a single flight listen call is triggered
  void _scheduleRestart({Duration delay = const Duration(milliseconds: 300)}) {
    if (_isDisposed || !_userWantsListening || _activeResultCallback == null) return;
    _restartDebounceTimer?.cancel();
    _restartDebounceTimer = Timer(delay, () {
      if (!_isDisposed && _userWantsListening && !_speech.isListening && !_isStartingOrStopping) {
        _restartListening();
      }
    });
  }

  Future<void> _restartListening() async {
    if (!_userWantsListening || _activeResultCallback == null || _isStartingOrStopping) return;
    if (_speech.isListening) return;

    _isStartingOrStopping = true;
    try {
      await _speech.listen(
        onResult: (result) {
          if (_userWantsListening && _activeResultCallback != null) {
            _activeResultCallback!(result.recognizedWords);
          }
        },
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          cancelOnError: false,
          partialResults: true,
          pauseFor: const Duration(seconds: 8),
          listenFor: const Duration(minutes: 15),
          localeId: _currentLocaleId,
        ),
      );
      if (_isDisposed) return;
      _isListening = true;
      isListeningNotifier.value = true;
    } catch (e) {
      if (kDebugMode) debugPrint('Speech auto-restart notice: $e');
    } finally {
      _isStartingOrStopping = false;
    }
  }

  /// Starts listening to the microphone for Arabic speech
  Future<bool> startListening({
    required Function(String recognizedWords) onResult,
    String? localeId,
  }) async {
    if (_isDisposed) return false;
    _restartDebounceTimer?.cancel();
    _consecutiveFatalErrors = 0;
    _userWantsListening = true;
    _activeResultCallback = onResult;
    errorNotifier.value = null;

    final ready = await initialize();
    if (_isDisposed) return false;
    if (!ready) {
      errorNotifier.value = 'محرك الصوت غير متوفر أو لم يتم منح صلاحية الميكروفون';
      _userWantsListening = false;
      return false;
    }

    if (localeId != null && localeId.isNotEmpty) {
      _currentLocaleId = localeId;
    } else if (!_currentLocaleId.toLowerCase().startsWith('ar')) {
      _currentLocaleId = 'ar_SA';
    }

    _isStartingOrStopping = true;
    try {
      if (_speech.isListening) {
        await _speech.stop();
        await Future.delayed(const Duration(milliseconds: 100));
      }
      if (_isDisposed) return false;

      await _speech.listen(
        onResult: (result) {
          if (_userWantsListening) {
            onResult(result.recognizedWords);
          }
        },
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          cancelOnError: false,
          partialResults: true,
          pauseFor: const Duration(seconds: 8),
          listenFor: const Duration(minutes: 15),
          localeId: _currentLocaleId,
        ),
      );
      if (_isDisposed) return false;
      _isListening = true;
      isListeningNotifier.value = true;
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('Start listening error: $e');
      _isListening = false;
      _userWantsListening = false;
      if (!_isDisposed) {
        isListeningNotifier.value = false;
        errorNotifier.value = 'تعذر بدء الاستماع: $e';
      }
      return false;
    } finally {
      _isStartingOrStopping = false;
    }
  }

  /// Stops microphone listening
  Future<void> stopListening() async {
    _restartDebounceTimer?.cancel();
    _userWantsListening = false;
    _activeResultCallback = null;
    _isListening = false;
    if (!_isDisposed) {
      isListeningNotifier.value = false;
    }
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {}
  }

  /// Cancels listening immediately
  Future<void> cancelListening() async {
    _restartDebounceTimer?.cancel();
    _userWantsListening = false;
    _activeResultCallback = null;
    _isListening = false;
    if (!_isDisposed) isListeningNotifier.value = false;
    try {
      await _speech.cancel();
    } catch (_) {}
  }

  /// Releases timers, listeners, and notifiers when the service is no longer needed
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _restartDebounceTimer?.cancel();
    _userWantsListening = false;
    _activeResultCallback = null;
    _isListening = false;
    try {
      _speech.cancel();
    } catch (_) {}
    isListeningNotifier.dispose();
    errorNotifier.dispose();
  }

  /// Resets the speech recognition engine so recognized words restart from empty
  Future<void> resetInputBuffer() async {
    if (!_userWantsListening || _activeResultCallback == null || _isStartingOrStopping) return;
    _isStartingOrStopping = true;
    try {
      if (_speech.isListening) {
        await _speech.stop();
        await Future.delayed(const Duration(milliseconds: 60));
      }
      if (_userWantsListening && _activeResultCallback != null) {
        await _speech.listen(
          onResult: (result) {
            if (_userWantsListening && _activeResultCallback != null) {
              _activeResultCallback!(result.recognizedWords);
            }
          },
          listenOptions: SpeechListenOptions(
            listenMode: ListenMode.dictation,
            cancelOnError: false,
            partialResults: true,
            pauseFor: const Duration(seconds: 8),
            listenFor: const Duration(minutes: 15),
            localeId: _currentLocaleId,
          ),
        );
        _isListening = true;
        isListeningNotifier.value = true;
      }
    } catch (e) {
      debugPrint('Reset input buffer notice: $e');
    } finally {
      _isStartingOrStopping = false;
    }
  }

  // -------------------------------------------------------------
  // Arabic Quranic Normalization & Fuzzy Word Alignment Engine
  // -------------------------------------------------------------

  /// Strips all Tashkeel, Tajweed symbols, and normalizes Arabic phonetics
  static String normalizeArabic(String input) {
    if (input.isEmpty) return '';

    String text = input;

    // 1. Handle Alif Maqsurah and Waw with dagger Alif (e.g. ٱلصَّلَوٰةَ, عَلَىٰ, مُوسَىٰ)
    text = text.replaceAll('و\u0670', 'ا');
    text = text.replaceAll('ى\u0670', 'ى');
    text = text.replaceAll('ي\u0670', 'ي');
    text = text.replaceAll('ئ\u0670', 'ي');

    // 2. Convert standalone Superscript dagger Alif (\u0670) to standard Alif (ا) BEFORE stripping Tashkeel
    // e.g. مَٰلِكِ -> مالك , ٱلصِّرَٰطَ -> الصراط , ٱلْعَٰلَمِينَ -> العالمين
    text = text.replaceAll('\u0670', 'ا');

    // 3. Remove Tashkeel (Fathah, Dammah, Kasrah, Sukoon, Shaddah, Tanween)
    text = text.replaceAll(RegExp(r'[\u064B-\u065F]'), '');

    // 3. Remove Quranic stops, pauses, and Sajda symbols (U+06D6 - U+06ED, U+0610 - U+061A)
    text = text.replaceAll(
      RegExp(r'[\u0610-\u061A\u06D6-\u06ED\u06DF\u06E0\u06E2\u06E3\u06E4\u06E5\u06E6\u06E7\u06E8\u06EA\u06EB\u06EC]'),
      '',
    );

    // 4. Remove punctuation, digits and special symbols
    text = text.replaceAll(RegExp(r'[\.,\/#!$%\^&\*;:{}=\-_~()؟؛«»"\[\]\u0660-\u0669\u06F0-\u06F90-9۝]'), '');
    text = text.replaceAll("'", '');
    text = text.replaceAll('`', '');

    // 5. Separate common compounds produced by speech-to-text
    text = text.replaceAll('الحمدلله', 'الحمد لله');
    text = text.replaceAll('بسمالله', 'بسم الله');
    text = text.replaceAll('انشاءالله', 'ان شاء الله');
    text = text.replaceAll('ان شاءالله', 'ان شاء الله');
    text = text.replaceAll('ماشاءالله', 'ما شاء الله');
    text = text.replaceAll('سبحانالله', 'سبحان الله');
    text = text.replaceAll('رسولالله', 'رسول الله');
    text = text.replaceAll('عبدالله', 'عبد الله');

    // 6. Normalize Alefs
    text = text.replaceAll('ءا', 'ا');
    text = text.replaceAll('ءو', 'و');
    text = text.replaceAll('ءي', 'ي');
    text = text.replaceAll(RegExp(r'[أإآٱ]'), 'ا');

    // 7. Normalize Yaa / Alif Maqsurah
    text = text.replaceAll('ى', 'ي');

    // 8. Normalize Taa Marbootah and Haa for verbal matching
    text = text.replaceAll('ة', 'ه');

    // 9. Normalize Hamza variants
    text = text.replaceAll(RegExp(r'[ؤئ]'), 'ء');

    // 10. Normalize words that have unwritten Alif in standard modern Arabic spelling
    text = text.replaceAll('الرحمان', 'الرحمن');
    text = text.replaceAll('هاذا', 'هذا');
    text = text.replaceAll('هاذه', 'هذه');
    text = text.replaceAll('هاذان', 'هذان');
    text = text.replaceAll('هاؤلاء', 'هؤلاء');
    text = text.replaceAll('ذالك', 'ذلك');
    text = text.replaceAll('لاكن', 'لكن');
    text = text.replaceAll('اولائك', 'اولءك');
    text = text.replaceAll('اولئك', 'اولءك');
    text = text.replaceAll('اسراءيل', 'اسرءيل');
    text = text.replaceAll('اسرائيل', 'اسرءيل');

    // 11. Trim and unify multiple spaces
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    return text;
  }

  /// Authentic pronunciations of Quranic Disjointed Letters (الحروف المقطعة)
  static const Map<String, String> muqattaatPronunciations = {
    'الم': 'الف لام ميم',
    'المص': 'الف لام ميم صاد',
    'الر': 'الف لام را',
    'المر': 'الف لام ميم را',
    'كهيعص': 'كاف ها يا عين صاد',
    'طه': 'طا ها',
    'طسم': 'طا سين ميم',
    'طس': 'طا سين',
    'يس': 'يا سين',
    'ص': 'صاد',
    'حم': 'حا ميم',
    'عسق': 'عين سين قاف',
    'ق': 'قاف',
    'ن': 'نون',
  };

  /// Extracts the target words for Quranic recitation, expanding Muqatta'at (Disjointed letters)
  /// to their authentic spoken names (e.g. "الم" -> "الف لام ميم") so voice recognition matches word-by-word.
  static List<String> getRecitationTargetWords(String ayahText) {
    final norm = normalizeArabic(ayahText);
    final words = norm.split(' ').where((w) => w.isNotEmpty).toList();
    final List<String> result = [];
    for (final w in words) {
      if (muqattaatPronunciations.containsKey(w)) {
        final expanded = muqattaatPronunciations[w]!.split(' ');
        result.addAll(expanded);
      } else {
        result.add(w);
      }
    }
    return result;
  }

  /// Calculates Levenshtein edit distance between two strings
  static int levenshtein(String s1, String s2) {
    if (s1 == s2) return 0;
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    List<int> v0 = List<int>.generate(s2.length + 1, (i) => i);
    List<int> v1 = List<int>.filled(s2.length + 1, 0);

    for (int i = 0; i < s1.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < s2.length; j++) {
        int cost = (s1[i] == s2[j]) ? 0 : 1;
        v1[j + 1] = min(v1[j] + 1, min(v0[j + 1] + 1, v0[j] + cost));
      }
      for (int j = 0; j <= s2.length; j++) {
        v0[j] = v1[j];
      }
    }
    return v1[s2.length];
  }

  /// Determines if a spoken word matches the target Ayah word with high confidence
  static bool isWordMatch(String spokenWord, String targetWord) {
    final normSpoken = normalizeArabic(spokenWord);
    final normTarget = normalizeArabic(targetWord);

    if (normSpoken.isEmpty || normTarget.isEmpty) return false;
    if (normSpoken == normTarget) return true;

    // Check if one contains the other with standard Arabic prefixes (و, ف, ب, ل)
    if (normSpoken.length >= 2 && normTarget.length >= 2) {
      if (normSpoken == 'و$normTarget' || normTarget == 'و$normSpoken') return true;
      if (normSpoken == 'ف$normTarget' || normTarget == 'ف$normSpoken') return true;
      if (normSpoken == 'ب$normTarget' || normTarget == 'ب$normSpoken') return true;
      if (normSpoken == 'ل$normTarget' || normTarget == 'ل$normSpoken') return true;
    }

    // Levenshtein typo tolerance
    final dist = levenshtein(normSpoken, normTarget);
    final maxLen = max(normSpoken.length, normTarget.length);

    if (maxLen <= 2) return dist == 0;
    if (maxLen <= 4) return dist <= 1;
    if (maxLen <= 6) return dist <= 1;
    return dist <= 2;
  }

  /// Strict word match: exact matching after Arabic normalization without forgiving prefixes or substituted letters
  static bool isStrictWordMatch(String spokenWord, String targetWord) {
    final normSpoken = normalizeArabic(spokenWord);
    final normTarget = normalizeArabic(targetWord);

    if (normSpoken.isEmpty || normTarget.isEmpty) return false;
    return normSpoken == normTarget;
  }

  /// Cleans optional opening recitations (Isti'adhah or Basmalah) when beginning a Surah or Ayah
  static List<String> cleanRecitationPrefixes(
    List<String> words, {
    required int surahNumber,
    required int ayahNumberInSurah,
  }) {
    List<String> result = List<String>.from(words);

    // 1. Strip Isti'adhah: "أعوذ بالله من الشيطان الرجيم" (only when >= 2 prefix words match)
    const istiadhah = ['اعوذ', 'بالله', 'من', 'الشيطان', 'الرجيم'];
    int matchedIstiadhah = 0;
    while (matchedIstiadhah < result.length && matchedIstiadhah < istiadhah.length) {
      if (normalizeArabic(result[matchedIstiadhah]) == istiadhah[matchedIstiadhah]) {
        matchedIstiadhah++;
      } else {
        break;
      }
    }
    if (matchedIstiadhah >= 2) {
      result = result.sublist(matchedIstiadhah);
    }

    // 2. Strip Basmalah: "بسم الله الرحمن الرحيم" (only when >= 2 prefix words match)
    // Only strip if this is NOT Al-Fatiha Ayah 1 (where Basmalah IS Ayah 1)
    if (!(surahNumber == 1 && ayahNumberInSurah == 1)) {
      const basmalah = ['بسم', 'الله', 'الرحمن', 'الرحيم'];
      int matchedBasmalah = 0;
      while (matchedBasmalah < result.length && matchedBasmalah < basmalah.length) {
        if (normalizeArabic(result[matchedBasmalah]) == basmalah[matchedBasmalah]) {
          matchedBasmalah++;
        } else {
          break;
        }
      }
      if (matchedBasmalah >= 2) {
        result = result.sublist(matchedBasmalah);
      }
    }

    return result;
  }

  /// Strictly aligns spoken words against target Ayah words word-by-word.
  /// Detects extra letters, wrong words, and word omissions without false errors on pauses,
  /// and supports streaming multi-Ayah speech without freezing.
  static WordAlignmentResult alignWordsStrictly({
    required List<String> targetWords,
    required List<String> spokenWords,
    int confirmedCount = 0,
  }) {
    if (targetWords.isEmpty) {
      return const WordAlignmentResult(matchedWordsCount: 0, isComplete: true);
    }
    if (spokenWords.isEmpty) {
      return WordAlignmentResult(
        matchedWordsCount: confirmedCount,
        isComplete: confirmedCount >= targetWords.length,
      );
    }

    // Track best alignment across all possible starting positions in spokenWords and targetWords
    int bestMatchedCount = confirmedCount;
    int bestConsumedEnd = 0;
    bool bestHasUnresolved = false;
    String? bestUnresolvedExpected;
    String? bestUnresolvedSpoken;
    bool foundAnyAlignment = false;

    // Search for where targetWords aligns in spokenWords.
    // spokenWords may have preceding words from earlier Ayahs, so we search all s.
    for (int s = 0; s < spokenWords.length; s++) {
      final int maxTStart = min(confirmedCount, targetWords.length - 1);
      for (int tStart = maxTStart; tStart >= 0; tStart--) {
        int t = tStart;
        int k = s;
        int matched = 0;
        String? firstUnresolvedExp;
        String? firstUnresolvedSpk;

        while (t < targetWords.length && k < spokenWords.length) {
          final targetW = targetWords[t];
          final spokenW = spokenWords[k];

          if (isStrictWordMatch(spokenW, targetW)) {
            matched++;
            t++;
            k++;
          } else if (isWordMatch(spokenW, targetW)) {
            // Letter-level discrepancy (e.g. missing 'و' in "وهو" vs "هو", or extra 'و' in "وذلك" vs "ذلك")
            firstUnresolvedExp ??= targetW;
            firstUnresolvedSpk ??= spokenW;
            matched++;
            t++;
            k++;
          } else if (muqattaatPronunciations.containsKey(targetW)) {
            // Authentic verbal matching for Muqatta'at letters (e.g. target "الم" vs spoken ["الف", "لام", "ميم"])
            final letters = muqattaatPronunciations[targetW]!.split(' ');
            int lIdx = 0;
            while (lIdx < letters.length && (k + lIdx) < spokenWords.length) {
              if (isWordMatch(spokenWords[k + lIdx], letters[lIdx])) {
                lIdx++;
              } else {
                break;
              }
            }
            if (lIdx == letters.length) {
              matched++;
              t++;
              k += letters.length;
            } else if (lIdx > 0 && (k + lIdx) == spokenWords.length) {
              // Partial in-flight prefix of the disjointed letters
              break;
            } else {
              firstUnresolvedExp ??= targetW;
              firstUnresolvedSpk ??= spokenW;
              break;
            }
          } else {
            // Mismatch: spokenW does NOT match targetW.
            // In strict Quranic recitation, missing or incorrect words must NOT be skipped.
            firstUnresolvedExp ??= targetW;
            firstUnresolvedSpk ??= spokenW;
            break;
          }
        }

        if (matched > 0) {
          foundAnyAlignment = true;
          final totalProgress = tStart + matched;
          if (totalProgress > bestMatchedCount || (totalProgress == bestMatchedCount && firstUnresolvedExp == null)) {
            bestMatchedCount = totalProgress;
            bestConsumedEnd = k;
            bestHasUnresolved = firstUnresolvedExp != null;
            bestUnresolvedExpected = firstUnresolvedExp;
            bestUnresolvedSpoken = firstUnresolvedSpk;
          }
        }
      }
    }

    // A. Did spokenWords advance or match target words?
    if (foundAnyAlignment && bestMatchedCount >= confirmedCount) {
      final isFullyComplete = bestMatchedCount >= targetWords.length && !bestHasUnresolved;
      return WordAlignmentResult(
        matchedWordsCount: bestMatchedCount,
        consumedSpokenEnd: bestConsumedEnd,
        isComplete: isFullyComplete,
        hasMismatch: bestHasUnresolved,
        expectedWord: bestUnresolvedExpected,
        spokenWord: bestUnresolvedSpoken,
        hasUnresolvedMismatch: bestHasUnresolved,
        unresolvedExpectedWord: bestUnresolvedExpected,
        unresolvedSpokenWord: bestUnresolvedSpoken,
      );
    }

    // B. Check for in-flight partial word prefix (e.g. "المستـ" for "المستقيم")
    final expectedIndex = confirmedCount.clamp(0, targetWords.length - 1);
    final expectedWord = targetWords[expectedIndex];
    final lastSpoken = spokenWords.last;
    final normExpected = normalizeArabic(expectedWord);
    final normLastSpoken = normalizeArabic(lastSpoken);

    if (normLastSpoken.length >= 2 && normExpected.startsWith(normLastSpoken)) {
      return WordAlignmentResult(
        matchedWordsCount: confirmedCount,
        isInFlightPrefix: true,
        isComplete: false,
      );
    }

    if (muqattaatPronunciations.containsKey(normExpected)) {
      final letters = muqattaatPronunciations[normExpected]!.split(' ');
      if (spokenWords.length <= letters.length) {
        bool isSub = true;
        for (int i = 0; i < spokenWords.length; i++) {
          if (!isWordMatch(spokenWords[i], letters[i])) {
            isSub = false;
            break;
          }
        }
        if (isSub) {
          return WordAlignmentResult(
            matchedWordsCount: confirmedCount,
            isInFlightPrefix: true,
            isComplete: false,
          );
        }
      }
    }

    // C. Mismatch detected
    return WordAlignmentResult(
      matchedWordsCount: confirmedCount,
      hasMismatch: true,
      expectedWord: expectedWord,
      spokenWord: spokenWords.first,
      isComplete: false,
      hasUnresolvedMismatch: true,
      unresolvedExpectedWord: expectedWord,
      unresolvedSpokenWord: spokenWords.first,
    );
  }
}

class WordAlignmentResult {
  final int matchedWordsCount;
  final int consumedSpokenEnd;
  final bool hasMismatch;
  final String? expectedWord;
  final String? spokenWord;
  final bool isComplete;
  final bool isInFlightPrefix;
  final bool hasUnresolvedMismatch;
  final String? unresolvedExpectedWord;
  final String? unresolvedSpokenWord;

  const WordAlignmentResult({
    required this.matchedWordsCount,
    this.consumedSpokenEnd = 0,
    this.hasMismatch = false,
    this.expectedWord,
    this.spokenWord,
    this.isComplete = false,
    this.isInFlightPrefix = false,
    this.hasUnresolvedMismatch = false,
    this.unresolvedExpectedWord,
    this.unresolvedSpokenWord,
  });
}
