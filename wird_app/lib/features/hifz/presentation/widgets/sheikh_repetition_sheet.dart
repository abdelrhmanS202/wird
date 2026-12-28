import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../../quran/data/models/quran_models.dart';
import '../../../quran/presentation/services/quran_audio_service.dart';
import '../../domain/entities/hifz_plan_entity.dart';
import '../cubit/hifz_cubit.dart';

class SheikhRepetitionSheet extends StatefulWidget {
  final HifzPlanEntity plan;

  const SheikhRepetitionSheet({super.key, required this.plan});

  static Future<void> show(BuildContext context, {required HifzPlanEntity plan}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<HifzCubit>(),
        child: SheikhRepetitionSheet(plan: plan),
      ),
    );
  }

  @override
  State<SheikhRepetitionSheet> createState() => _SheikhRepetitionSheetState();
}

class _SheikhRepetitionSheetState extends State<SheikhRepetitionSheet> {
  late AudioPlayer _audioPlayer;
  late ReciterModel _selectedReciter;
  late int _repeatPerAyah;
  late int _echoPauseSeconds;
  late bool _loopWholeBlock;

  List<AyahItem> _ayahs = [];
  int _currentAyahIndex = 0;
  int _currentAyahRepeat = 1;
  int _blockRepeatCount = 0;

  bool _isPlaying = false;
  bool _isEchoing = false;
  int _echoCountdown = 0;
  Timer? _echoTimer;
  StreamSubscription? _playerCompleteSub;
  StreamSubscription? _playerStateSub;
  DateTime? _lastCompletionTime;

  final Stopwatch _sessionStopwatch = Stopwatch();

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();

    // Default or chosen reciter
    _selectedReciter = QuranAudioService.availableReciters.firstWhere(
      (r) => r.id == widget.plan.selectedSheikhId,
      orElse: () => QuranAudioService.availableReciters.firstWhere(
        (r) => r.id == 'minshawy',
        orElse: () => QuranAudioService.availableReciters.first,
      ),
    );

    _repeatPerAyah = widget.plan.targetRepeats.clamp(1, 10);
    _echoPauseSeconds = widget.plan.echoPauseEnabled ? widget.plan.echoPauseSeconds : 0;
    _loopWholeBlock = true;

    _loadAyahs();
    _initAudioListeners();
    _sessionStopwatch.start();
  }

  void _loadAyahs() {
    final list = QuranDataSource.getAyahsRange(
      widget.plan.surahNumber,
      widget.plan.startAyah,
      widget.plan.endAyah,
    );

    if (list.isNotEmpty) {
      _ayahs = list;
    } else {
      // Fallback synthetic items if pages json is still parsing
      _ayahs = List.generate(
        widget.plan.totalAyahs,
        (i) => AyahItem(
          number: widget.plan.startAyah + i,
          numberInSurah: widget.plan.startAyah + i,
          surahNumber: widget.plan.surahNumber,
          text: 'الآية رقم ${widget.plan.startAyah + i} من سورة ${widget.plan.surahName}',
          page: 1,
          juz: 1,
          surahName: widget.plan.surahName,
          tafsir: '',
        ),
      );
    }
  }

  void _initAudioListeners() {
    _playerCompleteSub = _audioPlayer.onPlayerComplete.listen((_) {
      _triggerAyahFinished();
    });

    _playerStateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed) {
        _triggerAyahFinished();
      }
    });
  }

  void _triggerAyahFinished() {
    final now = DateTime.now();
    if (_lastCompletionTime != null &&
        now.difference(_lastCompletionTime!).inMilliseconds < 500) {
      return;
    }
    _lastCompletionTime = now;
    _onAyahAudioFinished();
  }

  void _onAyahAudioFinished() {
    if (!mounted) return;

    if (_echoPauseSeconds > 0) {
      // Start echo delay countdown for user repetition
      setState(() {
        _isEchoing = true;
        _echoCountdown = _echoPauseSeconds;
      });

      _echoTimer?.cancel();
      _echoTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_echoCountdown <= 1) {
          timer.cancel();
          setState(() {
            _isEchoing = false;
          });
          _advanceRepetition();
        } else {
          setState(() {
            _echoCountdown--;
          });
        }
      });
    } else {
      _advanceRepetition();
    }
  }

  void _advanceRepetition() {
    if (!mounted || !_isPlaying) return;

    if (_currentAyahRepeat < _repeatPerAyah) {
      // Repeat same ayah again
      setState(() {
        _currentAyahRepeat++;
      });
      _playCurrentAyah();
    } else {
      // Move to next ayah
      if (_currentAyahIndex < _ayahs.length - 1) {
        setState(() {
          _currentAyahIndex++;
          _currentAyahRepeat = 1;
        });
        _playCurrentAyah();
      } else {
        // Reached end of range
        if (_loopWholeBlock) {
          setState(() {
            _currentAyahIndex = 0;
            _currentAyahRepeat = 1;
            _blockRepeatCount++;
          });
          _playCurrentAyah();
        } else {
          setState(() {
            _blockRepeatCount++;
            _isPlaying = false;
          });
        }
      }
    }
  }

  Future<void> _playCurrentAyah() async {
    if (_ayahs.isEmpty) return;
    final currentAyah = _ayahs[_currentAyahIndex];
    final url = QuranAudioService.getAyahAudioUrl(
      subfolder: _selectedReciter.subfolder,
      surahNumber: widget.plan.surahNumber,
      ayahNumber: currentAyah.numberInSurah,
    );

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(url));
      if (mounted) {
        setState(() {
          _isPlaying = true;
          _isEchoing = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _pauseAudio() async {
    _echoTimer?.cancel();
    await _audioPlayer.pause();
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _isEchoing = false;
      });
    }
  }

  void _skipNext() {
    _echoTimer?.cancel();
    if (_currentAyahIndex < _ayahs.length - 1) {
      setState(() {
        _currentAyahIndex++;
        _currentAyahRepeat = 1;
      });
      if (_isPlaying) _playCurrentAyah();
    }
  }

  void _skipPrev() {
    _echoTimer?.cancel();
    if (_currentAyahIndex > 0) {
      setState(() {
        _currentAyahIndex--;
        _currentAyahRepeat = 1;
      });
      if (_isPlaying) _playCurrentAyah();
    }
  }

  Future<void> _finishSession() async {
    await _pauseAudio();
    _sessionStopwatch.stop();

    final duration = _sessionStopwatch.elapsed.inSeconds;
    final completedRepeats = _blockRepeatCount;

    if (mounted) {
      context.read<HifzCubit>().recordSession(
            planId: widget.plan.id,
            sessionType: 'echo_repetition',
            repetitionsCompleted: completedRepeats,
            durationSeconds: duration,
          );
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تسجيل جلسة التكرار المباركة وحفظ التقدم بنجاح',
            style: GoogleFonts.rubik(),
          ),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  void dispose() {
    _echoTimer?.cancel();
    _playerCompleteSub?.cancel();
    _playerStateSub?.cancel();
    _audioPlayer.dispose();
    _sessionStopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : Colors.white;
    final primaryTextColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    final currentAyah = _ayahs.isNotEmpty ? _ayahs[_currentAyahIndex] : null;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header: Sheikh Repetition Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.record_voice_over_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'جلسة التكرار الصوتي مع الشيخ',
                        style: GoogleFonts.rubik(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: primaryTextColor,
                        ),
                      ),
                      Text(
                        'سورة ${widget.plan.surahName} (${widget.plan.startAyah} - ${widget.plan.endAyah})',
                        style: GoogleFonts.rubik(
                          fontSize: 12,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
                color: secondaryTextColor,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Reciter & Settings Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Sheikh selector
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.person_pin_rounded, size: 18, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Flexible(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<ReciterModel>(
                            value: _selectedReciter,
                            isDense: true,
                            isExpanded: true,
                            dropdownColor: surfaceColor,
                            items: QuranAudioService.availableReciters.map((reciter) {
                              return DropdownMenuItem(
                                value: reciter,
                                child: Text(
                                  reciter.name,
                                  style: GoogleFonts.rubik(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: primaryTextColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (newReciter) {
                              if (newReciter != null) {
                                setState(() {
                                  _selectedReciter = newReciter;
                                });
                                if (_isPlaying) _playCurrentAyah();
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Repetition Picker Chip
                PopupMenuButton<int>(
                  initialValue: _repeatPerAyah,
                  tooltip: 'عدد تكرار الآية',
                  onSelected: (val) {
                    setState(() {
                      _repeatPerAyah = val;
                      _currentAyahRepeat = 1;
                    });
                  },
                  itemBuilder: (context) => [1, 3, 5, 7, 10].map((count) {
                    return PopupMenuItem(
                      value: count,
                      child: Text(
                        'تكرار الآية: $count مرات',
                        style: GoogleFonts.rubik(fontSize: 12.5),
                      ),
                    );
                  }).toList(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$_repeatPerAyah× تكرار',
                      style: GoogleFonts.rubik(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Echo Pause Picker Chip
                PopupMenuButton<int>(
                  initialValue: _echoPauseSeconds,
                  tooltip: 'فاصل الترديد الشخصي',
                  onSelected: (val) {
                    setState(() {
                      _echoPauseSeconds = val;
                    });
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 0, child: Text('بدون فاصل ترديد')),
                    const PopupMenuItem(value: 3, child: Text('فاصل ترديد 3 ثوانٍ')),
                    const PopupMenuItem(value: 5, child: Text('فاصل ترديد 5 ثوانٍ')),
                    const PopupMenuItem(value: 8, child: Text('فاصل ترديد 8 ثوانٍ')),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _echoPauseSeconds > 0
                          ? AppColors.primary.withValues(alpha: 0.12)
                          : Colors.grey.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _echoPauseSeconds > 0 ? '$_echoPauseSecondsث صمت' : 'بدون صمت',
                      style: GoogleFonts.rubik(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _echoPauseSeconds > 0 ? AppColors.primary : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Active Ayah Display (Large, beautifully styled)
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(22),
              ),
              child: currentAyah != null
                  ? SingleChildScrollView(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Ayah index header
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'الآية ${currentAyah.numberInSurah} من سورة ${widget.plan.surahName}',
                              style: GoogleFonts.rubik(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Ayah text in authentic Amiri
                          Text(
                            currentAyah.text,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.amiri(
                              fontSize: 24,
                              height: 1.8,
                              fontWeight: FontWeight.bold,
                              color: primaryTextColor,
                            ),
                          ),

                          if (_isEchoing) ...[
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.mic_rounded,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'ردد الآن بصوتك: $_echoCountdown ثوانٍ',
                                    style: GoogleFonts.rubik(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  : const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
            ),
          ),
          const SizedBox(height: 14),

          // Repetition & Progress Indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(
                'الآية: ${_currentAyahIndex + 1} من ${_ayahs.length}',
                style: GoogleFonts.rubik(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: secondaryTextColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'التكرار: $_currentAyahRepeat من $_repeatPerAyah',
                  style: GoogleFonts.rubik(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Text(
                'الدورة: $_blockRepeatCount',
                style: GoogleFonts.rubik(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: secondaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Audio Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Prev Ayah
              IconButton(
                onPressed: _skipPrev,
                icon: const Icon(Icons.skip_next_rounded), // RTL flip
                iconSize: 32,
                color: AppColors.primary,
              ),
              const SizedBox(width: 16),

              // Play / Pause Floating-style Action
              Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                elevation: 3,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    if (_isPlaying) {
                      _pauseAudio();
                    } else {
                      _playCurrentAyah();
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Icon(
                      _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 34,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Next Ayah
              IconButton(
                onPressed: _skipNext,
                icon: const Icon(Icons.skip_previous_rounded), // RTL flip
                iconSize: 32,
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Complete & Save Session Button
          ElevatedButton.icon(
            onPressed: _finishSession,
            icon: const Icon(Icons.check_circle_rounded, size: 20),
            label: Text(
              'إنهاء الجلسة وتسجيل الإنجاز',
              style: GoogleFonts.rubik(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
