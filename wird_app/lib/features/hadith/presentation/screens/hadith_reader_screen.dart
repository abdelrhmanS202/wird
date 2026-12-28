import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../data/datasources/hadith_local_data_source.dart';
import '../../data/models/hadith_item_model.dart';
import '../controllers/hadith_audio_controller.dart';
import '../widgets/hadith_audio_player_widget.dart';
import '../widgets/hadith_explanation_widget.dart';

class HadithReaderScreen extends StatefulWidget {
  final int? linkedWirdId;
  final int targetUnits;
  final String? topicId;
  final String? topicTitle;
  final String? bookId;
  final String? bookTitle;

  const HadithReaderScreen({
    super.key,
    this.linkedWirdId,
    this.targetUnits = 3,
    this.topicId,
    this.topicTitle,
    this.bookId,
    this.bookTitle,
  });

  static Route route({
    int? linkedWirdId,
    int targetUnits = 3,
    String? topicId,
    String? topicTitle,
    String? bookId,
    String? bookTitle,
  }) {
    return MaterialPageRoute(
      builder: (_) => HadithReaderScreen(
        linkedWirdId: linkedWirdId,
        targetUnits: targetUnits,
        topicId: topicId,
        topicTitle: topicTitle,
        bookId: bookId,
        bookTitle: bookTitle,
      ),
    );
  }

  @override
  State<HadithReaderScreen> createState() => _HadithReaderScreenState();
}

class _HadithReaderScreenState extends State<HadithReaderScreen> {
  final HadithLocalDataSource _dataSource = HadithLocalDataSource.instance;
  final HadithAudioController _audioController = HadithAudioController.instance;
  late final PageController _pageController;

  List<HadithItemModel> _hadiths = [];
  final Set<String> _readHadithIds = {};
  bool _isLoading = true;
  double _fontScale = 1.0;
  bool _isPageView = true;
  int _currentPageIndex = 0;
  int? _savedBookmarkPage;

  String get _bookKey => widget.bookId ?? widget.topicId ?? 'general_wird';
  String get _bookmarkPrefsKey => 'hadith_ribbon_bookmark_$_bookKey';

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _audioController.addListener(_onAudioControllerUpdate);
    _loadHadiths();
  }

  void _onAudioControllerUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _audioController.removeListener(_onAudioControllerUpdate);
    _pageController.dispose();
    super.dispose();
  }

  String _getPrefsKey(String id) {
    final now = DateTime.now();
    return 'hadith_read_${now.year}_${now.month}_${now.day}_$id';
  }

  Future<void> _loadHadiths() async {
    List<HadithItemModel> list;
    if (widget.bookId != null) {
      list = await _dataSource.getHadithsByBook(widget.bookId!);
    } else if (widget.topicId != null && widget.topicId != 'all') {
      list = await _dataSource.getHadithsByTopic(widget.topicId!);
      if (list.isEmpty) {
        list = await _dataSource.getAllHadiths();
      }
    } else {
      list = await _dataSource.getAllHadiths();
      if (list.length > widget.targetUnits && widget.linkedWirdId != null) {
        list = list.sublist(0, widget.targetUnits);
      }
    }

    final prefs = await SharedPreferences.getInstance();

    final readSet = <String>{};
    for (final h in list) {
      if (prefs.getBool(_getPrefsKey(h.id)) == true) {
        readSet.add(h.id);
      }
    }

    final savedBookmark = prefs.getInt(_bookmarkPrefsKey);

    if (mounted) {
      setState(() {
        _hadiths = list;
        _readHadithIds.addAll(readSet);
        _savedBookmarkPage = savedBookmark;
        _isLoading = false;
      });

      if (savedBookmark != null && savedBookmark > 0 && savedBookmark <= list.length) {
        final targetIdx = savedBookmark - 1;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pageController.hasClients && targetIdx != _currentPageIndex) {
            _pageController.jumpToPage(targetIdx);
            setState(() => _currentPageIndex = targetIdx);
          }
        });
      }
    }
  }

  Future<void> _toggleRibbonBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    final currentPageNumber = _currentPageIndex + 1;
    final isCurrentlyBookmarked = _savedBookmarkPage == currentPageNumber;

    if (isCurrentlyBookmarked) {
      await prefs.remove(_bookmarkPrefsKey);
      setState(() => _savedBookmarkPage = null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تمت إزالة الفاصل المرجعي 🔖', style: GoogleFonts.rubik(fontSize: 13)),
            backgroundColor: Colors.grey.shade800,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } else {
      await prefs.setInt(_bookmarkPrefsKey, currentPageNumber);
      setState(() => _savedBookmarkPage = currentPageNumber);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم حفظ موضع القراءة عند صفحة $currentPageNumber بنجاح 🔖',
              style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  Future<void> _toggleHadithRead(HadithItemModel hadith) async {
    final prefs = await SharedPreferences.getInstance();
    final isCurrentlyRead = _readHadithIds.contains(hadith.id);
    final updated = !isCurrentlyRead;

    setState(() {
      if (updated) {
        _readHadithIds.add(hadith.id);
      } else {
        _readHadithIds.remove(hadith.id);
      }
    });

    await prefs.setBool(_getPrefsKey(hadith.id), updated);

    if (_hadiths.isNotEmpty && _readHadithIds.length >= _hadiths.length) {
      if (widget.linkedWirdId != null && mounted) {
        context.read<WirdCubit>().markCompletedToday(widget.linkedWirdId!);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'هنيئاً! أتممت قراءة وتدبر أحاديث الورد بنجاح ✨',
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
            ),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  void _jumpToBookmark() {
    if (_savedBookmarkPage != null && _savedBookmarkPage! > 0 && _savedBookmarkPage! <= _hadiths.length) {
      final targetIdx = _savedBookmarkPage! - 1;
      if (_isPageView) {
        _pageController.animateToPage(
          targetIdx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
      setState(() => _currentPageIndex = targetIdx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final completedCount = _readHadithIds.length;
    final totalCount = _hadiths.length;
    final currentPage = _currentPageIndex + 1;
    final isCurrentPageBookmarked = _savedBookmarkPage == currentPage;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1812) : const Color(0xFFF9F7F2),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF132219) : const Color(0xFFF4EFE6),
        elevation: 0.5,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.bookTitle != null
                  ? '${widget.bookTitle} 📜'
                  : (widget.topicTitle != null ? '${widget.topicTitle} 📜' : 'ورد الحديث الشريف 📜'),
              style: GoogleFonts.rubik(
                fontWeight: FontWeight.bold,
                fontSize: 15.5,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            Text(
              widget.bookTitle != null
                  ? 'المتون المحققة بالخط العثماني والشرح المفصل'
                  : (widget.topicTitle != null ? 'من هدي وسنة المصطفى ﷺ' : 'رياض الصالحين • الإمام النووي'),
              style: GoogleFonts.rubik(fontSize: 10.5, color: isDark ? Colors.white60 : AppColors.textSecondaryLight),
            ),
          ],
        ),
        actions: [
          // Bookmark ribbon button (الفاصل المرجعي)
          IconButton(
            tooltip: isCurrentPageBookmarked ? 'الفاصل محفوظ هنا' : 'تثبيت الفاصل في هذه الصفحة',
            icon: Icon(
              isCurrentPageBookmarked ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
              color: isCurrentPageBookmarked ? AppColors.goldBonus : (isDark ? Colors.white60 : Colors.black54),
              size: 22,
            ),
            onPressed: _toggleRibbonBookmark,
          ),

          // Toggle View Mode (صفحات / قائمة)
          IconButton(
            tooltip: _isPageView ? 'عرض كقائمة' : 'عرض كصفحات كتاب',
            icon: Icon(_isPageView ? Icons.view_agenda_outlined : Icons.auto_stories_rounded, size: 20),
            onPressed: () => setState(() => _isPageView = !_isPageView),
          ),

          // Text scale controls
          IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease_rounded, size: 18),
            onPressed: () => setState(() => _fontScale = (_fontScale - 0.1).clamp(0.85, 1.45)),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase_rounded, size: 18),
            onPressed: () => setState(() => _fontScale = (_fontScale + 0.1).clamp(0.85, 1.45)),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _hadiths.isEmpty
              ? Center(
                  child: Text(
                    'لا توجد أحاديث متاحة حالياً',
                    style: GoogleFonts.rubik(fontSize: 14, color: isDark ? Colors.white60 : Colors.black54),
                  ),
                )
              : Column(
                  children: [
                    // Top Bookmark & Progress Status Bar
                    _buildTopStatusBar(isDark, completedCount, totalCount, currentPage),

                    // Main Reader View (Page-by-Page or Continuous List)
                    Expanded(
                      child: _isPageView
                          ? PageView.builder(
                              controller: _pageController,
                              physics: const BouncingScrollPhysics(),
                              itemCount: _hadiths.length,
                              onPageChanged: (index) {
                                setState(() => _currentPageIndex = index);
                              },
                              itemBuilder: (context, index) {
                                final hadith = _hadiths[index];
                                final isRead = _readHadithIds.contains(hadith.id);
                                return _HadithPageCard(
                                  hadith: hadith,
                                  pageNumber: index + 1,
                                  totalPages: _hadiths.length,
                                  isRead: isRead,
                                  fontScale: _fontScale,
                                  isBookmarked: _savedBookmarkPage == (index + 1),
                                  audioController: _audioController,
                                  onToggleRead: () => _toggleHadithRead(hadith),
                                  onToggleBookmark: _toggleRibbonBookmark,
                                );
                              },
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              physics: const BouncingScrollPhysics(),
                              itemCount: _hadiths.length,
                              separatorBuilder: (context, index) => const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                final hadith = _hadiths[index];
                                final isRead = _readHadithIds.contains(hadith.id);
                                return _HadithPageCard(
                                  hadith: hadith,
                                  pageNumber: index + 1,
                                  totalPages: _hadiths.length,
                                  isRead: isRead,
                                  fontScale: _fontScale,
                                  isBookmarked: _savedBookmarkPage == (index + 1),
                                  audioController: _audioController,
                                  onToggleRead: () => _toggleHadithRead(hadith),
                                  onToggleBookmark: _toggleRibbonBookmark,
                                );
                              },
                            ),
                    ),

                    // Floating Mini Audio Bar when active on another page
                    if (_audioController.hasActiveAudio &&
                        _currentPageIndex < _hadiths.length &&
                        _audioController.currentHadithId != _hadiths[_currentPageIndex].id)
                      HadithMiniFloatingPlayer(
                        controller: _audioController,
                        onJumpToPlayingHadith: () {
                          final playingId = _audioController.currentHadithId;
                          if (playingId != null) {
                            final targetIdx = _hadiths.indexWhere((h) => h.id == playingId);
                            if (targetIdx != -1) {
                              if (_isPageView) {
                                _pageController.animateToPage(
                                  targetIdx,
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              }
                              setState(() => _currentPageIndex = targetIdx);
                            }
                          }
                        },
                      ),

                    // Bottom Page Navigation Bar (Only in PageView Mode)
                    if (_isPageView) _buildBottomNavigationBar(isDark, currentPage, totalCount),
                  ],
                ),
    );
  }

  Widget _buildTopStatusBar(bool isDark, int completedCount, int totalCount, int currentPage) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF132219) : const Color(0xFFF2ECE1),
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.white10 : const Color(0xFFE2D7C3),
            width: 0.7,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_savedBookmarkPage != null)
            InkWell(
              onTap: _jumpToBookmark,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.goldBonus.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.goldBonus.withValues(alpha: 0.35), width: 0.7),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bookmark_rounded, color: AppColors.goldBonus, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'الفاصل: ص ${_savedBookmarkPage!}',
                      style: GoogleFonts.rubik(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.goldBonus,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Row(
              children: [
                const Icon(Icons.menu_book_rounded, color: AppColors.primary, size: 15),
                const SizedBox(width: 6),
                Text(
                  'المصحف الحديثي الشريف',
                  style: GoogleFonts.rubik(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white70 : AppColors.primary,
                  ),
                ),
              ],
            ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'مقروء: $completedCount من $totalCount',
              style: GoogleFonts.rubik(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : AppColors.textPrimaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar(bool isDark, int currentPage, int totalPages) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF132219) : const Color(0xFFF4EFE6),
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.white10 : const Color(0xFFE2D7C3),
            width: 0.7,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            ElevatedButton.icon(
              onPressed: currentPage < totalPages
                  ? () => _pageController.nextPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeInOut,
                      )
                  : null,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 13),
              label: Text('التالي', style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                elevation: 0,
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1B3224) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? Colors.white12 : const Color(0xFFDED3BF),
                  width: 0.7,
                ),
              ),
              child: Text(
                'صفحة $currentPage من $totalPages',
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.goldBonus : AppColors.primary,
                ),
              ),
            ),

            ElevatedButton.icon(
              onPressed: currentPage > 1
                  ? () => _pageController.previousPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeInOut,
                      )
                  : null,
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 13),
              label: Text('السابق', style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? const Color(0xFF203829) : const Color(0xFFE5DDD0),
                foregroundColor: isDark ? Colors.white : AppColors.primary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Hadith Page Card designed with classical Uthmanic Naskh Typography
class _HadithPageCard extends StatefulWidget {
  final HadithItemModel hadith;
  final int pageNumber;
  final int totalPages;
  final bool isRead;
  final double fontScale;
  final bool isBookmarked;
  final HadithAudioController audioController;
  final VoidCallback onToggleRead;
  final VoidCallback onToggleBookmark;

  const _HadithPageCard({
    required this.hadith,
    required this.pageNumber,
    required this.totalPages,
    required this.isRead,
    required this.fontScale,
    required this.isBookmarked,
    required this.audioController,
    required this.onToggleRead,
    required this.onToggleBookmark,
  });

  @override
  State<_HadithPageCard> createState() => _HadithPageCardState();
}

class _HadithPageCardState extends State<_HadithPageCard> {
  bool _showExplanation = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      child: Container(
        decoration: BoxDecoration(
          color: widget.isRead
              ? (isDark ? const Color(0xFF10261C) : const Color(0xFFF3F8F2))
              : (isDark ? const Color(0xFF14241B) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: widget.isBookmarked
                ? AppColors.goldBonus.withValues(alpha: 0.7)
                : (widget.isRead
                    ? AppColors.primary.withValues(alpha: 0.3)
                    : (isDark ? Colors.white10 : const Color(0xFFE2D6C3))),
            width: widget.isBookmarked ? 1.6 : (widget.isRead ? 1.4 : 0.9),
          ),
          boxShadow: [
            BoxShadow(
              color: widget.isBookmarked
                  ? AppColors.goldBonus.withValues(alpha: 0.08)
                  : (isDark ? Colors.black26 : const Color(0xFF4A3E2A).withValues(alpha: 0.04)),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Subtle ribbon bookmark indicator
            if (widget.isBookmarked)
              Positioned(
                top: 0,
                left: 20,
                child: Container(
                  width: 12,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: AppColors.goldBonus,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(3),
                      bottomRight: Radius.circular(3),
                    ),
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Chapter Header & Number
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'حديث #${widget.hadith.number}',
                          style: GoogleFonts.amiri(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Divider
                  Divider(color: isDark ? Colors.white10 : const Color(0xFFE8E0D2), thickness: 0.6),

                  // Audio Recitation Player (Calm & Modern)
                  HadithInlineAudioPlayer(
                    hadith: widget.hadith,
                    controller: widget.audioController,
                  ),

                  const SizedBox(height: 6),

                  // Narrator with Uthmanic font
                  Text(
                    widget.hadith.narrator,
                    style: GoogleFonts.amiri(
                      fontSize: 16.0 * widget.fontScale,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.goldBonus : const Color(0xFF8C5819),
                      height: 1.6,
                    ),
                    textAlign: TextAlign.justify,
                  ),

                  const SizedBox(height: 8),

                  // Hadith Body Text (Uthmanic font)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F1E16) : const Color(0xFFFAF8F4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? Colors.white10 : const Color(0xFFECE3D4),
                        width: 0.7,
                      ),
                    ),
                    child: Text(
                      widget.hadith.text,
                      style: GoogleFonts.amiri(
                        fontSize: 18.5 * widget.fontScale,
                        height: 2.05,
                        fontWeight: FontWeight.w600,
                        color: widget.isRead
                            ? (isDark ? const Color(0xFFD3EEDF) : const Color(0xFF1E4834))
                            : (isDark ? const Color(0xFFF1F6F3) : const Color(0xFF1F2421)),
                      ),
                      textAlign: TextAlign.justify,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Sources & Takhrij (Calm badge)
                  Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: AppColors.accent, size: 14),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'المصدر: ${widget.hadith.takhrij}',
                          style: GoogleFonts.rubik(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.accent,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Modern, Calm Explanation Accordion Button
                  InkWell(
                    onTap: () => setState(() => _showExplanation = !_showExplanation),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF5F3EF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark ? Colors.white10 : const Color(0xFFE2DDD3),
                          width: 0.6,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.auto_stories_outlined,
                                size: 16,
                                color: isDark ? AppColors.goldBonus : AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'الشرح والفوائد النبوية',
                                style: GoogleFonts.rubik(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white70 : AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          Icon(
                            _showExplanation ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: isDark ? Colors.white54 : Colors.black45,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Modern Structured Explanation View
                  if (_showExplanation) ...[
                    const SizedBox(height: 8),
                    ModernHadithExplanationView(
                      explanation: widget.hadith.explanation,
                      fontScale: widget.fontScale,
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Bottom Action Buttons: Bookmark Ribbon & Mark as Read
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: widget.onToggleBookmark,
                        icon: Icon(
                          widget.isBookmarked ? Icons.bookmark_added_rounded : Icons.bookmark_add_outlined,
                          size: 15,
                          color: widget.isBookmarked ? AppColors.goldBonus : (isDark ? Colors.white70 : AppColors.primary),
                        ),
                        label: Text(
                          widget.isBookmarked ? 'الفاصل محفوظ' : 'تثبيت الفاصل',
                          style: GoogleFonts.rubik(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: widget.isBookmarked ? AppColors.goldBonus : (isDark ? Colors.white70 : AppColors.primary),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: widget.isBookmarked
                                ? AppColors.goldBonus
                                : (isDark ? Colors.white24 : AppColors.primary.withValues(alpha: 0.35)),
                            width: widget.isBookmarked ? 1.3 : 0.8,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: widget.onToggleRead,
                          icon: Icon(
                            widget.isRead ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            size: 16,
                          ),
                          label: Text(
                            widget.isRead ? 'تمت القراءة والتدبر' : 'تحديد كمقروء وتدبر',
                            style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.isRead
                                ? AppColors.accent
                                : (isDark ? const Color(0xFF1E3A2B) : AppColors.primary),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
