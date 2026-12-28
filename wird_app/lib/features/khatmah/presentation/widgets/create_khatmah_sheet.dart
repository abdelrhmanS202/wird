import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../cubit/khatmah_cubit.dart';

/// Modal bottom sheet to create and configure a new Khatmah step-by-step.
/// Modern, serene Islamic wizard with zero emojis, zero harsh outlines,
/// and rich interactive calculators.
class CreateKhatmahSheet extends StatefulWidget {
  const CreateKhatmahSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateKhatmahSheet(),
    );
  }

  @override
  State<CreateKhatmahSheet> createState() => _CreateKhatmahSheetState();
}

class _CreateKhatmahSheetState extends State<CreateKhatmahSheet> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 4;

  // Step 1: Start Point
  // 0: Start of Mushaf (page 1)
  // 1: By Page number (1..604)
  // 2: By Surah (1..114)
  // 3: By Juz (1..30)
  int _startModeIndex = 0;
  int _selectedStartPage = 1;
  final TextEditingController _pageInputController = TextEditingController(text: '1');
  final TextEditingController _surahSearchController = TextEditingController();
  String _surahSearchQuery = '';

  // Step 2: Duration & Daily Quantity
  int _targetDays = 30; // Default 30 days
  final TextEditingController _titleController = TextEditingController(text: 'ختمة الـ 30 يوماً');

  // Step 3: Reading Mode, Reminders & Focus Shield
  String _preferredReadingMode = 'in_app'; // 'in_app' or 'physical_mushaf'
  String _scheduleType = 'fixed_time'; // 'fixed_time' or 'prayer_linked'
  String _fixedTime = '06:00';
  String _prayerName = 'الفجر';
  final int _offsetMinutes = 15;
  bool _enableFocusShield = true;

  // Static Juz to page mapping (aligned with QuranDataSource Madani Mushaf)
  static const Map<int, int> _juzStartPages = {
    1: 1, 2: 22, 3: 42, 4: 62, 5: 82, 6: 102, 7: 121, 8: 142, 9: 162, 10: 182,
    11: 201, 12: 222, 13: 242, 14: 262, 15: 282, 16: 302, 17: 322, 18: 342, 19: 362, 20: 382,
    21: 402, 22: 422, 23: 442, 24: 462, 25: 482, 26: 502, 27: 522, 28: 542, 29: 562, 30: 582,
  };

  @override
  void dispose() {
    _pageController.dispose();
    _pageInputController.dispose();
    _titleController.dispose();
    _surahSearchController.dispose();
    super.dispose();
  }

  int get _remainingPages => (604 - _selectedStartPage + 1).clamp(1, 604);
  int get _dailyPages => (_remainingPages / _targetDays).ceil().clamp(1, 604);

  String get _quranQuantityLabel {
    final pages = _dailyPages;
    if (pages <= 3) {
      return 'حوالي ربع حزب يومياً ($pages صفحات)';
    } else if (pages <= 6) {
      return 'حوالي نصف حزب يومياً ($pages صفحات)';
    } else if (pages <= 11) {
      return 'حزب كامل (نصف جزء) يومياً ($pages صفحة)';
    } else if (pages <= 21) {
      return 'جزء كامل يومياً ($pages صفحة)';
    } else if (pages <= 42) {
      final ajza = (pages / 20).toStringAsFixed(1);
      return 'حوالي $ajza جزء يومياً ($pages صفحة)';
    } else {
      final ajza = (pages / 20).toStringAsFixed(1);
      return '$ajza أجزاء يومياً ($pages صفحة)';
    }
  }

  int get _estimatedMinutesDaily => (_dailyPages * 1.2).ceil().clamp(2, 240);

  DateTime get _expectedEndDate => DateTime.now().add(Duration(days: _targetDays));

  String _formatDate(DateTime d) {
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _getSurahNameForPage(int page) {
    for (int i = QuranDataSource.surahs.length - 1; i >= 0; i--) {
      if (page >= QuranDataSource.surahs[i].startPage) {
        return 'سورة ${QuranDataSource.surahs[i].name}';
      }
    }
    return 'سورة الفاتحة';
  }

  int _getJuzForPage(int page) {
    for (int j = 30; j >= 1; j--) {
      if (page >= (_juzStartPages[j] ?? 1)) {
        return j;
      }
    }
    return 1;
  }

  void _setStartPage(int page) {
    final clamped = page.clamp(1, 604);
    setState(() {
      _selectedStartPage = clamped;
      _pageInputController.text = clamped.toString();
    });
  }

  void _onJuzSelected(int juz) {
    _setStartPage(_juzStartPages[juz] ?? 1);
  }

  void _onSurahSelected(int surahNumber) {
    final surah = QuranDataSource.surahs.firstWhere(
      (s) => s.number == surahNumber,
      orElse: () => QuranDataSource.surahs.first,
    );
    _setStartPage(surah.startPage);
  }

  void _onPageInputChanged(String val) {
    final parsed = int.tryParse(val);
    if (parsed != null && parsed >= 1 && parsed <= 604) {
      _setStartPage(parsed);
    }
  }

  void _setTargetDays(int days) {
    setState(() {
      _targetDays = days.clamp(1, 730);
      _titleController.text = 'ختمة الـ $_targetDays يوماً';
    });
  }

  void _setDailyAjza(double ajza) {
    final pagesPerDay = (ajza * 20).round().clamp(1, 604);
    final calculatedDays = (_remainingPages / pagesPerDay).ceil().clamp(1, 730);
    _setTargetDays(calculatedDays);
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _confirmAndCreateKhatmah();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _confirmAndCreateKhatmah() async {
    final khatmahCubit = context.read<KhatmahCubit>();
    final wirdCubit = context.read<WirdCubit>();

    final khatmahTitle = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : 'ختمة الـ $_targetDays يوماً';

    // 1. Start Khatmah in KhatmahCubit
    await khatmahCubit.startNewKhatmah(
      targetDays: _targetDays,
      startPage: _selectedStartPage,
      title: khatmahTitle,
    );

    // 2. Automatically create / update linked Quran wird in Wird Manager
    final wirdTitle = '$khatmahTitle ($_quranQuantityLabel)';
    await wirdCubit.addNewWird(
      title: wirdTitle,
      type: 'quran',
      scheduleType: _scheduleType,
      fixedTime: _scheduleType == 'fixed_time' ? _fixedTime : null,
      prayerName: _scheduleType == 'prayer_linked' ? _prayerName : null,
      offsetMinutes: _scheduleType == 'prayer_linked' ? _offsetMinutes : 0,
      targetUnits: _dailyPages,
      unitLabel: 'صفحة',
      currentPage: _selectedStartPage,
      frequency: 'daily',
    );

    // 3. Ensure KhatmahCubit reloads state
    await khatmahCubit.loadCurrentKhatmah();

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم بدء $khatmahTitle بنجاح وإضافتها إلى قائمة الختمات والأوراد',
            style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.white;

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 12),
            // Drag handle
            Center(
              child: Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Sheet Title & Step Indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'تخصيص خطة الختمة المباركة',
                          style: GoogleFonts.rubik(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'خطوة ${_currentStep + 1} من $_totalSteps',
                          style: GoogleFonts.rubik(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Progress segments
                  Row(
                    children: List.generate(_totalSteps, (index) {
                      final isActive = index == _currentStep;
                      final isPassed = index < _currentStep;
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          height: 4,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary
                                : isPassed
                                    ? AppColors.primary.withValues(alpha: 0.4)
                                    : (isDark ? Colors.white10 : Colors.black12),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Step Content (PageView)
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (step) => setState(() => _currentStep = step),
                children: [
                  _buildStep1StartPoint(isDark),
                  _buildStep2DurationAndQuantity(isDark),
                  _buildStep3RecitationAndReminders(isDark),
                  _buildStep4ReviewAndPledge(isDark),
                ],
              ),
            ),

            // Bottom Navigation Actions
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: surfaceColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  if (_currentStep > 0) ...[
                    Expanded(
                      flex: 1,
                      child: TextButton.icon(
                        onPressed: _prevStep,
                        icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                        label: Text(
                          'السابق',
                          style: GoogleFonts.rubik(fontWeight: FontWeight.w600),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: isDark ? Colors.white70 : Colors.black54,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _nextStep,
                      icon: Icon(
                        _currentStep == _totalSteps - 1
                            ? Icons.check_circle_rounded
                            : Icons.arrow_back_ios_new_rounded,
                        size: 18,
                      ),
                      label: Text(
                        _currentStep == _totalSteps - 1
                            ? 'بدء الختمة وتثبيت الورد'
                            : 'التالي',
                        style: GoogleFonts.rubik(fontSize: 14.5, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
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

  // ==========================================
  // STEP 1: STARTING POINT
  // ==========================================
  Widget _buildStep1StartPoint(bool isDark) {
    final filteredSurahs = QuranDataSource.surahs.where((s) {
      if (_surahSearchQuery.isEmpty) return true;
      return s.name.contains(_surahSearchQuery) || s.number.toString().contains(_surahSearchQuery);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            title: 'نقطة انطلاق الختمة في المصحف',
            subtitle: 'حدد بدقة موضع بداية تلاوتك (صفحة، سورة، أو جزء)',
            icon: Icons.menu_book_rounded,
          ),
          const SizedBox(height: 16),

          // 1. Current Selected Start Point Display Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'صفحة البداية الحالية:',
                      style: GoogleFonts.rubik(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      'صفحة $_selectedStartPage من 604',
                      style: GoogleFonts.rubik(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Quick -10, -1, Page Number, +1, +10 Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildStepQuickButton(
                      label: '-10',
                      onTap: _selectedStartPage > 10 ? () => _setStartPage(_selectedStartPage - 10) : null,
                    ),
                    const SizedBox(width: 6),
                    _buildStepQuickButton(
                      label: '-1',
                      onTap: _selectedStartPage > 1 ? () => _setStartPage(_selectedStartPage - 1) : null,
                    ),
                    const SizedBox(width: 10),

                    // Page Display Container
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceVariantDark : AppColors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '$_selectedStartPage',
                        style: GoogleFonts.rubik(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),
                    _buildStepQuickButton(
                      label: '+1',
                      onTap: _selectedStartPage < 604 ? () => _setStartPage(_selectedStartPage + 1) : null,
                    ),
                    const SizedBox(width: 6),
                    _buildStepQuickButton(
                      label: '+10',
                      onTap: _selectedStartPage < 595 ? () => _setStartPage(_selectedStartPage + 10) : null,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Position details (Surah, Juz, Remaining)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: Text(
                        _getSurahNameForPage(_selectedStartPage),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(width: 1, height: 16, color: Colors.grey.withValues(alpha: 0.3)),
                    Expanded(
                      child: Text(
                        'الجزء ${_getJuzForPage(_selectedStartPage)}',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(width: 1, height: 16, color: Colors.grey.withValues(alpha: 0.3)),
                    Expanded(
                      child: Text(
                        'متبقي $_remainingPages صفحة',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.rubik(fontSize: 12.5, color: Colors.grey),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 2. Selection Mode Tabs
          Text(
            'اختر طريقة تحديد موضع البداية:',
            style: GoogleFonts.rubik(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildStartModePill(0, 'أول المصحف', Icons.auto_stories_rounded, isDark),
              const SizedBox(width: 6),
              _buildStartModePill(1, 'برقم الصفحة', Icons.tag_rounded, isDark),
              const SizedBox(width: 6),
              _buildStartModePill(2, 'بالسورة', Icons.bookmark_border_rounded, isDark),
              const SizedBox(width: 6),
              _buildStartModePill(3, 'بالأجزاء', Icons.format_list_numbered_rounded, isDark),
            ],
          ),
          const SizedBox(height: 16),

          // 3. Dynamic content based on selected mode
          if (_startModeIndex == 0) ...[
            // Mode 0: Start of Mushaf (Page 1)
            _buildModeCard(
              isDark: isDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'البداية من أول المصحف الشريف',
                              style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'سورة الفاتحة - صفحة 1 (الختمة الكاملة 604 صفحات)',
                              style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _setStartPage(1),
                      icon: const Icon(Icons.done_all_rounded, size: 18),
                      label: Text(
                        _selectedStartPage == 1 ? 'محددة حالياً (صفحة 1)' : 'تعيين البداية من صفحة 1',
                        style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _selectedStartPage == 1
                            ? AppColors.primary
                            : (isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.05)),
                        foregroundColor: _selectedStartPage == 1
                            ? Colors.white
                            : (isDark ? Colors.white : Colors.black87),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (_startModeIndex == 1) ...[
            // Mode 1: Directly by Page number (1..604)
            _buildModeCard(
              isDark: isDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('أدخل رقم الصفحة مباشرة (من 1 إلى 604):', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        onPressed: _selectedStartPage > 1 ? () => _setStartPage(_selectedStartPage - 1) : null,
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _pageInputController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.rubik(fontSize: 20, fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          onChanged: _onPageInputChanged,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: _selectedStartPage < 604 ? () => _setStartPage(_selectedStartPage + 1) : null,
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Quick page jump pills
                  Text('قفز سريع لصفحة محددة:', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [50, 100, 150, 200, 300, 400, 500].map((pg) {
                      return ActionChip(
                        label: Text('ص $pg'),
                        onPressed: () => _setStartPage(pg),
                        backgroundColor: _selectedStartPage == pg
                            ? AppColors.primary
                            : (isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
                        labelStyle: GoogleFonts.rubik(
                          fontSize: 11.5,
                          color: _selectedStartPage == pg ? Colors.white : AppColors.primary,
                          fontWeight: _selectedStartPage == pg ? FontWeight.bold : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        side: BorderSide.none,
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ] else if (_startModeIndex == 2) ...[
            // Mode 2: By Surah (1..114) with search
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _surahSearchController,
                  onChanged: (val) => setState(() => _surahSearchQuery = val.trim()),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن سورة (مثال: البقرة، الكهف، يس، الملك...)',
                    hintStyle: GoogleFonts.rubik(fontSize: 12.5, color: Colors.grey),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.primary),
                    filled: true,
                    fillColor: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 220,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: filteredSurahs.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, idx) {
                      final surah = filteredSurahs[idx];
                      final isSelected = _selectedStartPage == surah.startPage;
                      return InkWell(
                        onTap: () => _onSurahSelected(surah.number),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary.withValues(alpha: 0.15) : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${surah.number}.',
                                    style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'سورة ${surah.name}',
                                    style: GoogleFonts.rubik(
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                      color: isSelected ? AppColors.primary : null,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '(${surah.revelationType})',
                                    style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                                  ),
                                ],
                              ),
                              Text(
                                'صفحة ${surah.startPage}',
                                style: GoogleFonts.rubik(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected ? AppColors.primary : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ] else if (_startModeIndex == 3) ...[
            // Mode 3: By Juz (1..30)
            Container(
              height: 220,
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListView.separated(
                padding: const EdgeInsets.all(8),
                itemCount: 30,
                separatorBuilder: (context, index) => const Divider(height: 1, indent: 16, endIndent: 16),
                itemBuilder: (context, idx) {
                  final juz = idx + 1;
                  final startPg = _juzStartPages[juz] ?? 1;
                  final isSelected = _selectedStartPage == startPg;
                  return InkWell(
                    onTap: () => _onJuzSelected(juz),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary.withValues(alpha: 0.15) : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الجزء $juz',
                            style: GoogleFonts.rubik(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? AppColors.primary : null,
                            ),
                          ),
                          Text(
                            'يبدأ من صفحة $startPg (${_getSurahNameForPage(startPg)})',
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              color: isSelected ? AppColors.primary : Colors.grey,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 18),
          // Confirmation Summary Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'ستبدأ الختمة من صفحة $_selectedStartPage (${_getSurahNameForPage(_selectedStartPage)} - الجزء ${_getJuzForPage(_selectedStartPage)}). المتبقي حتى الختم: $_remainingPages صفحة.',
                    style: GoogleFonts.rubik(fontSize: 12.5, height: 1.4, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ==========================================
  // STEP 2: DURATION & QUANTITY CALCULATOR
  // ==========================================
  Widget _buildStep2DurationAndQuantity(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            title: 'مدة الختمة وحساب الكمية اليومية',
            subtitle: 'حاسبة تفاعلية ذكية لحساب الورد اليومي والوقت المتوقع',
            icon: Icons.calculate_outlined,
          ),
          const SizedBox(height: 16),

          // Duration Slider & Counter Card
          _buildModeCard(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'مدة الختمة الكاملة:',
                        style: GoogleFonts.rubik(fontWeight: FontWeight.w600, fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '$_targetDays يوماً',
                      style: GoogleFonts.rubik(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AppColors.primary,
                    inactiveTrackColor: isDark ? Colors.white12 : Colors.black12,
                    thumbColor: AppColors.primary,
                    trackHeight: 6,
                  ),
                  child: Slider(
                    value: _targetDays.toDouble().clamp(1.0, 365.0),
                    min: 1,
                    max: 365,
                    divisions: 364,
                    onChanged: (val) => _setTargetDays(val.toInt()),
                  ),
                ),
                const SizedBox(height: 10),
                // Quick preset duration pills
                Row(
                  children: [
                    _buildPresetDurationPill(15, '15 يوم'),
                    const SizedBox(width: 6),
                    _buildPresetDurationPill(30, '30 يوم'),
                    const SizedBox(width: 6),
                    _buildPresetDurationPill(60, '60 يوم'),
                    const SizedBox(width: 6),
                    _buildPresetDurationPill(90, '90 يوم'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Or choose by daily Quran volume (Ajza/Ahzab)
          Text('أو اختر بمقدار الورد القرآني اليومي:', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildAjzaOptionChip(0.5, 'نصف جزء (حزب)'),
              _buildAjzaOptionChip(1.0, 'جزء كامل'),
              _buildAjzaOptionChip(2.0, 'جزئين'),
              _buildAjzaOptionChip(3.0, '3 أجزاء'),
            ],
          ),
          const SizedBox(height: 18),

          // Live Calculation Results Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                _buildCalcRow(
                  icon: Icons.menu_book_rounded,
                  label: 'مقدار الورد اليومي',
                  value: '$_dailyPages صفحة / يوم',
                  highlight: true,
                ),
                const Divider(height: 18),
                _buildCalcRow(
                  icon: Icons.auto_stories_rounded,
                  label: 'الوصف القرآني',
                  value: _quranQuantityLabel,
                ),
                const Divider(height: 18),
                _buildCalcRow(
                  icon: Icons.timer_outlined,
                  label: 'الوقت المقدر للتلاوة',
                  value: 'حوالي $_estimatedMinutesDaily دقيقة',
                ),
                const Divider(height: 18),
                _buildCalcRow(
                  icon: Icons.event_available_rounded,
                  label: 'موعد الختم المتوقع',
                  value: _formatDate(_expectedEndDate),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ==========================================
  // STEP 3: RECITATION MODE, REMINDER & FOCUS
  // ==========================================
  Widget _buildStep3RecitationAndReminders(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            title: 'أسلوب التلاوة والتنبيه ودرع التركيز',
            subtitle: 'اختر طريقة القراءة وتوقيت التذكير لحماية وقتك',
            icon: Icons.notifications_active_outlined,
          ),
          const SizedBox(height: 16),

          // Reading Mode Choice
          Text('طريقة التلاوة المعتمدة:', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildChoiceCard(
                  selected: _preferredReadingMode == 'in_app',
                  title: 'مصحف التطبيق الرقمي',
                  subtitle: 'مؤقت التدبر وكاشف العجلة والتقليب الهادئ',
                  icon: Icons.phone_android_rounded,
                  isDark: isDark,
                  onTap: () => setState(() => _preferredReadingMode = 'in_app'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildChoiceCard(
                  selected: _preferredReadingMode == 'physical_mushaf',
                  title: 'المصحف الورقي الشخصي',
                  subtitle: 'التوثيق الصوتي وقسم اليمين الصادق',
                  icon: Icons.menu_book_rounded,
                  isDark: isDark,
                  onTap: () => setState(() => _preferredReadingMode = 'physical_mushaf'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Reminder Schedule
          Text('موعد التنبيه اليومي بالورد:', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          _buildModeCard(
            isDark: isDark,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildRadioOption(
                        title: 'وقت محدد بالساعة',
                        selected: _scheduleType == 'fixed_time',
                        onTap: () => setState(() => _scheduleType = 'fixed_time'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildRadioOption(
                        title: 'مرتبط بمواقيت الصلاة',
                        selected: _scheduleType == 'prayer_linked',
                        onTap: () => setState(() => _scheduleType = 'prayer_linked'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_scheduleType == 'fixed_time') ...[
                  InkWell(
                    onTap: () async {
                      final parts = _fixedTime.split(':');
                      final initialTime = TimeOfDay(
                        hour: int.tryParse(parts[0]) ?? 6,
                        minute: int.tryParse(parts[1]) ?? 0,
                      );
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: initialTime,
                      );
                      if (picked != null) {
                        final h = picked.hour.toString().padLeft(2, '0');
                        final m = picked.minute.toString().padLeft(2, '0');
                        setState(() => _fixedTime = '$h:$m');
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.access_time_rounded, color: AppColors.primary, size: 20),
                              const SizedBox(width: 8),
                              Text('وقت التنبيه المحدد:', style: GoogleFonts.rubik()),
                            ],
                          ),
                          Text(
                            _fixedTime,
                            style: GoogleFonts.rubik(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'].map((p) {
                      final isSelected = _prayerName == p;
                      return ChoiceChip(
                        label: Text('بعد صلاة $p (+15 دقيقة)'),
                        selected: isSelected,
                        onSelected: (val) {
                          if (val) setState(() => _prayerName = p);
                        },
                        selectedColor: AppColors.primary.withValues(alpha: 0.18),
                        labelStyle: GoogleFonts.rubik(
                          color: isSelected ? AppColors.primary : null,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: BorderSide.none,
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Focus Shield Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _enableFocusShield
                        ? AppColors.primary.withValues(alpha: 0.15)
                        : Colors.grey.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.shield_outlined,
                    color: _enableFocusShield ? AppColors.primary : Colors.grey,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'درع التركيز وحظر المشتتات',
                        style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'حظر التطبيقات والإشعارات أثناء وقت القراءة لتصفية الذهن.',
                        style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _enableFocusShield,
                  activeThumbColor: AppColors.primary,
                  onChanged: (val) => setState(() => _enableFocusShield = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ==========================================
  // STEP 4: REVIEW, NAME & SOLEMN PLEDGE
  // ==========================================
  Widget _buildStep4ReviewAndPledge(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            title: 'مراجعة خطة الختمة وتأكيد العهد',
            subtitle: 'سمِّ ختمتك المباركة وتوكل على الله في بدء رحلتك مع القرآن',
            icon: Icons.verified_outlined,
          ),
          const SizedBox(height: 16),

          // Khatmah Title Field
          Text('تسمية الختمة المباركة (اختياري):', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            style: GoogleFonts.rubik(fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              filled: true,
              fillColor: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
              hintText: 'مثال: ختمة التدبر، ختمة شهر رمضان المبارك...',
              prefixIcon: const Icon(Icons.bookmark_outline_rounded, color: AppColors.primary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 18),

          // Comprehensive Summary Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                _buildSummaryItem(
                  icon: Icons.play_circle_outline_rounded,
                  label: 'نقطة الانطلاق',
                  value: 'صفحة $_selectedStartPage (${_getSurahNameForPage(_selectedStartPage)})',
                ),
                const Divider(height: 16),
                _buildSummaryItem(
                  icon: Icons.menu_book_rounded,
                  label: 'الورد اليومي المطلوب',
                  value: '$_dailyPages صفحة / يوم ($_quranQuantityLabel)',
                ),
                const Divider(height: 16),
                _buildSummaryItem(
                  icon: Icons.timer_outlined,
                  label: 'المدة المقدرة للجلسة',
                  value: 'حوالي $_estimatedMinutesDaily دقيقة يومياً',
                ),
                const Divider(height: 16),
                _buildSummaryItem(
                  icon: Icons.notifications_none_rounded,
                  label: 'موعد التنبيه',
                  value: _scheduleType == 'fixed_time'
                      ? 'يومياً الساعة $_fixedTime'
                      : 'بعد صلاة $_prayerName بـ 15 دقيقة',
                ),
                const Divider(height: 16),
                _buildSummaryItem(
                  icon: Icons.shield_outlined,
                  label: 'درع التركيز',
                  value: _enableFocusShield ? 'مفعّل (حظر المشتتات)' : 'غير مفعّل',
                ),
                const Divider(height: 16),
                _buildSummaryItem(
                  icon: Icons.flag_outlined,
                  label: 'موعد الختام المنتظر',
                  value: _formatDate(_expectedEndDate),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Inspiring Quranic Verse Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Text(
                  '﴿ وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا ﴾',
                  style: GoogleFonts.amiri(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'اجعل نيتك خالصة لوجه الله، وتدبر الآيات وتأنَّ في القراءة ليحيى بها قلبك.',
                  style: GoogleFonts.rubik(fontSize: 12.5, color: Colors.grey, height: 1.4),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ==========================================
  // HELPER WIDGETS
  // ==========================================
  Widget _buildStepHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.rubik(fontSize: 15.5, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepQuickButton({required String label, required VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: onTap != null
              ? AppColors.primary.withValues(alpha: 0.15)
              : Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: GoogleFonts.rubik(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: onTap != null ? AppColors.primary : Colors.grey,
          ),
        ),
      ),
    );
  }

  Widget _buildStartModePill(int index, String label, IconData icon, bool isDark) {
    final isSelected = _startModeIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _startModeIndex = index;
            if (index == 0) {
              _setStartPage(1);
            }
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 17,
                color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.rubik(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeCard({required bool isDark, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }

  Widget _buildPresetDurationPill(int days, String label) {
    final isSelected = _targetDays == days;
    return Expanded(
      child: InkWell(
        onTap: () => _setTargetDays(days),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.rubik(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.primary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAjzaOptionChip(double ajza, String label) {
    return ActionChip(
      label: Text(label),
      onPressed: () => _setDailyAjza(ajza),
      backgroundColor: AppColors.primary.withValues(alpha: 0.08),
      labelStyle: GoogleFonts.rubik(fontSize: 12, color: AppColors.primary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: BorderSide.none,
    );
  }

  Widget _buildCalcRow({
    required IconData icon,
    required String label,
    required String value,
    bool highlight = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: highlight ? AppColors.primary : Colors.grey),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.rubik(fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          textAlign: TextAlign.end,
          style: GoogleFonts.rubik(
            fontSize: highlight ? 14.5 : 13,
            fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
            color: highlight ? AppColors.primary : null,
          ),
        ),
      ],
    );
  }

  Widget _buildChoiceCard({
    required bool selected,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.15)
              : (isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: selected ? AppColors.primary : Colors.grey, size: 24),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.rubik(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: selected ? AppColors.primary : null,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey, height: 1.3),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioOption({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : Colors.grey,
              size: 18,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? AppColors.primary : null,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 2,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: AppColors.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.rubik(fontSize: 13, color: Colors.grey),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
