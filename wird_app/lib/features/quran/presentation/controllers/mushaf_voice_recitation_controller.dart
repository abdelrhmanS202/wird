import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../../hifz/domain/entities/hifz_plan_entity.dart';
import '../../../hifz/presentation/services/quran_speech_service.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';
import '../services/quran_voice_feedback_service.dart';

/// Manages direct Mushaf Voice Recitation (Tarteel mode),
/// sequence locking, hesitation grace confirmation, error detection,
/// and word-by-word progressive revealing.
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
  Timer? _mismatchConfirmationTimer;
  String? _pendingMismatchExpectedWord;
  String? _pendingMismatchSpokenWord;
  AyahItem? _pendingMismatchExpectedAyah;
  String? _unresolvedMismatchExpected;
  String? _unresolvedMismatchSpoken;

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

  void onPageTurned(int pageNumber) {
    if (!isMicActive) {
      revealedAyahsOnPage.clear();
      revealedWordsCountPerAyah.clear();
      notifyListeners();
    }
  }

  void revealAyah(int ayahNumber, int totalWords) {
    revealedAyahsOnPage.add(ayahNumber);
    revealedWordsCountPerAyah[ayahNumber] = totalWords;
    notifyListeners();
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
      _cancelMismatchConfirmation();
      _inactivitySilenceTimer = null;
      _correctionGraceTimer = null;

      await _speechService.stopListening();
      isMicActive = false;
      liveSpokenText = '';
      voiceActiveAyahNumber = null;
      isRecitationError = false;
      recitationErrorMessage = null;
      lockedSurahNumber = null;
      lockedAyahInSurah = null;
      consecutiveMatchesInSurah = 0;
      isCurrentAyahComplete = false;
      _unresolvedMismatchExpected = null;
      _unresolvedMismatchSpoken = null;
      _customVoiceSurahNumber = null;
      _customVoiceEndAyah = null;
      notifyListeners();

      await Future.delayed(const Duration(milliseconds: 100));
      await _voiceFeedbackService.playStopSound();
    } else {
      isMicActive = true;
      liveSpokenText = '';
      voiceActiveAyahNumber = null;
      isRecitationError = false;
      recitationErrorMessage = null;
      consecutiveMatchesInSurah = 0;
      isCurrentAyahComplete = false;
      _unresolvedMismatchExpected = null;
      _unresolvedMismatchSpoken = null;
      _customVoiceSurahNumber = null;
      _customVoiceEndAyah = null;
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
    _cancelMismatchConfirmation();

    await _speechService.stopListening();
    isMicActive = false;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    lockedSurahNumber = null;
    lockedAyahInSurah = null;
    consecutiveMatchesInSurah = 0;
    isCurrentAyahComplete = false;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 100));
    await _voiceFeedbackService.playStopSound();
    onShowSnackBar('تم إيقاف الميكروفون تلقائياً بعد فترة من السكون');
  }

  void _startMismatchConfirmation({
    String? expectedWord,
    String? spokenWord,
    AyahItem? expectedAyah,
  }) {
    if (isRecitationError) return;
    if (_mismatchConfirmationTimer != null) return;

    _pendingMismatchExpectedWord = expectedWord;
    _pendingMismatchSpokenWord = spokenWord;
    _pendingMismatchExpectedAyah = expectedAyah;

    _mismatchConfirmationTimer = Timer(const Duration(milliseconds: 2000), () {
      if (!isMicActive) return;
      _mismatchConfirmationTimer = null;
      if (_pendingMismatchExpectedAyah != null) {
        _triggerRecitationMismatch(_pendingMismatchExpectedAyah!);
      } else if (_pendingMismatchExpectedWord != null) {
        _triggerWordMismatch(
          expectedWord: _pendingMismatchExpectedWord!,
          spokenWord: _pendingMismatchSpokenWord ?? '',
        );
      }
    });
  }

  void _cancelMismatchConfirmation() {
    _mismatchConfirmationTimer?.cancel();
    _mismatchConfirmationTimer = null;
    _pendingMismatchExpectedWord = null;
    _pendingMismatchSpokenWord = null;
    _pendingMismatchExpectedAyah = null;
  }

  void _triggerRecitationMismatch(AyahItem expectedAyah) {
    _cancelMismatchConfirmation();
    if (isRecitationError) return;

    isRecitationError = true;
    _voiceFeedbackService.playErrorSound();

    final surahInfo = QuranDataSource.surahs.firstWhere(
      (s) => s.number == expectedAyah.surahNumber,
      orElse: () => QuranDataSource.surahs.first,
    );

    recitationErrorMessage = 'خطأ في الترتيب.. المتوقع: سورة ${surahInfo.name} آية (${expectedAyah.numberInSurah})';
    notifyListeners();

    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = Timer(const Duration(seconds: 12), () {
      if (!isMicActive) return;
      _triggerRecitationStopDueToError();
    });
  }

  void _triggerWordMismatch({required String expectedWord, required String spokenWord}) {
    _cancelMismatchConfirmation();
    if (isRecitationError) return;

    isRecitationError = true;
    _voiceFeedbackService.playErrorSound();

    if (spokenWord.isNotEmpty) {
      recitationErrorMessage = 'خطأ في النطق.. المتوقع: «$expectedWord» وليس «$spokenWord»';
    } else {
      recitationErrorMessage = 'خطأ: كلمة ناقصة.. المتوقع: «$expectedWord»';
    }
    notifyListeners();

    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = Timer(const Duration(seconds: 12), () {
      if (!isMicActive) return;
      _triggerRecitationStopDueToError();
    });
  }

  void _clearRecitationError() {
    _cancelMismatchConfirmation();
    if (!isRecitationError) return;
    isRecitationError = false;
    recitationErrorMessage = null;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;
    notifyListeners();
  }

  Future<void> _triggerRecitationStopDueToError() async {
    _cancelMismatchConfirmation();
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = null;

    await _speechService.stopListening();
    isMicActive = false;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    lockedSurahNumber = null;
    lockedAyahInSurah = null;
    consecutiveMatchesInSurah = 0;
    isCurrentAyahComplete = false;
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

  void _checkRecitationTargetCompletion(int surahNumber, int ayahInSurah) {
    final targetEnd = _getTargetEndAyah(surahNumber);
    final surahInfo = QuranDataSource.surahs.firstWhere(
      (s) => s.number == surahNumber,
      orElse: () => QuranDataSource.surahs.first,
    );

    final isTargetReached = (targetEnd != null && ayahInSurah >= targetEnd) ||
        (targetEnd == null && ayahInSurah >= surahInfo.ayahCount);

    if (isTargetReached) {
      _triggerRecitationCompletion(surahNumber, ayahInSurah, surahInfo);
    }
  }

  Future<void> _triggerRecitationCompletion(int surahNumber, int ayahInSurah, SurahInfo surahInfo) async {
    _inactivitySilenceTimer?.cancel();
    _inactivitySilenceTimer = null;
    _correctionGraceTimer?.cancel();
    _correctionGraceTimer = null;
    _cancelMismatchConfirmation();

    await Future.delayed(const Duration(milliseconds: 700));

    await _speechService.stopListening();
    await _voiceFeedbackService.playStopSound();

    final activeHifz = getActiveHifzPlan();
    if (activeHifz != null && activeHifz.surahNumber == surahNumber) {
      onRecordHifzSession(activeHifz.id, 100);
    }

    isMicActive = false;
    liveSpokenText = '';
    isRecitationError = false;
    recitationErrorMessage = null;
    lockedSurahNumber = null;
    lockedAyahInSurah = null;
    consecutiveMatchesInSurah = 0;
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

    if (ayahInSurah >= currentSurahInfo.ayahCount) {
      return null;
    }

    return QuranDataSource.getAyah(surahNumber, ayahInSurah + 1);
  }

  void _updateAyahWordProgress(AyahItem ayah, int matchedWordsCount, int totalWordsCount, {bool hasUnresolved = false}) {
    final currentRevealed = revealedWordsCountPerAyah[ayah.number] ?? 0;
    final newRevealed = max(currentRevealed, matchedWordsCount);
    revealedWordsCountPerAyah[ayah.number] = newRevealed;

    if (isTarteelBlurMode && newRevealed >= totalWordsCount) {
      revealedAyahsOnPage.add(ayah.number);
    }
    notifyListeners();

    if (matchedWordsCount >= totalWordsCount && !hasUnresolved) {
      isCurrentAyahComplete = true;
      final sNum = ayah.surahNumber ?? QuranDataSource.getSurahForPage(ayah.page).number;
      _checkRecitationTargetCompletion(sNum, ayah.numberInSurah);
    }
  }

  void _lockRecitationToAyah(AyahItem matchedAyah, List<String> spokenWords, {int initialWordCount = 0}) {
    _clearRecitationError();
    final pageChanged = matchedAyah.page != getCurrentPage();

    final ayahWords = QuranSpeechService.normalizeArabic(matchedAyah.text)
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    final isComplete = initialWordCount >= ayahWords.length;

    lockedSurahNumber = matchedAyah.surahNumber;
    lockedAyahInSurah = matchedAyah.numberInSurah;
    consecutiveMatchesInSurah = 1;
    voiceActiveAyahNumber = matchedAyah.number;
    isRecitationError = false;
    recitationErrorMessage = null;
    isCurrentAyahComplete = isComplete;
    _unresolvedMismatchExpected = null;
    _unresolvedMismatchSpoken = null;

    if (initialWordCount > 0) {
      final currentRevealed = revealedWordsCountPerAyah[matchedAyah.number] ?? 0;
      final newRevealed = max(currentRevealed, initialWordCount);
      revealedWordsCountPerAyah[matchedAyah.number] = newRevealed;

      if (isTarteelBlurMode && newRevealed >= ayahWords.length) {
        revealedAyahsOnPage.add(matchedAyah.number);
      }
    }
    notifyListeners();

    if (pageChanged) {
      onNavigateToPage(matchedAyah.page);
      onAutoProgress();
      onScrollToAyah(matchedAyah.number, delayed: true);
    } else {
      onScrollToAyah(matchedAyah.number, delayed: false);
    }

    final sNum = matchedAyah.surahNumber ?? QuranDataSource.getSurahForPage(matchedAyah.page).number;
    _checkRecitationTargetCompletion(sNum, matchedAyah.numberInSurah);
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
    _unresolvedMismatchExpected = null;
    _unresolvedMismatchSpoken = null;

    if (initialWordCount > 0) {
      final currentRevealed = revealedWordsCountPerAyah[nextAyah.number] ?? 0;
      final newRevealed = max(currentRevealed, initialWordCount);
      revealedWordsCountPerAyah[nextAyah.number] = newRevealed;

      if (isTarteelBlurMode && newRevealed >= ayahWords.length) {
        revealedAyahsOnPage.add(nextAyah.number);
      }
    }
    notifyListeners();

    if (pageChanged) {
      onNavigateToPage(nextAyah.page);
      onAutoProgress();
      onScrollToAyah(nextAyah.number, delayed: true);
    } else {
      onScrollToAyah(nextAyah.number, delayed: false);
    }

    final sNum = nextAyah.surahNumber ?? QuranDataSource.getSurahForPage(nextAyah.page).number;
    _checkRecitationTargetCompletion(sNum, nextAyah.numberInSurah);
  }

  void _handleVoiceRecitation(String recognizedWords) {
    if (!isMicActive) return;
    final trimmed = recognizedWords.trim();
    if (trimmed.isEmpty) return;

    _resetInactivityTimer();
    liveSpokenText = trimmed;
    notifyListeners();

    final normSpoken = QuranSpeechService.normalizeArabic(trimmed);
    final spokenWords = normSpoken.split(' ').where((w) => w.isNotEmpty).toList();
    if (spokenWords.isEmpty) return;

    // 1. Initial Finding & Surah Lock (if not yet locked)
    if (lockedSurahNumber == null) {
      final matchedAyah = QuranDataSource.findAyahBySpokenText(
        trimmed,
        priorityPage: getCurrentPage(),
      );

      if (matchedAyah != null) {
        final sNum = matchedAyah.surahNumber ?? QuranDataSource.getSurahForPage(matchedAyah.page).number;
        final cleanWords = QuranSpeechService.cleanRecitationPrefixes(
          spokenWords,
          surahNumber: sNum,
          ayahNumberInSurah: matchedAyah.numberInSurah,
        );
        final targetWords = QuranSpeechService.normalizeArabic(matchedAyah.text)
            .split(' ')
            .where((w) => w.isNotEmpty)
            .toList();
        final align = QuranSpeechService.alignWordsStrictly(
          targetWords: targetWords,
          spokenWords: cleanWords,
        );

        final hasInitialMismatch = align.hasMismatch || align.hasUnresolvedMismatch;
        _lockRecitationToAyah(
          matchedAyah,
          cleanWords,
          initialWordCount: hasInitialMismatch ? 0 : align.matchedWordsCount,
        );

        if (hasInitialMismatch) {
          final mismatchWord = align.unresolvedExpectedWord ?? align.expectedWord;
          final spkWord = align.unresolvedSpokenWord ?? align.spokenWord ?? '';
          if (mismatchWord != null) {
            _unresolvedMismatchExpected = mismatchWord;
            _unresolvedMismatchSpoken = spkWord;
            _startMismatchConfirmation(
              expectedWord: mismatchWord,
              spokenWord: spkWord,
            );
          }
          return;
        }

        // If the initial utterance also recited words for the next Ayah:
        if (align.isComplete) {
          final expectedNext = _getExpectedNextAyah(sNum, matchedAyah.numberInSurah);
          if (expectedNext != null) {
            final nextCleanWords = QuranSpeechService.cleanRecitationPrefixes(
              spokenWords,
              surahNumber: expectedNext.surahNumber ?? sNum,
              ayahNumberInSurah: expectedNext.numberInSurah,
            );
            final nextTargetWords = QuranSpeechService.normalizeArabic(expectedNext.text)
                .split(' ')
                .where((w) => w.isNotEmpty)
                .toList();
            final nextAlign = QuranSpeechService.alignWordsStrictly(
              targetWords: nextTargetWords,
              spokenWords: nextCleanWords,
              confirmedCount: 0,
            );
            if (nextAlign.matchedWordsCount > 0) {
              _advanceRecitationSequence(
                expectedNext,
                nextCleanWords,
                initialWordCount: nextAlign.matchedWordsCount,
              );
            }
          }
        }
      }
      return;
    }

    // 2. Locked Sequence Mode: verify against current and expected next Ayah
    final currentSurah = lockedSurahNumber!;
    final currentAyahInSurah = lockedAyahInSurah!;
    final currentAyahItem = QuranDataSource.getAyah(currentSurah, currentAyahInSurah);
    final expectedNextAyah = _getExpectedNextAyah(currentSurah, currentAyahInSurah);

    if (currentAyahItem == null) return;

    final cleanWords = QuranSpeechService.cleanRecitationPrefixes(
      spokenWords,
      surahNumber: currentSurah,
      ayahNumberInSurah: currentAyahInSurah,
    );
    if (cleanWords.isEmpty) return;

    final targetWords = QuranSpeechService.normalizeArabic(currentAyahItem.text)
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();

    final currentConfirmedCount = revealedWordsCountPerAyah[currentAyahItem.number] ?? 0;
    final isAyahDone = isCurrentAyahComplete || (currentConfirmedCount >= targetWords.length && _unresolvedMismatchExpected == null);

    // A. Check if speech matches the expected NEXT Ayah
    if (expectedNextAyah != null) {
      final nextCleanWords = QuranSpeechService.cleanRecitationPrefixes(
        spokenWords,
        surahNumber: expectedNextAyah.surahNumber ?? currentSurah,
        ayahNumberInSurah: expectedNextAyah.numberInSurah,
      );
      final nextTargetWords = QuranSpeechService.normalizeArabic(expectedNextAyah.text)
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();
      final nextAlignment = QuranSpeechService.alignWordsStrictly(
        targetWords: nextTargetWords,
        spokenWords: nextCleanWords,
        confirmedCount: 0,
      );

      if (nextAlignment.matchedWordsCount > 0) {
        // Intercept: If current Ayah has an uncorrected letter or word mismatch, alert user before moving to next Ayah!
        if (_unresolvedMismatchExpected != null) {
          _triggerWordMismatch(
            expectedWord: _unresolvedMismatchExpected!,
            spokenWord: _unresolvedMismatchSpoken ?? '',
          );
          return;
        }

        if (isAyahDone) {
          _cancelMismatchConfirmation();
          _advanceRecitationSequence(
            expectedNextAyah,
            nextCleanWords,
            initialWordCount: nextAlignment.matchedWordsCount,
          );
          return;
        }
      }

      if (isAyahDone && nextAlignment.isInFlightPrefix) {
        _cancelMismatchConfirmation();
        return;
      }

      if (isAyahDone) {
        // Check if speech is just trailing words / echo from the completed current Ayah
        final curAlignment = QuranSpeechService.alignWordsStrictly(
          targetWords: targetWords,
          spokenWords: cleanWords,
          confirmedCount: currentConfirmedCount,
        );
        if (!curAlignment.hasMismatch && !curAlignment.hasUnresolvedMismatch) {
          _cancelMismatchConfirmation();
          return;
        }

        // If user hasn't firmly locked into the Surah yet (consecutiveMatchesInSurah < 2):
        if (consecutiveMatchesInSurah < 2 && cleanWords.length >= 2) {
          final newMatchedAyah = QuranDataSource.findAyahBySpokenText(
            trimmed,
            priorityPage: getCurrentPage(),
          );
          if (newMatchedAyah != null && newMatchedAyah.number != voiceActiveAyahNumber) {
            final newSNum = newMatchedAyah.surahNumber ?? QuranDataSource.getSurahForPage(newMatchedAyah.page).number;
            final newCleanWords = QuranSpeechService.cleanRecitationPrefixes(
              spokenWords,
              surahNumber: newSNum,
              ayahNumberInSurah: newMatchedAyah.numberInSurah,
            );
            final newTargetWords = QuranSpeechService.normalizeArabic(newMatchedAyah.text)
                .split(' ')
                .where((w) => w.isNotEmpty)
                .toList();
            final newAlign = QuranSpeechService.alignWordsStrictly(
              targetWords: newTargetWords,
              spokenWords: newCleanWords,
            );

            _cancelMismatchConfirmation();
            final hasSwitchMismatch = newAlign.hasMismatch || newAlign.hasUnresolvedMismatch;
            _lockRecitationToAyah(
              newMatchedAyah,
              newCleanWords,
              initialWordCount: hasSwitchMismatch ? 0 : newAlign.matchedWordsCount,
            );

            if (hasSwitchMismatch) {
              final mismatchWord = newAlign.unresolvedExpectedWord ?? newAlign.expectedWord;
              final spkWord = newAlign.unresolvedSpokenWord ?? newAlign.spokenWord ?? '';
              if (mismatchWord != null) {
                _unresolvedMismatchExpected = mismatchWord;
                _unresolvedMismatchSpoken = spkWord;
                _startMismatchConfirmation(
                  expectedWord: mismatchWord,
                  spokenWord: spkWord,
                );
              }
            }
            return;
          }
        }

        // Current Ayah was completed, speech is NOT an echo, and does NOT match expectedNextAyah
        if (nextAlignment.hasMismatch && nextAlignment.expectedWord != null) {
          _startMismatchConfirmation(
            expectedWord: nextAlignment.expectedWord!,
            spokenWord: nextAlignment.spokenWord ?? (nextCleanWords.isNotEmpty ? nextCleanWords.first : ''),
          );
          return;
        }
      }
    }

    // B. Strict Word-by-Word Alignment on the CURRENT Ayah
    final alignment = QuranSpeechService.alignWordsStrictly(
      targetWords: targetWords,
      spokenWords: cleanWords,
      confirmedCount: currentConfirmedCount,
    );

    if (alignment.hasUnresolvedMismatch) {
      _unresolvedMismatchExpected = alignment.unresolvedExpectedWord;
      _unresolvedMismatchSpoken = alignment.unresolvedSpokenWord;
    } else if (alignment.isComplete || (!alignment.hasMismatch && !alignment.hasUnresolvedMismatch)) {
      _unresolvedMismatchExpected = null;
      _unresolvedMismatchSpoken = null;
    }

    if (alignment.matchedWordsCount > currentConfirmedCount) {
      _updateAyahWordProgress(
        currentAyahItem,
        alignment.matchedWordsCount,
        targetWords.length,
        hasUnresolved: alignment.hasUnresolvedMismatch,
      );
      if (!alignment.hasUnresolvedMismatch) {
        _cancelMismatchConfirmation();
        if (isRecitationError) {
          _clearRecitationError();
        }
        return;
      }
      // If there IS an unresolved mismatch, start or keep the mismatch confirmation countdown!
      final mismatchWord = alignment.unresolvedExpectedWord ?? alignment.expectedWord;
      final spokenWord = alignment.unresolvedSpokenWord ?? alignment.spokenWord ?? '';
      if (mismatchWord != null) {
        _startMismatchConfirmation(
          expectedWord: mismatchWord,
          spokenWord: spokenWord,
        );
      }
      return;
    }

    // In-flight partial word being spoken (e.g. "المستـ" for "المستقيم")
    if (alignment.isInFlightPrefix) {
      _cancelMismatchConfirmation();
      return;
    }

    // Spoken words match an already confirmed sub-sequence (user paused, breathed, or STT repeated previous words)
    if (!alignment.hasMismatch && !alignment.hasUnresolvedMismatch) {
      _cancelMismatchConfirmation();
      return;
    }

    // C. If user hasn't firmly locked into the Surah yet (consecutiveMatchesInSurah < 2):
    // Allow seamless switch if speech matches another Ayah across the Quran instead of a false error
    if (consecutiveMatchesInSurah < 2 && cleanWords.length >= 2) {
      final newMatchedAyah = QuranDataSource.findAyahBySpokenText(
        trimmed,
        priorityPage: getCurrentPage(),
      );
      if (newMatchedAyah != null && newMatchedAyah.number != voiceActiveAyahNumber) {
        final newSNum = newMatchedAyah.surahNumber ?? QuranDataSource.getSurahForPage(newMatchedAyah.page).number;
        final newCleanWords = QuranSpeechService.cleanRecitationPrefixes(
          spokenWords,
          surahNumber: newSNum,
          ayahNumberInSurah: newMatchedAyah.numberInSurah,
        );
        final newTargetWords = QuranSpeechService.normalizeArabic(newMatchedAyah.text)
            .split(' ')
            .where((w) => w.isNotEmpty)
            .toList();
        final newAlign = QuranSpeechService.alignWordsStrictly(
          targetWords: newTargetWords,
          spokenWords: newCleanWords,
        );

        _cancelMismatchConfirmation();
        final hasSwitchMismatch = newAlign.hasMismatch || newAlign.hasUnresolvedMismatch;
        _lockRecitationToAyah(
          newMatchedAyah,
          newCleanWords,
          initialWordCount: hasSwitchMismatch ? 0 : newAlign.matchedWordsCount,
        );

        if (hasSwitchMismatch) {
          final mismatchWord = newAlign.unresolvedExpectedWord ?? newAlign.expectedWord;
          final spkWord = newAlign.unresolvedSpokenWord ?? newAlign.spokenWord ?? '';
          if (mismatchWord != null) {
            _unresolvedMismatchExpected = mismatchWord;
            _unresolvedMismatchSpoken = spkWord;
            _startMismatchConfirmation(
              expectedWord: mismatchWord,
              spokenWord: spkWord,
            );
          }
        }
        return;
      }
    }

    // D. Character / Word mismatch detected! (Confirmed only after 2.0s hesitation grace timer)
    final mismatchWord = alignment.unresolvedExpectedWord ?? alignment.expectedWord;
    final spokenWord = alignment.unresolvedSpokenWord ?? alignment.spokenWord ?? '';

    if (mismatchWord != null) {
      _startMismatchConfirmation(
        expectedWord: mismatchWord,
        spokenWord: spokenWord,
      );
      return;
    }

    // E. General Recitation Mismatch! User recited a completely different Ayah or jumped out of order
    if (cleanWords.length >= 2 && expectedNextAyah != null) {
      _startMismatchConfirmation(
        expectedAyah: expectedNextAyah,
      );
    }
  }

  void dispose() {
    _inactivitySilenceTimer?.cancel();
    _correctionGraceTimer?.cancel();
    _cancelMismatchConfirmation();
    _speechService.stopListening();
  }
}
