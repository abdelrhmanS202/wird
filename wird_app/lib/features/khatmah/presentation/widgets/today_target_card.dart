import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../domain/entities/khatmah_entity.dart';

class TodayTargetCard extends StatelessWidget {
  final KhatmahEntity khatmah;
  final VoidCallback onReadInApp;
  final VoidCallback onLogExternal;

  const TodayTargetCard({
    super.key,
    required this.khatmah,
    required this.onReadInApp,
    required this.onLogExternal,
  });

  String _getQuantityVolume(int pages) {
    if (pages <= 3) return 'ربع حزب';
    if (pages <= 6) return 'نصف حزب';
    if (pages <= 11) return 'حزب كامل';
    if (pages <= 21) return 'جزء كامل';
    final ajza = (pages / 20).toStringAsFixed(1);
    return '$ajza أجزاء';
  }

  int get _estimatedMinutes => (khatmah.dailyTargetPages * 1.2).ceil().clamp(2, 240);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;

    final startSurah = QuranDataSource.getSurahForPage(khatmah.todayStartPage);
    final endSurah = QuranDataSource.getSurahForPage(khatmah.todayEndPage);
    final startJuz = QuranDataSource.getJuzForPage(khatmah.todayStartPage);
    final startHizb = ((khatmah.todayStartPage - 1) ~/ 10 + 1).clamp(1, 60);

    final surahRangeText = (startSurah.number == endSurah.number)
        ? 'سورة ${startSurah.name}'
        : 'من سورة ${startSurah.name} إلى سورة ${endSurah.name}';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.25)
                : AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.auto_stories_rounded,
                        color: AppColors.accent,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'ورد اليوم المستهدف',
                        style: GoogleFonts.rubik(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bookmark_outline_rounded, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      '${khatmah.dailyTargetPages} ص (${_getQuantityVolume(khatmah.dailyTargetPages)})',
                      style: GoogleFonts.rubik(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 2. The Centerpiece: "من صفحة X" -> "إلى صفحة Y" with Surah tags
          Row(
            children: [
              // Start Page Card
              Expanded(
                child: _buildPageBox(
                  context,
                  label: 'من صفحة',
                  pageNumber: khatmah.todayStartPage,
                  surahName: 'سورة ${startSurah.name}',
                  isDark: isDark,
                ),
              ),

              // Connecting Tonal Arrow
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${khatmah.dailyTargetPages} ص',
                      style: GoogleFonts.rubik(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ),

              // End Page Card
              Expanded(
                child: _buildPageBox(
                  context,
                  label: 'إلى صفحة',
                  pageNumber: khatmah.todayEndPage,
                  surahName: 'سورة ${endSurah.name}',
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3. Rich Contextual Information Chips
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF162B21) : const Color(0xFFF7EFE0),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        icon: Icons.menu_book_rounded,
                        label: 'السور المشمولة',
                        value: surahRangeText,
                        isDark: isDark,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 24,
                      color: isDark ? Colors.white12 : Colors.black12,
                    ),
                    Expanded(
                      child: _buildInfoItem(
                        icon: Icons.tag_rounded,
                        label: 'الموضع في المصحف',
                        value: 'الجزء $startJuz - الحزب $startHizb',
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, indent: 8, endIndent: 8),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        icon: Icons.timer_outlined,
                        label: 'الوقت المقدر للقراءة',
                        value: 'حوالي $_estimatedMinutes دقيقة بتأنٍ وترتيل',
                        isDark: isDark,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 24,
                      color: isDark ? Colors.white12 : Colors.black12,
                    ),
                    Expanded(
                      child: _buildInfoItem(
                        icon: Icons.flag_outlined,
                        label: 'المتبقي للختم',
                        value: '${khatmah.remainingPages} صفحة',
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 4. Action Buttons (Pure Filled Tonal, NO OUTLINES)
          Row(
            children: [
              // In-App Quran Reader Button
              Expanded(
                flex: 3,
                child: ElevatedButton.icon(
                  onPressed: onReadInApp,
                  icon: const Icon(Icons.auto_stories_rounded, size: 19),
                  label: Text(
                    'اقرأ في المصحف الآن',
                    style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Physical Mushaf & Oath Button
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: onLogExternal,
                  icon: const Icon(Icons.verified_rounded, size: 17, color: AppColors.primary),
                  label: Text(
                    'مصحفي والتوثيق',
                    style: GoogleFonts.rubik(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark
                        ? const Color(0xFF1E382B)
                        : const Color(0xFFE8F3EB),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPageBox(
    BuildContext context, {
    required String label,
    required int pageNumber,
    required String surahName,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF162B21) : const Color(0xFFF7EFE0),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: GoogleFonts.rubik(
              fontSize: 11.5,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$pageNumber',
            style: GoogleFonts.rubik(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.accent : AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            surahName,
            style: GoogleFonts.rubik(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: AppColors.primary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.rubik(
                    fontSize: 10.5,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.rubik(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
