import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../data/datasources/reading_local_data_source.dart';
import '../../data/models/book_model.dart';

class BookReadingScreen extends StatefulWidget {
  final int? linkedWirdId;
  final int targetPages;

  const BookReadingScreen({
    super.key,
    this.linkedWirdId,
    this.targetPages = 10,
  });

  static Route route({int? linkedWirdId, int targetPages = 10}) {
    return MaterialPageRoute(
      builder: (_) => BookReadingScreen(
        linkedWirdId: linkedWirdId,
        targetPages: targetPages,
      ),
    );
  }

  @override
  State<BookReadingScreen> createState() => _BookReadingScreenState();
}

class _BookReadingScreenState extends State<BookReadingScreen> {
  final ReadingLocalDataSource _dataSource = ReadingLocalDataSource.instance;

  bool _isLoading = true;
  String _bookId = 'book_1';
  String _bookTitle = 'الداء والدواء';
  String _bookAuthor = 'الإمام ابن قيم الجوزية';
  int _totalPages = 320;
  int _currentPage = 1;
  late int _sessionTargetPages;

  List<BookModel> _curatedBooks = [];
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _sessionTargetPages = widget.targetPages > 0 ? widget.targetPages : 10;
    _initData();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    final progress = await _dataSource.getActiveBookProgress();
    final curated = await _dataSource.getCuratedBooks();

    if (mounted) {
      setState(() {
        _bookId = progress['id'] as String? ?? 'book_1';
        _bookTitle = progress['title'] as String? ?? 'الداء والدواء';
        _bookAuthor = progress['author'] as String? ?? 'الإمام ابن قيم الجوزية';
        _totalPages = (progress['totalPages'] as int? ?? 320).clamp(1, 50000);
        _currentPage = (progress['currentPage'] as int? ?? 1).clamp(1, _totalPages);
        _curatedBooks = curated;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveCurrentProgress(int newPage) async {
    final safeTotal = _totalPages < 1 ? 1 : _totalPages;
    final capped = newPage.clamp(1, safeTotal);
    setState(() {
      _totalPages = safeTotal;
      _currentPage = capped;
    });
    await _dataSource.saveActiveBookProgress(
      id: _bookId,
      title: _bookTitle,
      author: _bookAuthor,
      totalPages: safeTotal,
      currentPage: capped,
    );
  }

  void _openBookSelectorSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _BookSelectorSheet(
        curatedBooks: _curatedBooks,
        currentBookId: _bookId,
        onSelectBook: (book) async {
          Navigator.pop(ctx);
          setState(() {
            _bookId = book.id;
            _bookTitle = book.title;
            _bookAuthor = book.author;
            _totalPages = book.totalPages;
            _currentPage = 1;
          });
          await _dataSource.saveActiveBookProgress(
            id: book.id,
            title: book.title,
            author: book.author,
            totalPages: book.totalPages,
            currentPage: 1,
          );
        },
        onCustomBook: (title, author, pages) async {
          final safePages = pages.clamp(1, 50000);
          Navigator.pop(ctx);
          setState(() {
            _bookId = 'custom_${DateTime.now().millisecondsSinceEpoch}';
            _bookTitle = title;
            _bookAuthor = author;
            _totalPages = safePages;
            _currentPage = 1;
          });
          await _dataSource.saveActiveBookProgress(
            id: _bookId,
            title: title,
            author: author,
            totalPages: safePages,
            currentPage: 1,
          );
        },
      ),
    );
  }

  void _finishTodayReading() async {
    final newCurrent = (_currentPage + _sessionTargetPages).clamp(1, _totalPages);
    await _saveCurrentProgress(newCurrent);

    if (widget.linkedWirdId != null && mounted) {
      context.read<WirdCubit>().markCompletedToday(widget.linkedWirdId!);
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'بارك الله في قراءتك ونفعك بما علمت! تم إنجاز ورد القراءة اليوم.',
                style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progressPercent = (_currentPage / (_totalPages > 0 ? _totalPages : 1)).clamp(0.0, 1.0);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF101915) : const Color(0xFFF7F5F0),
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'ورد قراءة الكتب النافعة',
            style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.library_books_rounded, color: Colors.white),
              tooltip: 'المكتبة المختارة',
              onPressed: _openBookSelectorSheet,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Quote Banner
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.primary.withValues(alpha: 0.88),
                          ],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.menu_book_rounded, color: AppColors.accent, size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '﴿ وَقُل رَّبِّ زِدْنِي عِلْمًا ﴾',
                                  style: GoogleFonts.amiri(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'خير جليس في الزمان كتاب، وبضع صفحات يومياً تصنع علماً جماً.',
                                  style: GoogleFonts.rubik(
                                    fontSize: 12.5,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Active Book Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1B2A22) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 52,
                                height: 72,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF2E7D32), AppColors.primary],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.15),
                                      blurRadius: 6,
                                      offset: const Offset(2, 3),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(Icons.auto_stories_rounded, color: Colors.white, size: 26),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppColors.accent.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            'الكتاب الحالي',
                                            style: GoogleFonts.rubik(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: isDark ? AppColors.accent : const Color(0xFF1E6038),
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        InkWell(
                                          onTap: _openBookSelectorSheet,
                                          borderRadius: BorderRadius.circular(8),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            child: Row(
                                              children: [
                                                Text(
                                                  'تغيير الكتاب',
                                                  style: GoogleFonts.rubik(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(Icons.swap_horiz_rounded, size: 16, color: AppColors.primary),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _bookTitle,
                                      style: GoogleFonts.rubik(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : AppColors.textPrimaryLight,
                                        height: 1.3,
                                      ),
                                    ),
                                    if (_bookAuthor.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        _bookAuthor,
                                        style: GoogleFonts.rubik(
                                          fontSize: 12.5,
                                          color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),
                          const Divider(height: 1),
                          const SizedBox(height: 16),

                          // Progress Stats
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'التقدم في الكتاب:',
                                style: GoogleFonts.rubik(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white70 : AppColors.textSecondaryLight,
                                ),
                              ),
                              Text(
                                'صفحة $_currentPage من $_totalPages (${(progressPercent * 100).toStringAsFixed(0)}%)',
                                style: GoogleFonts.rubik(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progressPercent,
                              minHeight: 10,
                              backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Fast adjust page number
                          Row(
                            children: [
                              Text(
                                'تحديث الصفحة الحالية:',
                                style: GoogleFonts.rubik(
                                  fontSize: 12.5,
                                  color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                                ),
                              ),
                              const Spacer(),
                              _CircleIconButton(
                                icon: Icons.remove_rounded,
                                onPressed: _currentPage > 1 ? () => _saveCurrentProgress(_currentPage - 1) : null,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                child: Text(
                                  '$_currentPage',
                                  style: GoogleFonts.rubik(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : AppColors.textPrimaryLight,
                                  ),
                                ),
                              ),
                              _CircleIconButton(
                                icon: Icons.add_rounded,
                                onPressed: _currentPage < _totalPages ? () => _saveCurrentProgress(_currentPage + 1) : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Today's Goal Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1B2A22) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.goldBonus.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.stars_rounded, color: AppColors.goldBonus, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'مقرر ورد اليوم',
                                style: GoogleFonts.rubik(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : AppColors.textPrimaryLight,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$_sessionTargetPages صفحة',
                                  style: GoogleFonts.rubik(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF9FBF9),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.accent.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.bookmark_added_rounded, color: AppColors.accent, size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'المطلوب قراءته اليوم: من ص $_currentPage إلى ص ${(_currentPage + _sessionTargetPages).clamp(1, _totalPages)}',
                                    style: GoogleFonts.rubik(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? Colors.white : AppColors.textPrimaryLight,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Target stepper
                          Row(
                            children: [
                              Text(
                                'تعديل عدد صفحات الهدف اليومي:',
                                style: GoogleFonts.rubik(
                                  fontSize: 12.5,
                                  color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                                ),
                              ),
                              const Spacer(),
                              _CircleIconButton(
                                icon: Icons.remove_rounded,
                                onPressed: _sessionTargetPages > 1
                                    ? () => setState(() => _sessionTargetPages--)
                                    : null,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  '$_sessionTargetPages',
                                  style: GoogleFonts.rubik(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : AppColors.textPrimaryLight,
                                  ),
                                ),
                              ),
                              _CircleIconButton(
                                icon: Icons.add_rounded,
                                onPressed: () => setState(() => _sessionTargetPages++),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Reflection note
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1B2A22) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.edit_note_rounded, color: AppColors.primary, size: 22),
                              const SizedBox(width: 8),
                              Text(
                                'فائدة أو خاطرة قيدتها اليوم (اختياري)',
                                style: GoogleFonts.rubik(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : AppColors.textPrimaryLight,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _notesController,
                            maxLines: 2,
                            textDirection: TextDirection.rtl,
                            style: GoogleFonts.rubik(fontSize: 13.5),
                            decoration: InputDecoration(
                              hintText: 'قيد فوائد العلم صيداً... اكتب ملخص ما لفت انتباهك اليوم',
                              hintStyle: GoogleFonts.rubik(
                                fontSize: 12.5,
                                color: isDark ? Colors.white30 : Colors.grey.shade400,
                              ),
                              filled: true,
                              fillColor: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFFAF9F6),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                              ),
                              contentPadding: const EdgeInsets.all(12),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Complete Button
                    SizedBox(
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: _finishTodayReading,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 22),
                        label: Text(
                          'تسجيل قراءة $_sessionTargetPages صفحات وإتمام الورد',
                          style: GoogleFonts.rubik(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: _openBookSelectorSheet,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      icon: const Icon(Icons.auto_stories_outlined, color: AppColors.primary, size: 20),
                      label: Text(
                        'استعراض قائمة الكتب المقترحة',
                        style: GoogleFonts.rubik(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _CircleIconButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? Colors.white12 : Colors.grey.shade100,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            icon,
            size: 18,
            color: onPressed != null
                ? (isDark ? Colors.white : AppColors.textPrimaryLight)
                : Colors.grey.shade400,
          ),
        ),
      ),
    );
  }
}

class _BookSelectorSheet extends StatefulWidget {
  final List<BookModel> curatedBooks;
  final String currentBookId;
  final ValueChanged<BookModel> onSelectBook;
  final Function(String title, String author, int pages) onCustomBook;

  const _BookSelectorSheet({
    required this.curatedBooks,
    required this.currentBookId,
    required this.onSelectBook,
    required this.onCustomBook,
  });

  @override
  State<_BookSelectorSheet> createState() => _BookSelectorSheetState();
}

class _BookSelectorSheetState extends State<_BookSelectorSheet> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _authorCtrl = TextEditingController();
  final TextEditingController _pagesCtrl = TextEditingController(text: '200');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _pagesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.78,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF16231D) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.collections_bookmark_rounded, color: AppColors.primary, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    'اختر كتاباً لوِردك اليومي',
                    style: GoogleFonts.rubik(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              labelStyle: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: const [
                Tab(text: 'كتب نافعة مقترحة 📚'),
                Tab(text: 'إضافة كتاب مخصص ✍️'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Curated Books List
                  ListView.separated(
                    padding: const EdgeInsets.all(18),
                    itemCount: widget.curatedBooks.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final b = widget.curatedBooks[index];
                      final isSelected = b.id == widget.currentBookId;

                      return InkWell(
                        onTap: () => widget.onSelectBook(b),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.accent.withValues(alpha: isDark ? 0.2 : 0.1)
                                : (isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF9FBF9)),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.accent
                                  : (isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.06)),
                              width: isSelected ? 1.8 : 1.0,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      b.category,
                                      style: GoogleFonts.rubik(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${b.totalPages} صفحة',
                                    style: GoogleFonts.rubik(
                                      fontSize: 12,
                                      color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                b.title,
                                style: GoogleFonts.rubik(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : AppColors.textPrimaryLight,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                b.author,
                                style: GoogleFonts.rubik(
                                  fontSize: 12,
                                  color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                b.description,
                                style: GoogleFonts.rubik(
                                  fontSize: 11.5,
                                  color: isDark ? Colors.white54 : Colors.grey.shade600,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // Tab 2: Custom Book
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'سجل أي كتاب تقرأه حالياً:',
                          style: GoogleFonts.rubik(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : AppColors.textSecondaryLight,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _titleCtrl,
                          textDirection: TextDirection.rtl,
                          decoration: InputDecoration(
                            labelText: 'اسم الكتاب',
                            labelStyle: GoogleFonts.rubik(),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            prefixIcon: const Icon(Icons.book_outlined),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _authorCtrl,
                          textDirection: TextDirection.rtl,
                          decoration: InputDecoration(
                            labelText: 'اسم المؤلف / الكاتب',
                            labelStyle: GoogleFonts.rubik(),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            prefixIcon: const Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _pagesCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'إجمالي عدد الصفحات',
                            labelStyle: GoogleFonts.rubik(),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            prefixIcon: const Icon(Icons.numbers_outlined),
                          ),
                        ),
                        const Spacer(),
                        ElevatedButton(
                          onPressed: () {
                            final title = _titleCtrl.text.trim();
                            if (title.isEmpty) return;
                            final author = _authorCtrl.text.trim();
                            final pages = (int.tryParse(_pagesCtrl.text.trim()) ?? 200).clamp(1, 50000);
                            widget.onCustomBook(title, author, pages);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text(
                            'اعتماد الكتاب والبدء في القراءة',
                            style: GoogleFonts.rubik(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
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
