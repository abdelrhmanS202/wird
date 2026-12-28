import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';
import '../../data/services/mutashabihat_service.dart';
import '../services/quran_audio_service.dart';
import '../utils/tajweed_engine.dart';
import 'islamic_ayah_marker.dart';
import 'quran_appearance_sheet.dart';

class AyahDetailSheet extends StatefulWidget {
  final AyahItem ayah;
  final bool isTajweedEnabled;
  final ValueChanged<int>? onNavigateToPage;
  final bool openMutashabihatFirst;
  final int? initialSelectedWordPosition;
  final String? initialSelectedWordText;

  const AyahDetailSheet({
    super.key,
    required this.ayah,
    this.isTajweedEnabled = true,
    this.onNavigateToPage,
    this.openMutashabihatFirst = false,
    this.initialSelectedWordPosition,
    this.initialSelectedWordText,
  });

  static void show(
    BuildContext context,
    AyahItem ayah, {
    bool isTajweedEnabled = true,
    ValueChanged<int>? onNavigateToPage,
    bool openMutashabihatFirst = false,
    int? initialSelectedWordPosition,
    String? initialSelectedWordText,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AyahDetailSheet(
        ayah: ayah,
        isTajweedEnabled: isTajweedEnabled,
        onNavigateToPage: onNavigateToPage,
        openMutashabihatFirst: openMutashabihatFirst,
        initialSelectedWordPosition: initialSelectedWordPosition,
        initialSelectedWordText: initialSelectedWordText,
      ),
    );
  }

  @override
  State<AyahDetailSheet> createState() => _AyahDetailSheetState();
}

class _AyahDetailSheetState extends State<AyahDetailSheet> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  late ReciterModel _selectedReciter;
  late int _fromAyah;
  late int _toAyah;
  late int _repeatCountPerAyah;
  bool _isLooping = false;
  int _surahTotalAyahs = 7;
  int _surahNumber = 1;

  List<MutashabihMatch> _mutashabihatMatches = const [];
  final AudioPlayer _wordAudioPlayer = AudioPlayer();
  StreamSubscription<void>? _wordAudioCompleteSub;
  int? _selectedWordPosition;
  String? _selectedWordText;
  int? _playingWordPosition;
  bool _isLoadingWordAudio = false;
  String? _wordAudioError;

  @override
  void initState() {
    super.initState();
    _selectedWordPosition = widget.initialSelectedWordPosition;
    _selectedWordText = widget.initialSelectedWordText;
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.openMutashabihatFirst ? 2 : 0,
    );

    _wordAudioCompleteSub = _wordAudioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playingWordPosition = null;
          _isLoadingWordAudio = false;
        });
      }
    });

    if (MutashabihatService.instance.isBuilt) {
      _mutashabihatMatches = MutashabihatService.instance.getMatchesForAyah(widget.ayah.number);
    } else {
      MutashabihatService.instance.ensureLoaded().then((_) {
        if (mounted) {
          setState(() {
            _mutashabihatMatches = MutashabihatService.instance.getMatchesForAyah(widget.ayah.number);
          });
        }
      });
    }

    final controller = QuranAudioController.instance;

    // Find surah info
    final surah = QuranDataSource.surahs.firstWhere(
      (s) => widget.ayah.surahNumber != null
          ? s.number == widget.ayah.surahNumber
          : s.name.trim() == widget.ayah.surahName.trim(),
      orElse: () => QuranDataSource.surahs.first,
    );
    _surahNumber = surah.number;
    _surahTotalAyahs = surah.ayahCount;

    _selectedReciter = controller.selectedReciter;
    _fromAyah = widget.ayah.numberInSurah;
    _toAyah = _surahTotalAyahs;
    _repeatCountPerAyah = controller.repeatCountPerAyah;
    _isLooping = controller.isRangeLoop;

    controller.addListener(_onAudioControllerUpdated);
  }

  void _onAudioControllerUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    QuranAudioController.instance.removeListener(_onAudioControllerUpdated);
    _wordAudioCompleteSub?.cancel();
    _wordAudioPlayer.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _playWordAudio(int wordPosition, String wordText) async {
    setState(() {
      _selectedWordPosition = wordPosition;
      _selectedWordText = wordText;
      _playingWordPosition = wordPosition;
      _isLoadingWordAudio = true;
      _wordAudioError = null;
    });

    try {
      // Pause full-ayah audio if currently playing so they never overlap
      final controller = QuranAudioController.instance;
      if (controller.isPlaying) {
        await controller.togglePlayPause();
      }

      await _wordAudioPlayer.stop();
      final url = QuranAudioService.getWordAudioUrl(
        surahNumber: _surahNumber,
        ayahNumber: widget.ayah.numberInSurah,
        wordPosition: wordPosition,
      );

      // Cache locally for instant replay offline
      File? cachedFile;
      try {
        final dir = await getTemporaryDirectory();
        final cacheDir = Directory('${dir.path}/wbw_cache');
        if (!await cacheDir.exists()) {
          await cacheDir.create(recursive: true);
        }
        final file = File('${cacheDir.path}/${_surahNumber}_${widget.ayah.numberInSurah}_$wordPosition.mp3');
        if (await file.exists() && await file.length() > 256) {
          cachedFile = file;
        } else {
          final dio = Dio(BaseOptions(
            connectTimeout: const Duration(seconds: 6),
            receiveTimeout: const Duration(seconds: 8),
          ));
          await dio.download(url, file.path);
          if (await file.exists() && await file.length() > 256) {
            cachedFile = file;
          }
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() => _isLoadingWordAudio = false);

      if (cachedFile != null) {
        await _wordAudioPlayer.play(DeviceFileSource(cachedFile.path));
      } else {
        await _wordAudioPlayer.play(UrlSource(url));
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingWordAudio = false;
          _playingWordPosition = null;
          _wordAudioError = 'تعذر تحميل نطق الكلمة، تأكد من اتصال الإنترنت';
        });
      }
    }
  }

  void _playSingleFullAyah() {
    final controller = QuranAudioController.instance;
    final isPlayingThisExactAyah = controller.currentSurahNumber == _surahNumber &&
        controller.currentAyahNumber == widget.ayah.numberInSurah &&
        controller.isPlaying;

    _wordAudioPlayer.stop();
    if (mounted) {
      setState(() {
        _playingWordPosition = null;
        _isLoadingWordAudio = false;
      });
    }

    if (isPlayingThisExactAyah) {
      controller.togglePlayPause();
    } else {
      controller.startPlayback(
        surahNumber: _surahNumber,
        surahName: widget.ayah.surahName,
        fromAyah: widget.ayah.numberInSurah,
        toAyah: widget.ayah.numberInSurah,
        totalAyahs: _surahTotalAyahs,
        reciter: _selectedReciter,
        repeatCount: 1,
        isRangeLoop: false,
      );
    }
  }

  void _onPlayTapped() {
    final controller = QuranAudioController.instance;
    final isCurrentSurah = controller.currentSurahNumber == _surahNumber;
    final isCurrentAyah = controller.currentAyahNumber == _fromAyah;
    if (kDebugMode) {
      debugPrint(
        '[QuranAudio] AyahDetail._onPlayTapped: surah=$_surahNumber, from=$_fromAyah, to=$_toAyah, isCurrentSurah=$isCurrentSurah, isCurrentAyah=$isCurrentAyah, isPlaying=${controller.isPlaying}',
      );
    }

    if (isCurrentSurah && isCurrentAyah && controller.isPlaying) {
      controller.togglePlayPause();
    } else {
      controller.startPlayback(
        surahNumber: _surahNumber,
        surahName: widget.ayah.surahName,
        fromAyah: _fromAyah,
        toAyah: _toAyah,
        totalAyahs: _surahTotalAyahs,
        reciter: _selectedReciter,
        repeatCount: _repeatCountPerAyah,
        isRangeLoop: _isLooping,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultTextColor = isDark ? AppColors.textPrimaryDark : AppColors.primary;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 48,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.auto_stories_rounded, color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'سورة ${widget.ayah.surahName}',
                    style: GoogleFonts.rubik(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  IslamicAyahMarker(number: widget.ayah.numberInSurah, isDark: isDark),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.info_outline_rounded, color: AppColors.accent),
                tooltip: 'دليل ألوان التجويد',
                onPressed: () => QuranAppearanceSheet.showTajweedGuide(context),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Interactive Word-by-Word Ayah Card (اضغط على أي كلمة للاستماع لنطقها أو استمع للآية كلها)
          Builder(
            builder: (_) {
              final rawWords = TajweedEngine.parseAyahWords(
                text: widget.ayah.text,
                defaultColor: defaultTextColor,
                fontSize: 20,
                height: 1.7,
                isTajweedEnabled: widget.isTajweedEnabled,
              );
              final controller = QuranAudioController.instance;
              final isPlayingThisAyah = controller.currentSurahNumber == _surahNumber &&
                  controller.currentAyahNumber == widget.ayah.numberInSurah &&
                  controller.isPlaying;

              int qWordPos = 0;
              final wordWidgets = <Widget>[];
              for (final spans in rawWords) {
                final wordPlain = spans.map((s) => s.text ?? '').join().trim();
                if (wordPlain.isEmpty) continue;
                final isSpoken = !QuranAudioService.isDecorativeOrWaqfToken(wordPlain);
                if (isSpoken) qWordPos++;
                final pos = qWordPos;
                final isSelected = isSpoken && _selectedWordPosition == pos;
                final isPlayingWord = isSpoken && _playingWordPosition == pos;

                wordWidgets.add(
                  InkWell(
                    onTap: isSpoken ? () => _playWordAudio(pos, wordPlain) : null,
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: isPlayingWord
                            ? AppColors.primary.withValues(alpha: isDark ? 0.38 : 0.16)
                            : (isSelected
                                ? const Color(0xFFD4AF37).withValues(alpha: isDark ? 0.25 : 0.18)
                                : Colors.transparent),
                        borderRadius: BorderRadius.circular(10),
                        border: isPlayingWord || isSelected
                            ? Border.all(
                                color: isPlayingWord
                                    ? AppColors.primary
                                    : const Color(0xFFD4AF37).withValues(alpha: 0.7),
                                width: 1.1,
                              )
                            : null,
                      ),
                      child: Text.rich(
                        TextSpan(children: spans),
                        textDirection: TextDirection.rtl,
                      ),
                    ),
                  ),
                );
              }

              wordWidgets.add(
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
                  child: IslamicAyahMarker(
                    number: widget.ayah.numberInSurah,
                    isDark: isDark,
                    isSelected: isPlayingThisAyah,
                  ),
                ),
              );

              return Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF162B21) : const Color(0xFFFBF6EE),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 150),
                      child: SingleChildScrollView(
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 2,
                            runSpacing: 2,
                            children: wordWidgets,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Divider(
                      height: 1,
                      color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
                    ),
                    const SizedBox(height: 8),
                    // Quick Audio Bar: Listen to full Ayah OR selected word
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _playSingleFullAyah,
                            icon: Icon(
                              isPlayingThisAyah ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isPlayingThisAyah ? 'إيقاف الآية' : 'الآية كلها',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: (_selectedWordPosition != null && _selectedWordText != null)
                                ? () => _playWordAudio(_selectedWordPosition!, _selectedWordText!)
                                : () => _playWordAudio(1, widget.ayah.text.split(' ').first),
                            icon: _isLoadingWordAudio
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Icon(
                                    _playingWordPosition != null
                                        ? Icons.graphic_eq_rounded
                                        : Icons.volume_up_rounded,
                                    size: 16,
                                  ),
                            label: Text(
                              _selectedWordText != null
                                  ? 'نطق: $_selectedWordText'
                                  : 'اضغط كلمة لنطقها',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark ? const Color(0xFFFFD54F) : AppColors.primary,
                              side: BorderSide(
                                color: (_selectedWordPosition != null
                                        ? const Color(0xFFD4AF37)
                                        : AppColors.primary)
                                    .withValues(alpha: 0.45),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_wordAudioError != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        _wordAudioError!,
                        style: GoogleFonts.rubik(fontSize: 10.5, color: AppColors.error),
                      ),
                    ] else ...[
                      const SizedBox(height: 4),
                      Text(
                        'اضغط على أي كلمة في الآية للاستماع إلى نطقها الصحيح',
                        style: GoogleFonts.rubik(
                          fontSize: 10,
                          color: isDark ? Colors.white54 : Colors.black45,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),

          // Tabs: Tafsir, Audio Recitation, and Mutashabihat
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              labelColor: AppColors.white,
              unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              labelStyle: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 12),
              tabs: [
                const Tab(
                  iconMargin: EdgeInsets.zero,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, size: 15),
                      SizedBox(width: 4),
                      Flexible(child: Text('التفسير', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
                const Tab(
                  iconMargin: EdgeInsets.zero,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.record_voice_over_rounded, size: 15),
                      SizedBox(width: 4),
                      Flexible(child: Text('الاستماع', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
                Tab(
                  iconMargin: EdgeInsets.zero,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.auto_awesome_rounded, size: 15),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          _mutashabihatMatches.isNotEmpty
                              ? 'متشابهات (${IslamicAyahMarker.toArabicDigits(_mutashabihatMatches.length)})'
                              : 'متشابهات',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Tab Content Area
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Tafsir Tab
                _buildTafsirTab(isDark),

                // 2. Audio Reciter & Range Tab
                _buildAudioTab(isDark),

                // 3. Mutashabihat Tab (المتشابهات في السور)
                _buildMutashabihatTab(isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMutashabihatTab(bool isDark) {
    const goldColor = Color(0xFFD4AF37);
    if (_mutashabihatMatches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 46,
                color: goldColor.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 10),
              Text(
                'لا توجد متشابهات لفظية قريبة لهذه الآية',
                textAlign: TextAlign.center,
                style: GoogleFonts.rubik(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white70 : AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'الآيات ذات المتشابهات في السور تظهر مميّزة باللون الذهبي عند تفعيل «المتشابهات في الآيات».',
                textAlign: TextAlign.center,
                style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey, height: 1.4),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _mutashabihatMatches.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, index) {
        final match = _mutashabihatMatches[index];
        final other = match.ayah;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF1A2D22)
                : const Color(0xFFFFFBF0),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: goldColor.withValues(alpha: isDark ? 0.35 : 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: goldColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'سورة ${other.surahName} • آية ${IslamicAyahMarker.toArabicDigits(other.numberInSurah)} • ص ${IslamicAyahMarker.toArabicDigits(other.page)}',
                      style: GoogleFonts.rubik(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isDark ? const Color(0xFFFFD54F) : const Color(0xFF8C6200),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      match.matchType,
                      style: GoogleFonts.rubik(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.accent : AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                other.text,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.amiri(
                  fontSize: 18,
                  height: 1.8,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              if (widget.onNavigateToPage != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onNavigateToPage!(other.page);
                    },
                    icon: const Icon(Icons.menu_book_rounded, size: 15),
                    label: Text(
                      'الانتقال للصفحة ${IslamicAyahMarker.toArabicDigits(other.page)}',
                      style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? const Color(0xFFFFD54F) : const Color(0xFF8C6200),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildTafsirTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: AppColors.white, size: 13),
              ),
              const SizedBox(width: 8),
              Text(
                'التفسير الميسر (مجمع الملك فهد):',
                style: GoogleFonts.rubik(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : const Color(0xFFFAF7F2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              widget.ayah.tafsir,
              style: GoogleFonts.rubik(
                fontSize: 14.5,
                height: 1.8,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
              textAlign: TextAlign.justify,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: AppColors.accent, size: 18),
              const SizedBox(width: 8),
              Text(
                'مصحف مجمع الملك فهد لطباعة المصحف الشريف',
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAudioTab(bool isDark) {
    final controller = QuranAudioController.instance;
    final isPlaying = controller.isPlaying;
    final isLoading = controller.isLoading;
    final currentPlayingAyah = controller.currentAyahNumber ?? _fromAyah;
    final repeatCounter = controller.currentAyahRepeatCounter;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Reciter Selection Header
          Text(
            'اختر القارئ:',
            style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.accent),
          ),
          const SizedBox(height: 8),

          // Reciter Dropdown Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.person_rounded, color: AppColors.accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<ReciterModel>(
                      value: _selectedReciter,
                      isExpanded: true,
                      dropdownColor: isDark ? AppColors.surfaceDark : AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      items: QuranAudioService.availableReciters.map((reciter) {
                        return DropdownMenuItem(
                          value: reciter,
                          child: Text(
                            reciter.name,
                            style: GoogleFonts.rubik(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedReciter = val);
                          controller.setReciter(val);
                          if (isPlaying) {
                            controller.startPlayback(
                              surahNumber: _surahNumber,
                              surahName: widget.ayah.surahName,
                              fromAyah: _fromAyah,
                              toAyah: _toAyah,
                              totalAyahs: _surahTotalAyahs,
                              reciter: val,
                              repeatCount: _repeatCountPerAyah,
                              isRangeLoop: _isLooping,
                            );
                          }
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Range Selector: From Ayah X to Ayah Y
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'نطاق التلاوة (من الآية إلى الآية):',
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.accent),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    // From Ayah
                    _buildRangeCounter(
                      label: 'من آية',
                      value: _fromAyah,
                      min: 1,
                      max: _toAyah,
                      onChanged: (newVal) {
                        setState(() {
                          _fromAyah = newVal;
                        });
                        controller.setRange(_fromAyah, _toAyah);
                      },
                      isDark: isDark,
                    ),

                    Container(
                      height: 36,
                      width: 1.5,
                      color: Colors.grey.withValues(alpha: 0.2),
                    ),

                    // To Ayah
                    _buildRangeCounter(
                      label: 'إلى آية',
                      value: _toAyah,
                      min: _fromAyah,
                      max: _surahTotalAyahs,
                      onChanged: (newVal) {
                        setState(() {
                          _toAyah = newVal;
                        });
                        controller.setRange(_fromAyah, _toAyah);
                      },
                      isDark: isDark,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Custom Ayah Repeat Count: تكرار كل آية للحفظ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.repeat_one_rounded, color: AppColors.accent, size: 22),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تكرار كل آية (للحفظ):',
                          style: GoogleFonts.rubik(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                        Text(
                          _repeatCountPerAyah == 1 ? 'تشغيل عادي (مرة واحدة)' : 'تكرار $_repeatCountPerAyah مرات قبل الآية التالية',
                          style: GoogleFonts.rubik(
                            fontSize: 11,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: _repeatCountPerAyah > 1
                          ? () {
                              setState(() => _repeatCountPerAyah--);
                              controller.setRepeatCountPerAyah(_repeatCountPerAyah);
                            }
                          : null,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: _repeatCountPerAyah > 1 ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.remove,
                          size: 18,
                          color: _repeatCountPerAyah > 1 ? AppColors.primary : Colors.grey.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '${_repeatCountPerAyah}x',
                        style: GoogleFonts.rubik(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _repeatCountPerAyah < 10
                          ? () {
                              setState(() => _repeatCountPerAyah++);
                              controller.setRepeatCountPerAyah(_repeatCountPerAyah);
                            }
                          : null,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: _repeatCountPerAyah < 10 ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.add,
                          size: 18,
                          color: _repeatCountPerAyah < 10 ? AppColors.primary : Colors.grey.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Player Controls & Progress Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E382B) : const Color(0xFFEFF7EE),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                // Live Status Row (Fixed Horizontal Overflow with Expanded)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isPlaying ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isPlaying
                            ? 'جاري الاستماع للآية ($currentPlayingAyah من $_toAyah)${_repeatCountPerAyah > 1 ? ' • تكرار $repeatCounter/$_repeatCountPerAyah' : ''} • ${_selectedReciter.name}'
                            : (isLoading
                                ? 'جاري تحميل تلاوة ${_selectedReciter.name}...'
                                : 'اضغط للبدء من آية ($_fromAyah) بصوت ${_selectedReciter.name}'),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.rubik(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Controls Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Loop Toggle
                    IconButton(
                      icon: Icon(
                        Icons.repeat_rounded,
                        color: _isLooping ? AppColors.accent : Colors.grey,
                      ),
                      tooltip: _isLooping ? 'تكرار النطاق مفعل' : 'تكرار النطاق كاملاً',
                      onPressed: () {
                        setState(() => _isLooping = !_isLooping);
                        controller.toggleRangeLoop();
                      },
                    ),
                    const SizedBox(width: 14),

                    // Play/Pause Big Button with loading indicator
                    GestureDetector(
                      onTap: _onPlayTapped,
                      child: Container(
                        height: 56,
                        width: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Center(
                          child: isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                                  ),
                                )
                              : Icon(
                                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                  color: AppColors.white,
                                  size: 34,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Stop Button
                    IconButton(
                      icon: const Icon(Icons.stop_rounded, color: AppColors.error),
                      tooltip: 'إيقاف',
                      onPressed: () => controller.stop(),
                    ),
                  ],
                ),

                // Follow in Mushaf Button (Closes sheet to view highlighted Ayah in real time)
                if (isPlaying) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.menu_book_rounded, size: 16, color: AppColors.accent),
                    label: Text(
                      'متابعة التلاوة في المصحف مباشرة',
                      style: GoogleFonts.rubik(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeCounter({
    required String label,
    required int value,
    required int min,
    required int max,
    required Function(int) onChanged,
    required bool isDark,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.rubik(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: value > min ? () => onChanged(value - 1) : null,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: value > min ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.remove,
                  size: 18,
                  color: value > min ? AppColors.primary : Colors.grey.withValues(alpha: 0.4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                '$value',
                style: GoogleFonts.rubik(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ),
            InkWell(
              onTap: value < max ? () => onChanged(value + 1) : null,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: value < max ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.add,
                  size: 18,
                  color: value < max ? AppColors.primary : Colors.grey.withValues(alpha: 0.4),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
