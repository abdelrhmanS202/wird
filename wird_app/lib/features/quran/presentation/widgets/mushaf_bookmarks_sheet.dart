import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../prayer_times/presentation/cubit/prayer_times_cubit.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/mushaf_bookmark.dart';
import '../../data/services/mushaf_bookmark_service.dart';
import 'islamic_ayah_marker.dart';

/// Organized, HCI-friendly Mushaf Bookmarks Log (سجل علامات المصحف).
/// Displays every saved bookmark with its custom label, color, Surah name,
/// page number, and Juz. Tapping any card jumps directly to that page.
class MushafBookmarksSheet extends StatefulWidget {
  final int? currentPage;
  final ValueChanged<int> onSelectPage;

  const MushafBookmarksSheet({
    super.key,
    this.currentPage,
    required this.onSelectPage,
  });

  static Future<void> show(
    BuildContext context, {
    int? currentPage,
    required ValueChanged<int> onSelectPage,
  }) async {
    int userId = 0;
    try {
      final authState = context.read<AuthCubit>().state;
      if (authState is Authenticated) {
        userId = authState.user.id;
      }
    } catch (_) {}

    await MushafBookmarkService.instance.loadForUser(userId: userId);
    if (!context.mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MushafBookmarksSheet(
        currentPage: currentPage,
        onSelectPage: onSelectPage,
      ),
    );
  }

  @override
  State<MushafBookmarksSheet> createState() => _MushafBookmarksSheetState();
}

class _MushafBookmarksSheetState extends State<MushafBookmarksSheet> {
  String _sortMode = 'recent'; // 'recent' | 'page'
  String? _colorFilter;

  @override
  void initState() {
    super.initState();
    MushafBookmarkService.instance.addListener(_onServiceChanged);
  }

  @override
  void dispose() {
    MushafBookmarkService.instance.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  void _syncToBackendIfLoggedIn() {
    try {
      final service = context.read<PrayerTimesCubit>().service;
      service.syncSettingsToBackend();
    } catch (_) {}
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final isToday = now.year == dt.year && now.month == dt.month && now.day == dt.day;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (isToday) return 'اليوم $hh:$mm';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final service = MushafBookmarkService.instance;
    final allBookmarks = service.bookmarks;

    final visible = allBookmarks.where((b) {
      if (_colorFilter != null && b.colorKey != _colorFilter) return false;
      return true;
    }).toList();

    if (_sortMode == 'page') {
      visible.sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    } else {
      visible.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF12231B) : const Color(0xFFFDF8EE),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.bookmarks_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'سجل علامات المصحف',
                            style: GoogleFonts.rubik(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              IslamicAyahMarker.toArabicDigits(allBookmarks.length),
                              style: GoogleFonts.rubik(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.accent : AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        service.isGuest
                            ? 'محفوظة محلياً على جهازك (وضع الضيف)'
                            : 'سجلك الخاص • اضغط على أي علامة للانتقال فوراً',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.rubik(
                          fontSize: 11,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.currentPage != null)
                  ElevatedButton.icon(
                    onPressed: () async {
                      final saved = await MushafBookmarkEditorSheet.show(
                        context,
                        pageNumber: widget.currentPage!,
                      );
                      if (saved) _syncToBackendIfLoggedIn();
                    },
                    icon: const Icon(Icons.bookmark_add_rounded, size: 16),
                    label: Text(
                      'إضافة هنا',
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
              ],
            ),
          ),

          // Sort & Color Filter Bar
          if (allBookmarks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
              child: Row(
                children: [
                  _buildSortChip('الأحدث', 'recent', isDark),
                  const SizedBox(width: 6),
                  _buildSortChip('ترتيب المصحف', 'page', isDark),
                  const Spacer(),
                  // Color filter dots
                  GestureDetector(
                    onTap: () => setState(() => _colorFilter = null),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: _colorFilter == null
                            ? AppColors.primary.withValues(alpha: 0.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'الكل',
                        style: GoogleFonts.rubik(
                          fontSize: 11,
                          fontWeight: _colorFilter == null ? FontWeight.bold : FontWeight.w500,
                          color: _colorFilter == null
                              ? (isDark ? AppColors.accent : AppColors.primary)
                              : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  for (final c in MushafBookmarkColor.palette)
                    GestureDetector(
                      onTap: () => setState(() {
                        _colorFilter = _colorFilter == c.key ? null : c.key;
                      }),
                      child: Container(
                        width: 18,
                        height: 18,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        decoration: BoxDecoration(
                          color: c.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _colorFilter == c.key
                                ? (isDark ? Colors.white : Colors.black87)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

          Divider(
            height: 1,
            color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
          ),

          // Bookmarks List
          Expanded(
            child: visible.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bookmark_border_rounded,
                            size: 52,
                            color: Colors.grey.withValues(alpha: 0.45),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            allBookmarks.isEmpty
                                ? 'لا توجد علامات محفوظة بعد'
                                : 'لا توجد علامات بهذا اللون',
                            style: GoogleFonts.rubik(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white70 : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'أضف أكثر من علامة (مثل: علامة حفظ، علامة ورد، مراجعة) للعودة إليها بضغطة واحدة.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              color: Colors.grey,
                              height: 1.4,
                            ),
                          ),
                          if (widget.currentPage != null && allBookmarks.isEmpty) ...[
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () async {
                                final saved = await MushafBookmarkEditorSheet.show(
                                  context,
                                  pageNumber: widget.currentPage!,
                                );
                                if (saved) _syncToBackendIfLoggedIn();
                              },
                              icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                              label: Text(
                                'إضافة أول علامة للصفحة ${IslamicAyahMarker.toArabicDigits(widget.currentPage!)}',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, index) {
                      final bm = visible[index];
                      final isHere = widget.currentPage == bm.pageNumber;
                      return _buildBookmarkCard(bm, isDark, isHere);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortChip(String title, String mode, bool isDark) {
    final active = _sortMode == mode;
    return GestureDetector(
      onTap: () => setState(() => _sortMode = mode),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary
              : (isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFEEE6D8)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          title,
          style: GoogleFonts.rubik(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: active ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
          ),
        ),
      ),
    );
  }

  Widget _buildBookmarkCard(MushafBookmark bm, bool isDark, bool isHere) {
    final surahDisplay = bm.surahName.isNotEmpty
        ? 'سورة ${bm.surahName}'
        : 'سورة ${QuranDataSource.getSurahForPage(bm.pageNumber).name}';

    return Material(
      color: isDark ? const Color(0xFF183025) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.pop(context);
          widget.onSelectPage(bm.pageNumber);
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isHere
                  ? bm.color.withValues(alpha: 0.6)
                  : (isDark ? Colors.white10 : const Color(0xFFE9E0D1)),
              width: isHere ? 1.4 : 1,
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Color visual indicator bar
                Container(
                  width: 6,
                  color: bm.color,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 11, 12, 11),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: bm.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.bookmark_rounded,
                            color: bm.color,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      bm.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.rubik(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : AppColors.textPrimaryLight,
                                      ),
                                    ),
                                  ),
                                  if (isHere) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: bm.color.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'الحالية',
                                        style: GoogleFonts.rubik(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: bm.color,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      '$surahDisplay • صفحة ${IslamicAyahMarker.toArabicDigits(bm.pageNumber)} • الجزء ${IslamicAyahMarker.toArabicDigits(bm.juzNumber)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.rubik(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: isDark ? AppColors.accent : AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (bm.note != null && bm.note!.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  bm.note!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.rubik(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                _formatDate(bm.updatedAt),
                                style: GoogleFonts.rubik(
                                  fontSize: 10,
                                  color: Colors.grey.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Edit & Delete actions
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          tooltip: 'تعديل اسم أو لون العلامة',
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                          onPressed: () async {
                            final saved = await MushafBookmarkEditorSheet.show(
                              context,
                              pageNumber: bm.pageNumber,
                              existing: bm,
                            );
                            if (saved) _syncToBackendIfLoggedIn();
                          },
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          tooltip: 'حذف العلامة',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.error,
                          ),
                          onPressed: () async {
                            final removed = await MushafBookmarkService.instance.deleteBookmark(bm.id);
                            _syncToBackendIfLoggedIn();
                            if (removed != null && mounted) {
                              ScaffoldMessenger.of(context).hideCurrentSnackBar();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'تم حذف "${removed.label}"',
                                    style: GoogleFonts.rubik(fontSize: 12),
                                  ),
                                  action: SnackBarAction(
                                    label: 'تراجع',
                                    textColor: AppColors.accent,
                                    onPressed: () async {
                                      await MushafBookmarkService.instance.restoreBookmark(removed);
                                      _syncToBackendIfLoggedIn();
                                    },
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Focused HCI sheet for adding or renaming/recoloring a Mushaf bookmark.
class MushafBookmarkEditorSheet extends StatefulWidget {
  final int pageNumber;
  final MushafBookmark? existing;

  const MushafBookmarkEditorSheet({
    super.key,
    required this.pageNumber,
    this.existing,
  });

  static Future<bool> show(
    BuildContext context, {
    required int pageNumber,
    MushafBookmark? existing,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MushafBookmarkEditorSheet(
        pageNumber: pageNumber,
        existing: existing,
      ),
    );
    return result == true;
  }

  @override
  State<MushafBookmarkEditorSheet> createState() => _MushafBookmarkEditorSheetState();
}

class _MushafBookmarkEditorSheetState extends State<MushafBookmarkEditorSheet> {
  late final TextEditingController _labelController;
  late final TextEditingController _noteController;
  late String _selectedColorKey;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(
      text: widget.existing?.label ?? 'علامة ورد',
    );
    _noteController = TextEditingController(
      text: widget.existing?.note ?? '',
    );
    _selectedColorKey = widget.existing?.colorKey ?? 'emerald';
  }

  @override
  void dispose() {
    _labelController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    int userId = 0;
    try {
      final authState = context.read<AuthCubit>().state;
      if (authState is Authenticated) {
        userId = authState.user.id;
      }
    } catch (_) {}

    final label = _labelController.text.trim().isEmpty
        ? 'علامة تلاوة'
        : _labelController.text.trim();
    final note = _noteController.text.trim();

    if (widget.existing != null) {
      await MushafBookmarkService.instance.updateBookmark(
        widget.existing!.copyWith(
          label: label,
          colorKey: _selectedColorKey,
          note: note.isEmpty ? null : note,
          clearNote: note.isEmpty,
        ),
      );
    } else {
      await MushafBookmarkService.instance.addBookmark(
        pageNumber: widget.pageNumber,
        label: label,
        colorKey: _selectedColorKey,
        note: note.isEmpty ? null : note,
        userId: userId,
      );
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surah = QuranDataSource.getSurahForPage(widget.pageNumber);
    final juz = QuranDataSource.getJuzForPage(widget.pageNumber);
    final selectedColor = MushafBookmarkColor.fromKey(_selectedColorKey).color;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14271E) : const Color(0xFFFDF8EE),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: selectedColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.bookmark_rounded, color: selectedColor, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.existing == null ? 'إضافة علامة جديدة' : 'تعديل العلامة',
                        style: GoogleFonts.rubik(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : AppColors.primary,
                        ),
                      ),
                      Text(
                        'سورة ${surah.name} • صفحة ${IslamicAyahMarker.toArabicDigits(widget.pageNumber)} • الجزء ${IslamicAyahMarker.toArabicDigits(juz)}',
                        style: GoogleFonts.rubik(
                          fontSize: 11.5,
                          color: isDark ? AppColors.accent : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Quick 1-tap preset labels
            Text(
              'اختيار سريع لاسم العلامة:',
              style: GoogleFonts.rubik(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MushafBookmark.presetLabels.map((preset) {
                final active = _labelController.text.trim() == preset.label;
                final presetColor = MushafBookmarkColor.fromKey(preset.colorKey).color;
                return ChoiceChip(
                  label: Text(
                    preset.label,
                    style: GoogleFonts.rubik(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: active ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                    ),
                  ),
                  selected: active,
                  selectedColor: presetColor,
                  backgroundColor: isDark ? Colors.white10 : Colors.white,
                  side: BorderSide(
                    color: active ? presetColor : Colors.grey.withValues(alpha: 0.25),
                  ),
                  onSelected: (_) {
                    setState(() {
                      _labelController.text = preset.label;
                      _selectedColorKey = preset.colorKey;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Custom label input
            TextField(
              controller: _labelController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'اسم العلامة (مثال: علامة حفظ، علامة ورد...)',
                prefixIcon: Icon(Icons.label_outline_rounded, color: selectedColor),
                filled: true,
                fillColor: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Color selector
            Row(
              children: [
                Text(
                  'لون العلامة:',
                  style: GoogleFonts.rubik(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
                const SizedBox(width: 12),
                for (final item in MushafBookmarkColor.palette)
                  GestureDetector(
                    onTap: () => setState(() => _selectedColorKey = item.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: _selectedColorKey == item.key ? 30 : 24,
                      height: _selectedColorKey == item.key ? 30 : 24,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: item.color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _selectedColorKey == item.key
                              ? (isDark ? Colors.white : Colors.black87)
                              : Colors.transparent,
                          width: 2.2,
                        ),
                      ),
                      child: _selectedColorKey == item.key
                          ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Optional note
            TextField(
              controller: _noteController,
              maxLines: 2,
              minLines: 1,
              decoration: InputDecoration(
                labelText: 'ملاحظة قصيرة (اختياري)',
                prefixIcon: const Icon(Icons.notes_rounded, color: Colors.grey),
                filled: true,
                fillColor: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check_rounded, size: 19),
              label: Text(
                widget.existing == null ? 'حفظ العلامة في السجل' : 'حفظ التعديلات',
                style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: selectedColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
