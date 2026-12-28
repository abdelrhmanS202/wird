import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../../hifz/domain/entities/hifz_plan_entity.dart';
import '../../../hifz/presentation/services/quran_speech_service.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';
import '../services/quran_groq_whisper_service.dart';
import '../services/quran_voice_feedback_service.dart';

enum RecitationLockStage {
  idle,
  discovering, // Mic active, nothing selected yet; searching for 1st Ayah
  candidate,   // 1st Ayah matched; waiting for 2nd Ayah to confirm & lock
  locked,      // Confirmed by 2nd Ayah (or manual selection); strict sequence only
}

/// Manages direct Mushaf Voice Recitation (Tarteel mode),
/// sequence locking to current page and strictly sequential Ayahs (no skipping),
/// real-time word-by-word comparison and error detection,
/// and full verification before completion.
class MushafVoiceRecitationController {
  final int Function() getCurrentPage;
  final void Function(int page) onNavigateToPage;
  final void Function(int ayahNumber, {bool delayed}) onScrollToAyah;
  final VoidCallback onAutoProgress;
  final HifzPlanEntity? Function() getActiveHifzPlan;
  final void Function(int planId, int score) onRecordHifzSession;
  final void Function(String message, {bool isSuccess}) onShowSnackBar;
  final VoidCallback notifyListeners;

  final QuranSpeechService _speechService = QuranSpeechService();
  final QuranGroqWhisperService _groqWhisperService = QuranGroqWhisperService.instance;
  final QuranVoiceFeedbackService _voiceFeedbackService = QuranVoiceFeedbackService();

  bool isMicActive = false;
  bool _disposed = false;
  bool isDownloadingModel = false;
  double modelDownloadProgress = 0.0;
  int? voiceActiveAyahNumber;
  String liveSpokenText = '';
  String _handledSpeechText = '';

  // Sequence & Surah Locking State
  RecitationLockStage lockStage = RecitationLockStage.idle;
  int? lockedSurahNumber;
  int? lockedAyahInSurah;
  int consecutiveMatchesInSurah = 0;
  bool isCurrentAyahComplete = false;
  bool isRecitationError = false;
  String? recitationErrorMessage;

  // Timers
  Timer? _inactivitySilenceTimer;
  Timer? _correctionGraceTimer;

  // Targeted Range Recitation
  int? _customVoiceSurahNumber;
  int? _customVoiceEndAyah;
  bool _isAutoNavigating = false;

  // Tarteel Concealment & Fog Mode
  bool isTarteelBlurMode = false;
  final Set<int> revealedAyahsOnPage = {};
  final Map<int, int> revealedWordsCountPerAyah = {};

  MushafVoiceRecitationController({
    required this.getCurrentPage,
    required this.onNavigateToPage,
    required this.onScrollToAyah,
    required this.onAutoProgress,
    required this.getActiveHifzPlan,
    required this.onRecordHifzSession,
    required this.onShowSnackBar,
    required this.notifyListeners,
  });

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  /// Called whenever the page is turned (manually or automatically).
  /// Strictly re-anchors recitation to the first Ayah of the newly visible page.
  void onPageTurned(int pageNumber) {
    if (_disposed) return;
    if (_isAutoNavigating) {
      _isAutoNavigating = false;
      return;
    }
    revealedAyahsOnPage.clear();
    revealedWordsCountPerAyah.clear();
    _clearRecitationError();
    _handledSpeechText = '';
    liveSpokenText = '';
    _speechService.resetInputBuffer();
    _groqWhisperService.resetTranscript();

    if (!isMicActive) {
      lockStage = RecitationLockStage.idle;
      voiceActiveAyahNumber = null;
      lockedSurahNumber = null;
      lockedAyahInSurah = null;
      isCurrentAyahComplete = false;
    } else if (lockStage == RecitationLockStage.discovering) {
      voiceActiveAyahNumber = null;
      lockedSurahNumber = null;
      lockedAyahInSurah = null;
      isCurrentAyahComplete = false;
    } else {
      final pageAyahs = QuranDataSource.getAyahsForPage(pageNumber);
      if (pageAyahs.isNotEmpty) {
        final firstAyah = pageAyahs.first;
        voiceActiveAyahNumber = firstAyah.number;
        lockedSurahNumber = firstAyah.surahNumber ?? QuranDataSource.getSurahForPage(firstAyah.page).number;
        lockedAyahInSurah = firstAyah.numberInSurah;
        isCurrentAyahComplete = false;
      }
    }
    notifyListeners();
  }

  void revealAyah(int ayahNumber, int totalWords) {
    revealedAyahsOnPage.add(ayahNumber);
    revealedWordsCountPerAyah[ayahNumber] = totalWords;
    notifyListeners();
  }

  /// Sets the active recitation target to the specific Ayah the user clicked/tapped on.
  void setVoiceAyah(AyahItem ayah) {
    _clearRecitationError();
    lockStage = RecitationLockStage.locked;
    lockedSurahNumber = ayah.surahNumber ?? QuranDataSource.getSurahForPage(ayah.page).number;
    lockedAyahInSurah = ayah.numberInSurah;
    voiceActiveAyahNumber = ayah.number;
    revealedWordsCountPerAyah[ayah.number] = 0;
    isCurrentAyahComplete = false;
    _handledSpeechText = '';
    liveSpokenText = '';
    _speechService.resetInputBuffer();
    _groqWhisperService.resetTranscript();
    _safeNotify();
    onScrollToAyah(ayah.number, delayed: false);
  }

  void toggleBlurMode() {
    isTarteelBlurMode = !isTarteelBlurMode;
    revealedAyahsOnPage.clear();
    revealedWordsCountPerAyah.clear();
    notifyListeners();
  }

  Future<void> _stopActiveSpeechEngines() async {
    await _groqWhisperService.stopListening();
    await _speechService.stopListening();
  }

  String? _buildCurrentQuranPrompt() {
    final surah = lockedSurahNumber;
    final ayah = lockedAyahInSurah;
    if (surah != null && ayah != null) {
      final parts = <String>[];
      for (int i = 0; i < 3; i++) {
        final item = QuranDataSource.getAyah(surah, ayah + i);
        if (item != null) {
          parts.add(QuranSpeechService.normalizeArabic(item.text));
        }
      }
      return parts.isEmpty ? null : parts.join(' ');
    }

    // In discovering mode, bias Whisper toward Quranic Arabic without locking to a specific Surah
    return 'تلاوة القرآن الكريم برواية حفص عن عاصم';
  }

  int _micToggleGen = 0;

  Future<void> toggleMic({bool preserveLockedTarget = false}) async {
    if (_disposed) return;
    final myGen = ++_micToggleGen;
    if (kDebugMode) {
      debugPrint('[RecitationCtrl] toggleMic(isMicActive=$isMicActive, preserveLockedTarget=$preserveLockedTarget, page=${getCurrentPage()})');
    }
    if (isDownloadingModel) return;

    if (isMicActive) {
      _inactivitySilenceTimer?.cancel();
      _correctionGraceTimer?.cancel();
      _inactivitySilenceTimer = null;
      _correctionGraceTimer = null;

      isMicActive = false;
      lockStage = RecitationLockStage.idle;
      voiceActiveAyahNumber = null;
      lockedSurahNumber = null;
      lockedAyahInSurah = null;
      isCurrentAyahComplete = false;
      revealedWordsCountPerAyah.clear();
      liveSpokenText = '';
      _handledSpeechText = '';
      isRecitationError = false;
      recitationErrorMessage = null;
      _customVoiceSurahNumber = null;
      _customVoiceEndAyah = null;
      _safeNotify();

      await _stopActiveSpeechEngines();
      if (_disposed || myGen != _micToggleGen) return;

      await Future.delayed(const Duration(milliseconds: 100));
      if (_disposed || myGen != _micToggleGen) return;
      await _voiceFeedbackService.playStopSound();
    } else {
      if (!preserveLockedTarget) {
        // Free-start mode: nothing selected until user recites & 2 ayahs confirm!
        lockStage = RecitationLockStage.discovering;
        lockedSurahNumber = null;
        lockedAyahInSurah = null;
        voiceActiveAyahNumber = null;
        revealedWordsCountPerAyah.clear();
        _customVoiceSurahNumber = null;
        _customVoiceEndAyah = null;
      }

      isMicActive = true;
      liveSpokenText = '';
      _handledSpeechText = '';
      isRecitationError = false;
      recitationErrorMessage = null;
      isCurrentAyahComplete = false;
      _safeNotify();

      HapticFeedback.mediumImpact();

      // Pre-warm search index off the UI thread so first voice match doesn't drop frames
      unawaited(QuranDataSource.ensureSearchIndexLoaded());

      String? startupError;
      bool isStarting = true;
      final started = await _groqWhisperService.startListening(
        onResult: (text) => _handleVoiceRecitation(text),
        getPrompt: _buildCurrentQuranPrompt,
        onError: (msg) {
          if (_disposed) return;
          if (isStarting) {
            startupError = msg;
          } else if (isMicActive) {
            _stopDueToOnlineError(msg);
          }
        },
      );
      isStarting = false;
      if (_disposed || myGen != _micToggleGen) {
        if (started) {
          unawaited(_groqWhisperService.stopListening());
        }
        return;
      }

      if (!started) {
        if (kDebugMode) {
          debugPrint('[RecitationCtrl] startListening FAILED: startupError=$startupError');
        }
        isMicActive = false;
        lockStage = RecitationLockStage.idle;
        lockedSurahNumber = null;
        lockedAyahInSurah = null;
        voiceActiveAyahNumber = null;
        _safeNotify();
        onShowSnackBar(
          startupError ?? 'التسميع يتطلب اتصالاً بالإنترنت وصلاحية الميكروفون',
        );
        return;
      }

      _resetInactivityTimer();
    }
  }

  Future<void> startTargetedRecitation({
    required int surahNumber,
    required int startAyah,
    required int endAyah,
  }) async {
    _customVoiceSurahNumber = surahNumber;
    _customVoiceEndAyah = endAyah;
    _clearRecitationError();
    liveSpokenText = '';
    _handledSpeechText = '';
    isCurrentAyahComplete = false;

    final targetPage = QuranDataSource.getPageForSurahAndAyah(surahNumber, startAyah);
    if (targetPage != getCurrentPage()) {
      _isAutoNavigating = true;
      onNavigateToPage(targetPage);
    }

    final startAyahItem = QuranDataSource.getAyah(surahNumber, startAyah);
    if (startAyahItem != null) {
      lockStage = RecitationLockStage.locked;
      lockedSurahNumber = surahNumber;
      lockedAyahInSurah = startAyah;
      voiceActiveAyahNumber = startAyahItem.number;
      revealedWordsCountPerAyah[startAyahItem.number] = 0;
      onScrollToAyah(startAyahItem.number, delayed: true);
    }

    if (!isMicActive) {
      await toggleMic(preserveLockedTarget: true);
    } else {
      notifyListeners();
    }
  }

  void _resetInactivityTimer() {
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = Timer(const Duration(seconds: 40), () {
      if (isMicActive) {
        _triggerInactivityTimeout();
      }
    });
  }

  Future<void> _triggerInactivityTimeout() async {
    if (_disposed) return;
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = null;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;

    await _stopActiveSpeechEngines();
    if (_disposed) return;
    isMicActive = false;
    lockStage = RecitationLockStage.idle;
    voiceActiveAyahNumber = null;
    lockedSurahNumber = null;
    lockedAyahInSurah = null;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    _safeNotify();

    await Future.delayed(const Duration(milliseconds: 100));
    if (_disposed) return;
    await _voiceFeedbackService.playStopSound();
    if (!_disposed) onShowSnackBar('تم إيقاف الميكروفون تلقائياً بعد فترة من السكون');
  }

  Future<void> _stopDueToOnlineError(String message) async {
    if (_disposed) return;
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = null;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;

    await _stopActiveSpeechEngines();
    if (_disposed) return;
    isMicActive = false;
    lockStage = RecitationLockStage.idle;
    voiceActiveAyahNumber = null;
    lockedSurahNumber = null;
    lockedAyahInSurah = null;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    _safeNotify();

    await Future.delayed(const Duration(milliseconds: 100));
    if (_disposed) return;
    await _voiceFeedbackService.playStopSound();
    if (!_disposed) onShowSnackBar(message);
  }

  void _triggerWordMismatch({
    required String expectedWord,
    required String spokenWord,
    String? recognizedWordsFull,
  }) {
    if (expectedWord.isEmpty) return;

    final isNewMismatch = !isRecitationError || recitationErrorMessage?.contains(expectedWord) != true;
    isRecitationError = true;

    if (isNewMismatch) {
      HapticFeedback.heavyImpact();
    }

    if (spokenWord.isNotEmpty) {
      recitationErrorMessage = 'خطأ.. المتوقع: «$expectedWord» وليس «$spokenWord» - أعد قراءة الآية';
    } else {
      recitationErrorMessage = 'خطأ: كلمة ناقصة.. المتوقع: «$expectedWord» - أعد قراءة الآية';
    }

    // Zero the input and reset Ayah word progress back to beginning (تبتدي من الأول والإنبوت يتصفر)
    _handledSpeechText = '';
    liveSpokenText = '';
    final curAyahNum = voiceActiveAyahNumber;
    if (curAyahNum != null) {
      revealedWordsCountPerAyah[curAyahNum] = 0;
    }
    isCurrentAyahComplete = false;
    _speechService.resetInputBuffer();
    _groqWhisperService.resetTranscript();

    _safeNotify();

    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = Timer(const Duration(seconds: 20), () {
      if (_disposed || !isMicActive) return;
      _triggerRecitationStopDueToError();
    });
  }

  void _clearRecitationError() {
    if (!isRecitationError) return;
    isRecitationError = false;
    recitationErrorMessage = null;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;
    _safeNotify();
  }

  Future<void> _triggerRecitationStopDueToError() async {
    if (_disposed) return;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = null;

    await _stopActiveSpeechEngines();
    if (_disposed) return;
    isMicActive = false;
    lockStage = RecitationLockStage.idle;
    voiceActiveAyahNumber = null;
    lockedSurahNumber = null;
    lockedAyahInSurah = null;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    _safeNotify();

    await Future.delayed(const Duration(milliseconds: 100));
    if (_disposed) return;
    await _voiceFeedbackService.playStopSound();
    if (!_disposed) onShowSnackBar('تم إيقاف الميكروفون لتكرار الخطأ وعدم التصحيح');
  }

  int? _getTargetEndAyah(int surahNumber) {
    if (_customVoiceSurahNumber == surahNumber && _customVoiceEndAyah != null) {
      return _customVoiceEndAyah;
    }
    final activeHifz = getActiveHifzPlan();
    if (activeHifz != null && activeHifz.surahNumber == surahNumber) {
      return activeHifz.endAyah;
    }
    return null;
  }

  bool _isRecitationTargetCompleted(int surahNumber, int ayahInSurah) {
    final targetEnd = _getTargetEndAyah(surahNumber);
    final surahInfo = QuranDataSource.surahs.firstWhere(
      (s) => s.number == surahNumber,
      orElse: () => QuranDataSource.surahs.first,
    );

    return (targetEnd != null && ayahInSurah >= targetEnd) ||
        (targetEnd == null && ayahInSurah >= surahInfo.ayahCount);
  }

  void _checkRecitationTargetCompletion(int surahNumber, int ayahInSurah) {
    if (_isRecitationTargetCompleted(surahNumber, ayahInSurah)) {
      final surahInfo = QuranDataSource.surahs.firstWhere(
        (s) => s.number == surahNumber,
        orElse: () => QuranDataSource.surahs.first,
      );
      _triggerRecitationCompletion(surahNumber, ayahInSurah, surahInfo);
    }
  }

  Future<void> _triggerRecitationCompletion(int surahNumber, int ayahInSurah, SurahInfo surahInfo) async {
    if (_disposed) return;
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = null;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;

    await Future.delayed(const Duration(milliseconds: 600));
    if (_disposed) return;

    await _stopActiveSpeechEngines();
    if (_disposed) return;
    await _voiceFeedbackService.playSuccessSound();
    if (_disposed) return;

    final activeHifz = getActiveHifzPlan();
    if (activeHifz != null && activeHifz.surahNumber == surahNumber) {
      onRecordHifzSession(activeHifz.id, 100);
    }

    isMicActive = false;
    lockStage = RecitationLockStage.idle;
    voiceActiveAyahNumber = null;
    lockedSurahNumber = null;
    lockedAyahInSurah = null;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    isCurrentAyahComplete = false;
    _customVoiceSurahNumber = null;
    _customVoiceEndAyah = null;
    _safeNotify();

    onShowSnackBar(
      activeHifz != null
          ? 'مبارك إتمام ورد الحفظ بنجاح! تم إيقاف الميكروفون 🌿'
          : 'ما شاء الله! مبارك إتمام سورة ${surahInfo.name} بالكامل ✨',
      isSuccess: true,
    );
  }

  AyahItem? _getExpectedNextAyah(int surahNumber, int ayahInSurah) {
    final targetEnd = _getTargetEndAyah(surahNumber);
    if (targetEnd != null && ayahInSurah >= targetEnd) {
      return null;
    }

    final currentSurahInfo = QuranDataSource.surahs.firstWhere(
      (s) => s.number == surahNumber,
      orElse: () => QuranDataSource.surahs.first,
    );

    if (ayahInSurah < currentSurahInfo.ayahCount) {
      return QuranDataSource.getAyah(surahNumber, ayahInSurah + 1);
    }

    // If reached end of current surah and no strict limit, advance to next Surah Ayah 1
    if (targetEnd == null && surahNumber < 114) {
      return QuranDataSource.getAyah(surahNumber + 1, 1);
    }

    return null;
  }

  void _updateAyahWordProgress(AyahItem ayah, int matchedWordsCount, int totalWordsCount, {bool hasUnresolved = false}) {
    final currentRevealed = revealedWordsCountPerAyah[ayah.number] ?? 0;
    final newRevealed = max(currentRevealed, matchedWordsCount);
    revealedWordsCountPerAyah[ayah.number] = newRevealed;

    if (lockStage == RecitationLockStage.candidate &&
        consecutiveMatchesInSurah >= 1 &&
        (newRevealed >= 2 || newRevealed >= totalWordsCount)) {
      lockStage = RecitationLockStage.locked;
    }

    if (isTarteelBlurMode && newRevealed >= totalWordsCount) {
      revealedAyahsOnPage.add(ayah.number);
    }
    notifyListeners();

    // STRICT CHECK: Target completion is ONLY verified when ALL words of this Ayah are finished!
    if (matchedWordsCount >= totalWordsCount && !hasUnresolved) {
      isCurrentAyahComplete = true;
      final sNum = ayah.surahNumber ?? QuranDataSource.getSurahForPage(ayah.page).number;
      _checkRecitationTargetCompletion(sNum, ayah.numberInSurah);
    }
  }

  void _advanceRecitationSequence(AyahItem nextAyah, List<String> spokenWords, {int initialWordCount = 0}) {
    _clearRecitationError();

    final pageChanged = nextAyah.page != getCurrentPage();

    final ayahWords = QuranSpeechService.normalizeArabic(nextAyah.text)
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    final isComplete = initialWordCount >= ayahWords.length;

    lockedSurahNumber = nextAyah.surahNumber;
    lockedAyahInSurah = nextAyah.numberInSurah;
    consecutiveMatchesInSurah++;
    if (lockStage == RecitationLockStage.candidate &&
        (initialWordCount >= 2 || (initialWordCount > 0 && isComplete))) {
      lockStage = RecitationLockStage.locked;
    }
    voiceActiveAyahNumber = nextAyah.number;
    isCurrentAyahComplete = isComplete;

    revealedWordsCountPerAyah[nextAyah.number] = initialWordCount;
    if (isTarteelBlurMode && initialWordCount >= ayahWords.length) {
      revealedAyahsOnPage.add(nextAyah.number);
    }
    notifyListeners();

    if (pageChanged) {
      _isAutoNavigating = true;
      onNavigateToPage(nextAyah.page);
      onAutoProgress();
      onScrollToAyah(nextAyah.number, delayed: true);
    } else {
      onScrollToAyah(nextAyah.number, delayed: false);
    }
  }

  String _extractCurrentRecitationSpeech(String rawRecognizedWords) {
    final trimmed = rawRecognizedWords.trim();
    if (_handledSpeechText.isEmpty) return trimmed;
    if (trimmed.startsWith(_handledSpeechText)) {
      return trimmed.substring(_handledSpeechText.length).trim();
    }
    if (trimmed.length < _handledSpeechText.length) {
      _handledSpeechText = '';
      return trimmed;
    }
    return trimmed;
  }

  void _handleVoiceRecitation(String recognizedWords) {
    if (_disposed || !isMicActive) return;

    final currentAttemptSpeech = _extractCurrentRecitationSpeech(recognizedWords);
    debugPrint('[RecitationCtrl] _handleVoiceRecitation raw="$recognizedWords" -> attempt="$currentAttemptSpeech" stage=$lockStage surah=$lockedSurahNumber ayah=$lockedAyahInSurah');
    if (currentAttemptSpeech.isEmpty) return;

    _resetInactivityTimer();
    liveSpokenText = currentAttemptSpeech;
    _safeNotify();

    // 1. Free-start discovery: find 1st Ayah (prioritizing current page, then full Quran)
    final currentPage = getCurrentPage();
    if (lockStage == RecitationLockStage.discovering ||
        lockedSurahNumber == null ||
        lockedAyahInSurah == null) {
      final normDiscovery = QuranSpeechService.normalizeArabic(currentAttemptSpeech);
      final rawDiscoveryWords = normDiscovery.split(' ').where((w) => w.isNotEmpty).toList();
      if (rawDiscoveryWords.isEmpty) return;

      final pageAyahs = QuranDataSource.getAyahsForPage(currentPage);
      final currentPageFirstAyah = pageAyahs.isNotEmpty ? pageAyahs.first : null;
      final discoverySurah = currentPageFirstAyah?.surahNumber ??
          QuranDataSource.getSurahForPage(currentPage).number;
      final discoveryAyahNum = currentPageFirstAyah?.numberInSurah ?? 1;

      final cleanDiscoveryWords = QuranSpeechService.cleanRecitationPrefixes(
        rawDiscoveryWords,
        surahNumber: discoverySurah,
        ayahNumberInSurah: discoveryAyahNum,
      );
      if (cleanDiscoveryWords.isEmpty) return;

      final isSingleMuqattaat = cleanDiscoveryWords.length == 1 &&
          QuranSpeechService.muqattaatPronunciations.containsKey(cleanDiscoveryWords.first);
      if (cleanDiscoveryWords.length < 2 && !isSingleMuqattaat) {
        return; // Wait for at least 2 words before locking onto a candidate ayah
      }

      final candidate = QuranDataSource.findAyahBySpokenText(
        cleanDiscoveryWords.join(' '),
        priorityPage: currentPage,
      );
      if (kDebugMode) {
        debugPrint('[RecitationCtrl] discovery search="${cleanDiscoveryWords.join(' ')}" -> candidate=${candidate?.surahNumber}:${candidate?.numberInSurah}');
      }
      if (candidate == null) return;

      final candSurah = candidate.surahNumber ?? QuranDataSource.getSurahForPage(candidate.page).number;
      lockStage = RecitationLockStage.candidate;
      consecutiveMatchesInSurah = 0;
      lockedSurahNumber = candSurah;
      lockedAyahInSurah = candidate.numberInSurah;
      voiceActiveAyahNumber = candidate.number;
      revealedWordsCountPerAyah[candidate.number] = 0;
      notifyListeners();

      if (candidate.page != currentPage) {
        _isAutoNavigating = true;
        onNavigateToPage(candidate.page);
        onScrollToAyah(candidate.number, delayed: true);
      } else {
        onScrollToAyah(candidate.number, delayed: false);
      }
    }

    final currentSurah = lockedSurahNumber!;
    final currentAyahInSurah = lockedAyahInSurah!;
    final currentAyahItem = QuranDataSource.getAyah(currentSurah, currentAyahInSurah);
    if (currentAyahItem == null) return;

    // 2. Normalize spoken Arabic words
    final normSpoken = QuranSpeechService.normalizeArabic(currentAttemptSpeech);
    final rawSpokenWords = normSpoken.split(' ').where((w) => w.isNotEmpty).toList();
    if (rawSpokenWords.isEmpty) return;

    // 3. Clean optional prefixes (Isti'adhah / Basmalah / Surah name / Ayah index)
    final cleanWords = QuranSpeechService.cleanRecitationPrefixes(
      rawSpokenWords,
      surahNumber: currentSurah,
      ayahNumberInSurah: currentAyahInSurah,
    );

    // If reciter was only saying Isti'adhah, Basmalah or Surah announcement:
    if (cleanWords.isEmpty) {
      _clearRecitationError();
      return;
    }

    final currentConfirmedCount = revealedWordsCountPerAyah[currentAyahItem.number] ?? 0;

    // 4. Extract target words expanding Muqatta'at letters
    final targetWords = QuranSpeechService.normalizeArabic(currentAyahItem.text)
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    final expectedNextAyah = _getExpectedNextAyah(currentSurah, currentAyahInSurah);

    // 5. Strict Word-by-Word Alignment on the CURRENT active Ayah:
    final alignment = QuranSpeechService.alignWordsStrictly(
      targetWords: targetWords,
      spokenWords: cleanWords,
      confirmedCount: currentConfirmedCount,
    );
    if (kDebugMode) {
      debugPrint('[RecitationCtrl] align target=${targetWords.join(' ')} | spoken=${cleanWords.join(' ')} -> matched=${alignment.matchedWordsCount}/${targetWords.length} complete=${alignment.isComplete} mismatch=${alignment.hasUnresolvedMismatch} exp=${alignment.unresolvedExpectedWord} spk=${alignment.unresolvedSpokenWord}');
    }

    // Case A: Correctly recited words!
    if (alignment.matchedWordsCount > currentConfirmedCount) {
      _updateAyahWordProgress(
        currentAyahItem,
        alignment.matchedWordsCount,
        targetWords.length,
        hasUnresolved: alignment.hasUnresolvedMismatch,
      );

      if (!alignment.hasUnresolvedMismatch) {
        _clearRecitationError();

        // If this completed the Ayah:
        if (alignment.isComplete || alignment.matchedWordsCount >= targetWords.length) {
          isCurrentAyahComplete = true;

          // Check if user completed the entire recitation target / Surah:
          if (_isRecitationTargetCompleted(currentSurah, currentAyahInSurah)) {
            final surahInfo = QuranDataSource.surahs.firstWhere(
              (s) => s.number == currentSurah,
              orElse: () => QuranDataSource.surahs.first,
            );
            _triggerRecitationCompletion(currentSurah, currentAyahInSurah, surahInfo);
            return;
          }

          // Advance IMMEDIATELY to the next Ayah without restarting the microphone!
          if (expectedNextAyah != null) {
            _handledSpeechText = recognizedWords;
            liveSpokenText = '';

            // Advance through any subsequent Ayahs also completed in this same burst:
            AyahItem activeNext = expectedNextAyah;
            int nextMatched = 0;
            List<String> nextSpokenWords = [];
            int consumedEnd = alignment.consumedSpokenEnd > 0
                ? alignment.consumedSpokenEnd
                : targetWords.length;

            while (cleanWords.length > consumedEnd) {
              final remainingWords = cleanWords.sublist(consumedEnd);
              final nextTargetWords = QuranSpeechService.normalizeArabic(activeNext.text)
                  .split(' ')
                  .where((w) => w.isNotEmpty)
                  .toList();
              final nextAlign = QuranSpeechService.alignWordsStrictly(
                targetWords: nextTargetWords,
                spokenWords: remainingWords,
                confirmedCount: 0,
              );

              if (nextAlign.matchedWordsCount > 0) {
                nextMatched = nextAlign.matchedWordsCount;
                nextSpokenWords = remainingWords;

                final nextIsComplete =
                    (nextAlign.isComplete || nextMatched >= nextTargetWords.length) &&
                    !nextAlign.hasUnresolvedMismatch;
                if (nextIsComplete) {
                  // Mark this intermediate Ayah as revealed/completed and continue to the one after!
                  revealedWordsCountPerAyah[activeNext.number] = nextTargetWords.length;
                  if (isTarteelBlurMode) {
                    revealedAyahsOnPage.add(activeNext.number);
                  }
                  final activeSurah = activeNext.surahNumber ??
                      QuranDataSource.getSurahForPage(activeNext.page).number;
                  if (_isRecitationTargetCompleted(activeSurah, activeNext.numberInSurah)) {
                    _advanceRecitationSequence(
                      activeNext,
                      nextSpokenWords,
                      initialWordCount: nextTargetWords.length,
                    );
                    _checkRecitationTargetCompletion(activeSurah, activeNext.numberInSurah);
                    return;
                  }
                  final followingAyah = _getExpectedNextAyah(activeSurah, activeNext.numberInSurah);
                  if (followingAyah == null) break;
                  activeNext = followingAyah;
                  nextMatched = 0;
                  nextSpokenWords = [];
                  consumedEnd += nextAlign.consumedSpokenEnd > 0
                      ? nextAlign.consumedSpokenEnd
                      : nextTargetWords.length;
                  continue;
                }
                break;
              } else if (!nextAlign.isInFlightPrefix) {
                // Out of order: user recited wrong words after finishing Ayah
                _advanceRecitationSequence(
                  activeNext,
                  [],
                  initialWordCount: 0,
                );
                final expWord = nextAlign.unresolvedExpectedWord ??
                    nextAlign.expectedWord ??
                    (nextTargetWords.isNotEmpty ? nextTargetWords.first : '');
                final spkWord = nextAlign.unresolvedSpokenWord ??
                    nextAlign.spokenWord ??
                    (remainingWords.isNotEmpty ? remainingWords.first : '');
                _triggerWordMismatch(
                  expectedWord: expWord,
                  spokenWord: spkWord,
                  recognizedWordsFull: recognizedWords,
                );
                return;
              } else {
                break;
              }
            }

            _advanceRecitationSequence(
              activeNext,
              nextSpokenWords,
              initialWordCount: nextMatched,
            );
          }
          return;
        }

        return;
      }

      // Recited some words correctly, but trailing word has a mismatch:
      final mismatchWord = alignment.unresolvedExpectedWord ?? alignment.expectedWord;
      final spkWord = alignment.unresolvedSpokenWord ?? alignment.spokenWord ?? '';
      if (mismatchWord != null && mismatchWord.isNotEmpty) {
        _triggerWordMismatch(
          expectedWord: mismatchWord,
          spokenWord: spkWord,
          recognizedWordsFull: recognizedWords,
        );
      }
      return;
    }

    // Case B: In-flight partial word prefix being pronounced (e.g. "المسـ" for "المستقيم")
    if (alignment.isInFlightPrefix) {
      return;
    }

    // Case C: Spoken words match already confirmed sequence / pause
    if (!alignment.hasMismatch && !alignment.hasUnresolvedMismatch) {
      return;
    }

    // Case D: Strict Word Mismatch or Out-of-Order Ayah Recited!
    // If still in candidate stage with 0 confirmed words on the 2nd ayah, allow re-discovering if it matches another ayah
    if (lockStage == RecitationLockStage.candidate &&
        currentConfirmedCount == 0 &&
        cleanWords.length >= 2) {
      final altCandidate = QuranDataSource.findAyahBySpokenText(
        cleanWords.join(' '),
        priorityPage: currentPage,
      );
      if (altCandidate != null && altCandidate.number != currentAyahItem.number) {
        final altSurah = altCandidate.surahNumber ?? QuranDataSource.getSurahForPage(altCandidate.page).number;
        consecutiveMatchesInSurah = 0;
        lockedSurahNumber = altSurah;
        lockedAyahInSurah = altCandidate.numberInSurah;
        voiceActiveAyahNumber = altCandidate.number;
        revealedWordsCountPerAyah[altCandidate.number] = 0;
        _clearRecitationError();
        if (altCandidate.page != currentPage) {
          _isAutoNavigating = true;
          onNavigateToPage(altCandidate.page);
          onScrollToAyah(altCandidate.number, delayed: true);
        } else {
          onScrollToAyah(altCandidate.number, delayed: false);
        }
        notifyListeners();
        return;
      }
    }

    final mismatchWord = alignment.unresolvedExpectedWord ?? alignment.expectedWord ?? (currentConfirmedCount < targetWords.length ? targetWords[currentConfirmedCount] : '');
    final spkWord = alignment.unresolvedSpokenWord ?? alignment.spokenWord ?? (cleanWords.isNotEmpty ? cleanWords.last : '');

    if (mismatchWord.isNotEmpty) {
      _triggerWordMismatch(
        expectedWord: mismatchWord,
        spokenWord: spkWord,
        recognizedWordsFull: recognizedWords,
      );
    }
  }

  void dispose() {
    _disposed = true;
    _inactivitySilenceTimer?.cancel();
    _correctionGraceTimer?.cancel();
    _stopActiveSpeechEngines();
    _speechService.dispose();
    _voiceFeedbackService.dispose();
  }
}
