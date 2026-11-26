import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../data/datasources/hadith_local_data_source.dart';
import '../../data/models/hadith_item_model.dart';

class HadithReaderScreen extends StatefulWidget {
  final int? linkedWirdId;
  final int targetUnits;

  const HadithReaderScreen({
    super.key,
    this.linkedWirdId,
    this.targetUnits = 3,
  });

  static Route route({int? linkedWirdId, int targetUnits = 3}) {
    return MaterialPageRoute(
      builder: (_) => HadithReaderScreen(
        linkedWirdId: linkedWirdId,
        targetUnits: targetUnits,
      ),
    );
  }

  @override
  State<HadithReaderScreen> createState() => _HadithReaderScreenState();
}

class _HadithReaderScreenState extends State<HadithReaderScreen> {
  final HadithLocalDataSource _dataSource = HadithLocalDataSource.instance;
  List<HadithItemModel> _hadiths = [];
  final Set<String> _readHadithIds = {};
  bool _isLoading = true;
  double _fontScale = 1.0;

  @override
  void initState() {
    super.initState();
    _loadHadiths();
  }

  String _getPrefsKey(String id) {
    final now = DateTime.now();
    return 'hadith_read_${now.year}_${now.month}_${now.day}_$id';
  }

  Future<void> _loadHadiths() async {
    final list = await _dataSource.getDailyTargetHadiths(count: widget.targetUnits);
    final prefs = await SharedPreferences.getInstance();

    final readSet = <String>{};
    for (final h in list) {
      if (prefs.getBool(_getPrefsKey(h.id)) == true) {
        readSet.add(h.id);
      }
    }

    if (mounted) {
      setState(() {
        _hadiths = list;
        _readHadithIds.addAll(readSet);
        _isLoading = false;
      });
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

    // Check if all are completed
    if (_hadiths.isNotEmpty && _readHadithIds.length >= _hadiths.length) {
      if (widget.linkedWirdId != null) {
        if (mounted) {
          context.read<WirdCubit>().toggleComplete(widget.linkedWirdId!);
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.verified_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'هنيئاً! أتممت قراءة أحاديث اليوم وتزكية نفسك بنور النبوة ✨',
                    style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final completedCount = _readHadithIds.length;
    final totalCount = _hadiths.length;
    final progress = totalCount > 0 ? (completedCount / totalCount).clamp(0.0, 1.0) : 0.0;
    final isAllDone = totalCount > 0 && completedCount >= totalCount;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ورد الحديث الشريف 📜',
              style: GoogleFonts.rubik(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            Text(
              'رياض الصالحين • الإمام النووي',
              style: GoogleFonts.rubik(fontSize: 11, color: isDark ? Colors.white60 : AppColors.textSecondaryLight),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease_rounded, size: 20),
            onPressed: () => setState(() => _fontScale = (_fontScale - 0.1).clamp(0.85, 1.40)),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase_rounded, size: 20),
            onPressed: () => setState(() => _fontScale = (_fontScale + 0.1).clamp(0.85, 1.40)),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              children: [
                const SizedBox(height: 8),

                // Progress Banner
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.white10 : const Color(0xFFE2D9C8),
                        width: 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? Colors.black12 : AppColors.primary.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isAllDone ? Icons.verified_rounded : Icons.auto_stories_rounded,
                                  color: isAllDone ? AppColors.accent : AppColors.primary,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isAllDone
                                      ? 'تم إكمال أحاديث اليوم بحمد الله'
                                      : 'مقرر اليوم: $totalCount أحاديث',
                                  style: GoogleFonts.rubik(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '$completedCount / $totalCount أحاديث',
                              style: GoogleFonts.rubik(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isAllDone ? AppColors.accent : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: isDark ? Colors.white12 : const Color(0xFFEBE3D5),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isAllDone ? AppColors.accent : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Hadith List
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                    physics: const BouncingScrollPhysics(),
                    itemCount: _hadiths.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final hadith = _hadiths[index];
                      final isRead = _readHadithIds.contains(hadith.id);

                      return _HadithCard(
                        hadith: hadith,
                        isRead: isRead,
                        fontScale: _fontScale,
                        onToggleRead: () => _toggleHadithRead(hadith),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _HadithCard extends StatefulWidget {
  final HadithItemModel hadith;
  final bool isRead;
  final double fontScale;
  final VoidCallback onToggleRead;

  const _HadithCard({
    required this.hadith,
    required this.isRead,
    required this.fontScale,
    required this.onToggleRead,
  });

  @override
  State<_HadithCard> createState() => _HadithCardState();
}

class _HadithCardState extends State<_HadithCard> {
  bool _showExplanation = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: widget.isRead
            ? (isDark ? const Color(0xFF10241A) : const Color(0xFFF1F8F0))
            : (isDark ? AppColors.surfaceDark : AppColors.white),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.isRead
              ? AppColors.primary.withValues(alpha: 0.35)
              : (isDark ? Colors.white10 : const Color(0xFFE2D9C8)),
          width: widget.isRead ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black12 : AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card Header: Chapter Name & Hadith Number
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8E24AA).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.hadith.chapter,
                      style: GoogleFonts.rubik(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF8E24AA),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'الحديث #${widget.hadith.number}',
                    style: GoogleFonts.rubik(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, indent: 16, endIndent: 16, thickness: 0.6),

          // Narrator
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Text(
              widget.hadith.narrator,
              style: GoogleFonts.rubik(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.goldBonus : const Color(0xFF8A5A1A),
              ),
            ),
          ),

          // Hadith Text
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Text(
              widget.hadith.text,
              style: GoogleFonts.rubik(
                fontSize: 15.0 * widget.fontScale,
                height: 1.85,
                fontWeight: FontWeight.w500,
                color: widget.isRead
                    ? (isDark ? Colors.white70 : const Color(0xFF2E5945))
                    : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
              ),
              textAlign: TextAlign.justify,
            ),
          ),

          // Takhrij Tag
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.verified_rounded, color: AppColors.accent, size: 14),
                const SizedBox(width: 5),
                Text(
                  widget.hadith.takhrij,
                  style: GoogleFonts.rubik(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
          ),

          // Explanation Box (if expanded)
          if (_showExplanation) ...[
            Container(
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF13251D) : const Color(0xFFF7F3EA),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? Colors.white12 : const Color(0xFFE5DDD0),
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lightbulb_outline_rounded, color: AppColors.goldBonus, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        'الفوائد والدروس المستفادة:',
                        style: GoogleFonts.rubik(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.hadith.explanation,
                    style: GoogleFonts.rubik(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : const Color(0xFF4A6153),
                      height: 1.6,
                    ),
                    textAlign: TextAlign.justify,
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 8),

          // Bottom Actions
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Toggle Explanation
                InkWell(
                  onTap: () => setState(() => _showExplanation = !_showExplanation),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _showExplanation ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _showExplanation ? 'إخفاء الفوائد' : 'شرح الحديث والفوائد',
                          style: GoogleFonts.rubik(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Mark as Read Button
                ElevatedButton.icon(
                  onPressed: widget.onToggleRead,
                  icon: Icon(
                    widget.isRead ? Icons.check_circle_rounded : Icons.check_rounded,
                    size: 16,
                  ),
                  label: Text(
                    widget.isRead ? 'تمت القراءة' : 'تأكيد القراءة',
                    style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.isRead ? AppColors.primary : AppColors.primary.withValues(alpha: 0.12),
                    foregroundColor: widget.isRead ? Colors.white : AppColors.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
