import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../../hifz/domain/entities/hifz_plan_entity.dart';
import '../../../hifz/presentation/services/quran_speech_service.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';
import '../services/quran_voice_feedback_service.dart';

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
  final QuranVoiceFeedbackService _voiceFeedbackService = QuranVoiceFeedbackService();

  bool isMicActive = false;
  int? voiceActiveAyahNumber;
  String liveSpokenText = '';
  String _handledSpeechText = '';

  // Sequence & Surah Locking State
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

  /// Called whenever the page is turned (manually or automatically).
  /// Strictly re-anchors recitation to the first Ayah of the newly visible page.
  void onPageTurned(int pageNumber) {
    revealedAyahsOnPage.clear();
    revealedWordsCountPerAyah.clear();
    _clearRecitationError();
    _handledSpeechText = '';
    liveSpokenText = '';
    _speechService.resetInputBuffer();

    final pageAyahs = QuranDataSource.getAyahsForPage(pageNumber);
    if (pageAyahs.isNotEmpty) {
      final firstAyah = pageAyahs.first;
      voiceActiveAyahNumber = firstAyah.number;
      lockedSurahNumber = firstAyah.surahNumber ?? QuranDataSource.getSurahForPage(firstAyah.page).number;
      lockedAyahInSurah = firstAyah.numberInSurah;
      isCurrentAyahComplete = false;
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
    lockedSurahNumber = ayah.surahNumber ?? QuranDataSource.getSurahForPage(ayah.page).number;
    lockedAyahInSurah = ayah.numberInSurah;
    voiceActiveAyahNumber = ayah.number;
    revealedWordsCountPerAyah[ayah.number] = 0;
    isCurrentAyahComplete = false;
    _handledSpeechText = liveSpokenText;
    liveSpokenText = '';
    _speechService.resetInputBuffer();
    notifyListeners();
    onScrollToAyah(ayah.number, delayed: false);
    onShowSnackBar('تم تحديد آية (${ayah.numberInSurah}) لبدء التسميع');
  }

  void toggleBlurMode() {
    isTarteelBlurMode = !isTarteelBlurMode;
    revealedAyahsOnPage.clear();
    revealedWordsCountPerAyah.clear();
    notifyListeners();

    onShowSnackBar(
      isTarteelBlurMode
          ? 'تم تفعيل وضع العدسة (ترتيل): الآيات محجوبة بضباب لاختبار الحفظ، اضغط على أي آية لكشفها أو رتل بالصوت'
          : 'تم إلغاء الضباب: عودة المصحف للوضع الطبيعي',
      isSuccess: isTarteelBlurMode,
    );
  }

  Future<void> toggleMic() async {
    if (isMicActive) {
      _inactivitySilenceTimer?.cancel();
      _correctionGraceTimer?.cancel();
      _inactivitySilenceTimer = null;
      _correctionGraceTimer = null;

      await _speechService.stopListening();
      isMicActive = false;
      liveSpokenText = '';
      _handledSpeechText = '';
      isRecitationError = false;
      recitationErrorMessage = null;
      _customVoiceSurahNumber = null;
      _customVoiceEndAyah = null;
      notifyListeners();

      await Future.delayed(const Duration(milliseconds: 100));
      await _voiceFeedbackService.playStopSound();
    } else {
      isMicActive = true;
      liveSpokenText = '';
      _handledSpeechText = '';
      isRecitationError = false;
      recitationErrorMessage = null;
      isCurrentAyahComplete = false;
      _customVoiceSurahNumber = null;
      _customVoiceEndAyah = null;

      // Lock strictly to the current page where the user is standing:
      final currentPage = getCurrentPage();
      final pageAyahs = QuranDataSource.getAyahsForPage(currentPage);

      AyahItem startingAyah;
      final existingAyah = voiceActiveAyahNumber != null
          ? pageAyahs.where((a) => a.number == voiceActiveAyahNumber).firstOrNull
          : null;

      if (existingAyah != null) {
        startingAyah = existingAyah;
      } else if (pageAyahs.isNotEmpty) {
        startingAyah = pageAyahs.first;
      } else {
        startingAyah = QuranDataSource.getAyah(1, 1)!;
      }

      lockedSurahNumber = startingAyah.surahNumber ?? QuranDataSource.getSurahForPage(startingAyah.page).number;
      lockedAyahInSurah = startingAyah.numberInSurah;
      voiceActiveAyahNumber = startingAyah.number;
      revealedWordsCountPerAyah[startingAyah.number] = 0;

      onScrollToAyah(startingAyah.number, delayed: false);
      notifyListeners();

      await _voiceFeedbackService.playStartSound();

      final started = await _speechService.startListening(
        onResult: (text) => _handleVoiceRecitation(text),
      );

      if (!started) {
        isMicActive = false;
        notifyListeners();
        onShowSnackBar('تعذر تشغيل الميكروفون، يرجى التأكد من الصلاحيات والاتصال');
        return;
      }

      _resetInactivityTimer();
    }
  }

  void startTargetedRecitation({
    required int surahNumber,
    required int startAyah,
    required int endAyah,
  }) async {
    _customVoiceSurahNumber = surahNumber;
    _customVoiceEndAyah = endAyah;

    final targetPage = QuranDataSource.getPageForSurahAndAyah(surahNumber, startAyah);
    if (targetPage != getCurrentPage()) {
      onNavigateToPage(targetPage);
    }

    final startAyahItem = QuranDataSource.getAyah(surahNumber, startAyah);
    if (startAyahItem != null) {
      lockedSurahNumber = surahNumber;
      lockedAyahInSurah = startAyah;
      voiceActiveAyahNumber = startAyahItem.number;
      revealedWordsCountPerAyah[startAyahItem.number] = 0;
      onScrollToAyah(startAyahItem.number, delayed: true);
    }

    if (!isMicActive) {
      await toggleMic();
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
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = null;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;

    await _speechService.stopListening();
    isMicActive = false;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 100));
    await _voiceFeedbackService.playStopSound();
    onShowSnackBar('تم إيقاف الميكروفون تلقائياً بعد فترة من السكون');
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
      _voiceFeedbackService.playErrorSound();
    }

    if (spokenWord.isNotEmpty) {
      recitationErrorMessage = 'خطأ.. المتوقع: «$expectedWord» وليس «$spokenWord» - أعد قراءة الآية';
    } else {
      recitationErrorMessage = 'خطأ: كلمة ناقصة.. المتوقع: «$expectedWord» - أعد قراءة الآية';
    }

    // Zero the input and reset Ayah word progress back to beginning (تبتدي من الأول والإنبوت يتصفر)
    if (recognizedWordsFull != null) {
      _handledSpeechText = recognizedWordsFull;
    }
    liveSpokenText = '';
    final curAyahNum = voiceActiveAyahNumber;
    if (curAyahNum != null) {
      revealedWordsCountPerAyah[curAyahNum] = 0;
    }
    isCurrentAyahComplete = false;
    _speechService.resetInputBuffer();

    notifyListeners();

    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = Timer(const Duration(seconds: 20), () {
      if (!isMicActive) return;
      _triggerRecitationStopDueToError();
    });
  }

  void _clearRecitationError() {
    if (!isRecitationError) return;
    isRecitationError = false;
    recitationErrorMessage = null;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;
    notifyListeners();
  }

  Future<void> _triggerRecitationStopDueToError() async {
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = null;

    await _speechService.stopListening();
    isMicActive = false;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 100));
    await _voiceFeedbackService.playStopSound();
    onShowSnackBar('تم إيقاف الميكروفون لتكرار الخطأ وعدم التصحيح');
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
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = null;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;

    await Future.delayed(const Duration(milliseconds: 600));

    await _speechService.stopListening();
    await _voiceFeedbackService.playSuccessSound();

    final activeHifz = getActiveHifzPlan();
    if (activeHifz != null && activeHifz.surahNumber == surahNumber) {
      onRecordHifzSession(activeHifz.id, 100);
    }

    isMicActive = false;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    isCurrentAyahComplete = false;
    _customVoiceSurahNumber = null;
    _customVoiceEndAyah = null;
    notifyListeners();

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
    voiceActiveAyahNumber = nextAyah.number;
    isCurrentAyahComplete = isComplete;

    revealedWordsCountPerAyah[nextAyah.number] = initialWordCount;
    if (isTarteelBlurMode && initialWordCount >= ayahWords.length) {
      revealedAyahsOnPage.add(nextAyah.number);
    }
    notifyListeners();

    if (pageChanged) {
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
    if (!isMicActive) return;

    final currentAttemptSpeech = _extractCurrentRecitationSpeech(recognizedWords);
    if (currentAttemptSpeech.isEmpty) return;

    _resetInactivityTimer();
    liveSpokenText = currentAttemptSpeech;
    notifyListeners();

    // 1. Current active recitation context (strictly anchored to current page)
    final currentPage = getCurrentPage();
    if (lockedSurahNumber == null || lockedAyahInSurah == null) {
      final pageAyahs = QuranDataSource.getAyahsForPage(currentPage);
      final firstAyah = pageAyahs.isNotEmpty ? pageAyahs.first : QuranDataSource.getAyah(1, 1)!;
      lockedSurahNumber = firstAyah.surahNumber ?? QuranDataSource.getSurahForPage(firstAyah.page).number;
      lockedAyahInSurah = firstAyah.numberInSurah;
      voiceActiveAyahNumber = firstAyah.number;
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
          _voiceFeedbackService.playSuccessSound();

          // Check if user completed the entire recitation target / Surah:
          if (_isRecitationTargetCompleted(currentSurah, currentAyahInSurah)) {
            final surahInfo = QuranDataSource.surahs.firstWhere(
              (s) => s.number == currentSurah,
              orElse: () => QuranDataSource.surahs.first,
            );
            _triggerRecitationCompletion(currentSurah, currentAyahInSurah, surahInfo);
            return;
          }

          // Advance IMMEDIATELY to the next Ayah!
          if (expectedNextAyah != null) {
            _handledSpeechText = recognizedWords;
            liveSpokenText = '';
            _speechService.resetInputBuffer();

            // Check if user continued reciting words for the next Ayah in this same burst:
            int nextMatched = 0;
            List<String> nextSpokenWords = [];
            if (cleanWords.length > targetWords.length) {
              final remainingWords = cleanWords.sublist(targetWords.length);
              final nextTargetWords = QuranSpeechService.normalizeArabic(expectedNextAyah.text)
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
              } else if (!nextAlign.isInFlightPrefix) {
                // Out of order: user recited wrong words after finishing Ayah
                _advanceRecitationSequence(
                  expectedNextAyah,
                  [],
                  initialWordCount: 0,
                );
                final expWord = nextAlign.unresolvedExpectedWord ?? nextAlign.expectedWord ?? (nextTargetWords.isNotEmpty ? nextTargetWords.first : '');
                final spkWord = nextAlign.unresolvedSpokenWord ?? nextAlign.spokenWord ?? (remainingWords.isNotEmpty ? remainingWords.first : '');
                _triggerWordMismatch(
                  expectedWord: expWord,
                  spokenWord: spkWord,
                  recognizedWordsFull: recognizedWords,
                );
                return;
              }
            }

            _advanceRecitationSequence(
              expectedNextAyah,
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
    _inactivitySilenceTimer?.cancel();
    _correctionGraceTimer?.cancel();
    _speechService.stopListening();
  }
}
