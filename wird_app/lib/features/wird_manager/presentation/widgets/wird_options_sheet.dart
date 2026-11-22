import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/url_helper.dart';
import '../../../quran/presentation/screens/quran_screen.dart';
import '../../domain/entities/wird_entity.dart';
import '../cubit/wird_cubit.dart';
import '../screens/all_wirds_screen.dart';
import 'physical_mushaf_dialog.dart';

class WirdOptionsSheet extends StatelessWidget {
  final WirdEntity wird;

  const WirdOptionsSheet({super.key, required this.wird});

  static void show(BuildContext context, {required WirdEntity wird}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => WirdOptionsSheet(wird: wird),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.white;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF3ECE0);

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 30,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
          const SizedBox(height: 16),

          // Header: Icon + Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  wird.type == 'quran'
                      ? Icons.menu_book_rounded
                      : (wird.type == 'youtube' ? Icons.play_circle_fill_rounded : Icons.check_circle_rounded),
                  color: wird.type == 'youtube' ? const Color(0xFFE53935) : AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wird.title,
                      style: GoogleFonts.rubik(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      wird.type == 'quran'
                          ? 'المطلوب اليوم: من ص ${wird.todayStartPage} إلى ص ${wird.todayEndPage} (${wird.targetUnits} صفحات)'
                          : '${wird.targetUnits} ${wird.unitLabel}',
                      style: GoogleFonts.rubik(
                        fontSize: 12.5,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // IF QURAN WIRD: OFFER THE 2 CHOICES (App Mushaf vs My Physical Mushaf)
          if (wird.type == 'quran') ...[
            Text(
              'اختر وسيلة قراءة ورد اليوم:',
              style: GoogleFonts.rubik(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),

            // 1. IN-APP MUSHAF OPTION
            _buildOptionCard(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              icon: Icons.auto_stories_rounded,
              iconColor: AppColors.primary,
              title: 'مصحف التطبيق الإلكتروني',
              subtitle: 'صفحات المصحف، أحكام التجويد الملونة، استماع صوتي، وتتبع التقدم بدقة.',
              badge: 'تتبع ذكي',
              onTap: () {
                Navigator.pop(context); // Close sheet
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QuranScreen(
                      initialPage: wird.currentPage,
                      wirdId: wird.id,
                      targetUnits: wird.targetUnits,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // 2. PHYSICAL MUSHAF OPTION
            _buildOptionCard(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              icon: Icons.book_rounded,
              iconColor: const Color(0xFF2E7D32),
              title: 'مصحفي الورقي الخاص',
              subtitle: 'اقرأ من مصحفك الخاص في البيت أو المسجد، مع إقرار وإشهاد إتمام الورد اليومي.',
              badge: 'إقرار بالعهد',
              onTap: () {
                Navigator.pop(context); // Close sheet
                PhysicalMushafDialog.show(context, wird: wird);
              },
            ),
          ] else if (wird.type == 'youtube') ...[
            // YOUTUBE WIRD VIEW
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.link_rounded, color: Color(0xFFE53935)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          wird.mediaLink ?? 'لم يتم إدخال رابط يوتيوب',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(fontSize: 13, color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await UrlHelper.launchMediaUrl(context, wird.mediaLink);
                    },
                    icon: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22),
                    label: Text(
                      'فتح وتشغيل في يوتيوب',
                      style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () {
                      context.read<WirdCubit>().toggleComplete(wird.id);
                      Navigator.pop(context);
                    },
                    icon: Icon(
                      wird.isCompletedToday ? Icons.cancel_outlined : Icons.check_circle_rounded,
                      size: 20,
                    ),
                    label: Text(
                      wird.isCompletedToday ? 'إلغاء تحديد الورد' : 'تأكيد المشاهدة كمنجز اليوم',
                      style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: wird.isCompletedToday ? Colors.grey : AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (wird.type == 'sleep') ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bedtime_rounded, color: Color(0xFF3F51B5), size: 26),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'موعد النوم: ${wird.fixedTime ?? '22:00'} • الحظر يبدأ قبلها بـ ${wird.preAlarmMinutes} دقيقة',
                          style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'يحظر التطبيق جميع المشتتات وشبكات الفيديو طوال فترة النوم لضمان الاستيقاظ لصلاة الفجر بنشاط 🤲✨',
                    style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () {
                      context.read<WirdCubit>().toggleComplete(wird.id);
                      Navigator.pop(context);
                    },
                    icon: Icon(
                      wird.isCompletedToday ? Icons.cancel_outlined : Icons.check_circle_rounded,
                      size: 20,
                    ),
                    label: Text(
                      wird.isCompletedToday ? 'إلغاء تحديد ورد النوم لليوم' : 'تأكيد نوم صحي واستيقاظ مبكر بنجاح ✨',
                      style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: wird.isCompletedToday ? Colors.grey : const Color(0xFF3F51B5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // GENERIC WIRD TOGGLE
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.read<WirdCubit>().toggleComplete(wird.id);
                  Navigator.pop(context);
                },
                icon: Icon(
                  wird.isCompletedToday ? Icons.cancel_outlined : Icons.check_circle_rounded,
                  size: 20,
                ),
                label: Text(
                  wird.isCompletedToday ? 'إلغاء تحديد الورد لليوم' : 'تحديد الورد كمنجز اليوم بنجاح',
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: wird.isCompletedToday ? Colors.grey : AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],

          const Divider(height: 24),

          // Link to Settings / All Wirds Screen
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AllWirdsScreen()),
                );
              },
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: Text(
                'تعديل وتخصيص في إعدادات الأوراد ⚙️',
                style: GoogleFonts.rubik(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required bool isDark,
    required Color cardBg,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String badge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: iconColor.withValues(alpha: 0.25),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: iconColor.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.rubik(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: GoogleFonts.rubik(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: iconColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.rubik(
                      fontSize: 12,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
