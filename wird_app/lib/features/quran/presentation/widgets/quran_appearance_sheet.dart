import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../utils/tajweed_engine.dart';

class QuranAppearanceSheet extends StatelessWidget {
  final bool isTajweedEnabled;
  final bool isMutashabihatEnabled;
  final double fontSize;
  final double lineSpacing;
  final Axis scrollDirection;
  final ValueChanged<bool> onTajweedChanged;
  final ValueChanged<bool>? onMutashabihatChanged;
  final ValueChanged<double> onFontSizeChanged;
  final ValueChanged<double> onLineSpacingChanged;
  final ValueChanged<Axis> onScrollDirectionChanged;

  const QuranAppearanceSheet({
    super.key,
    required this.isTajweedEnabled,
    this.isMutashabihatEnabled = false,
    required this.fontSize,
    required this.lineSpacing,
    this.scrollDirection = Axis.horizontal,
    required this.onTajweedChanged,
    this.onMutashabihatChanged,
    required this.onFontSizeChanged,
    required this.onLineSpacingChanged,
    required this.onScrollDirectionChanged,
  });

  static void show(
    BuildContext context, {
    required bool isTajweedEnabled,
    bool isMutashabihatEnabled = false,
    required double fontSize,
    required double lineSpacing,
    Axis scrollDirection = Axis.horizontal,
    required ValueChanged<bool> onTajweedChanged,
    ValueChanged<bool>? onMutashabihatChanged,
    required ValueChanged<double> onFontSizeChanged,
    required ValueChanged<double> onLineSpacingChanged,
    required ValueChanged<Axis> onScrollDirectionChanged,
  }) {
    bool currentTajweed = isTajweedEnabled;
    bool currentMutashabihat = isMutashabihatEnabled;
    double currentFontSize = fontSize;
    double currentLineSpacing = lineSpacing;
    Axis currentDirection = scrollDirection;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return QuranAppearanceSheet(
            isTajweedEnabled: currentTajweed,
            isMutashabihatEnabled: currentMutashabihat,
            fontSize: currentFontSize,
            lineSpacing: currentLineSpacing,
            scrollDirection: currentDirection,
            onTajweedChanged: (val) {
              currentTajweed = val;
              onTajweedChanged(val);
              setModalState(() {});
            },
            onMutashabihatChanged: onMutashabihatChanged == null
                ? null
                : (val) {
                    currentMutashabihat = val;
                    onMutashabihatChanged(val);
                    setModalState(() {});
                  },
            onFontSizeChanged: (val) {
              currentFontSize = val;
              onFontSizeChanged(val);
              setModalState(() {});
            },
            onLineSpacingChanged: (val) {
              currentLineSpacing = val;
              onLineSpacingChanged(val);
              setModalState(() {});
            },
            onScrollDirectionChanged: (val) {
              currentDirection = val;
              onScrollDirectionChanged(val);
              setModalState(() {});
            },
          );
        },
      ),
    );
  }

  static void showTajweedGuide(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 25,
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
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'معنى كل لون في الترتيل',
                textAlign: TextAlign.center,
                style: GoogleFonts.rubik(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'يُبرز نظام الألوان في التجويد في الترتيل المد (الإطالة)، والغنة، والقلقلة، والتفخيم، والحروف الصامتة.',
                textAlign: TextAlign.center,
                style: GoogleFonts.rubik(
                  fontSize: 12.5,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 16),

              // Rules List
              Expanded(
                child: ListView.separated(
                  itemCount: TajweedEngine.tarteelRules.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final rule = TajweedEngine.tarteelRules[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            margin: const EdgeInsets.only(top: 5, left: 10),
                            decoration: BoxDecoration(
                              color: rule.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: rule.title,
                                        style: GoogleFonts.rubik(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: rule.color,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' — ${rule.category}',
                                        style: GoogleFonts.rubik(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  rule.description,
                                  style: GoogleFonts.rubik(
                                    fontSize: 12,
                                    height: 1.5,
                                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: rule.color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'مثال: ${rule.example}',
                                    style: GoogleFonts.amiri(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: rule.color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text('فهمت ذلك', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 32),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 25,
            offset: const Offset(0, -8),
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

          // Title
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.tune_rounded, color: AppColors.accent, size: 22),
              const SizedBox(width: 8),
              Text(
                'إعدادات المصحف والتصفح',
                style: GoogleFonts.rubik(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Live Quran Text Preview Box (معاينة حية فورية للخط والتباعد)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0D1912) : const Color(0xFFFDF7EC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.18),
                width: 1.2,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.remove_red_eye_rounded, size: 15, color: AppColors.accent),
                        const SizedBox(width: 6),
                        Text(
                          'معاينة حية للمصحف',
                          style: GoogleFonts.rubik(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${fontSize.toInt()} نقطة • ${lineSpacing == 2.2 ? 'متوسط' : (lineSpacing > 2.2 ? 'مريح' : 'مدمج')}',
                      style: GoogleFonts.rubik(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ\n',
                        style: GoogleFonts.amiri(
                          fontSize: (fontSize * 0.95).clamp(16.0, 34.0),
                          fontWeight: FontWeight.bold,
                          height: lineSpacing,
                          color: isDark ? const Color(0xFFE2D6C0) : const Color(0xFF1B3D2F),
                        ),
                      ),
                      TextSpan(
                        text: 'إِنَّآ أَنزَلْنَٰهُ فِى لَيْلَةِ ٱلْقَدْرِ ۝ وَمَآ أَدْرَىٰكَ مَا لَيْلَةُ ٱلْقَدْرِ ۝',
                        style: GoogleFonts.amiri(
                          fontSize: fontSize,
                          height: lineSpacing,
                          color: isDark ? AppColors.textPrimaryDark : const Color(0xFF0E2F20),
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Section: اتجاه التصفح والسكرول (Scroll Direction: Horizontal vs Vertical)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'اتجاه تصفح الصفحات',
                      style: GoogleFonts.rubik(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    ),
                    Text(
                      scrollDirection == Axis.horizontal ? 'يمين ويسار (أفقي)' : 'سكرول لتحت (رأسي)',
                      style: GoogleFonts.rubik(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    // Horizontal option (يمين وشمال)
                    Expanded(
                      child: InkWell(
                        onTap: () => onScrollDirectionChanged(Axis.horizontal),
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          decoration: BoxDecoration(
                            color: scrollDirection == Axis.horizontal
                                ? AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: scrollDirection == Axis.horizontal
                                  ? AppColors.primary
                                  : Colors.grey.withValues(alpha: 0.25),
                              width: scrollDirection == Axis.horizontal ? 1.8 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.swap_horiz_rounded,
                                size: 20,
                                color: scrollDirection == Axis.horizontal ? AppColors.primary : Colors.grey,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'يمين وشمال',
                                style: GoogleFonts.rubik(
                                  fontSize: 12.5,
                                  fontWeight: scrollDirection == Axis.horizontal ? FontWeight.bold : FontWeight.normal,
                                  color: scrollDirection == Axis.horizontal
                                      ? (isDark ? Colors.white : AppColors.primary)
                                      : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Vertical option (سكرول لتحت)
                    Expanded(
                      child: InkWell(
                        onTap: () => onScrollDirectionChanged(Axis.vertical),
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          decoration: BoxDecoration(
                            color: scrollDirection == Axis.vertical
                                ? AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: scrollDirection == Axis.vertical
                                  ? AppColors.primary
                                  : Colors.grey.withValues(alpha: 0.25),
                              width: scrollDirection == Axis.vertical ? 1.8 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.swap_vert_rounded,
                                size: 20,
                                color: scrollDirection == Axis.vertical ? AppColors.primary : Colors.grey,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'سكرول لتحت',
                                style: GoogleFonts.rubik(
                                  fontSize: 12.5,
                                  fontWeight: scrollDirection == Axis.vertical ? FontWeight.bold : FontWeight.normal,
                                  color: scrollDirection == Axis.vertical
                                      ? (isDark ? Colors.white : AppColors.primary)
                                      : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Section 1: العلامات (Markers & Tajweed)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'العلامات وأحكام التجويد',
                  style: GoogleFonts.rubik(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          'إظهار ألوان التجويد',
                          style: GoogleFonts.rubik(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                          ),
                        ),
                        const SizedBox(width: 6),
                        // ℹ️ info icon requested by user
                        IconButton(
                          icon: const Icon(Icons.info_outline_rounded, color: AppColors.accent, size: 22),
                          tooltip: 'دليل ألوان التجويد في ترتيل',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => showTajweedGuide(context),
                        ),
                      ],
                    ),
                    Switch(
                      value: isTajweedEnabled,
                      activeTrackColor: AppColors.accent,
                      activeThumbColor: AppColors.white,
                      onChanged: onTajweedChanged,
                    ),
                  ],
                ),
                if (onMutashabihatChanged != null) ...[
                  const Divider(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: Color(0xFFD4AF37), size: 18),
                          const SizedBox(width: 6),
                          Text(
                            'المتشابهات في السور (باللون الذهبي)',
                            style: GoogleFonts.rubik(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                          ),
                        ],
                      ),
                      Switch(
                        value: isMutashabihatEnabled,
                        activeTrackColor: const Color(0xFFC5961B),
                        activeThumbColor: AppColors.white,
                        onChanged: onMutashabihatChanged,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Section 2: حجم الخط (Font Size Slider)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'حجم خط المصحف',
                      style: GoogleFonts.rubik(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    ),
                    Text(
                      '${fontSize.toInt()} نقطة',
                      style: GoogleFonts.rubik(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AppColors.accent,
                    thumbColor: AppColors.primary,
                    overlayColor: AppColors.accent.withValues(alpha: 0.2),
                  ),
                  child: Slider(
                    value: fontSize.clamp(16.0, 36.0),
                    min: 16.0,
                    max: 36.0,
                    divisions: 20,
                    onChanged: onFontSizeChanged,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Section 3: تباعد الأسطر (Line Spacing Slider)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'تباعد أسطر المصحف (فراغات ترتيل)',
                        style: GoogleFonts.rubik(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      lineSpacing == 2.2 ? 'متوسط' : (lineSpacing > 2.2 ? 'واسع ومريح' : 'مدمج'),
                      style: GoogleFonts.rubik(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AppColors.accent,
                    thumbColor: AppColors.primary,
                    overlayColor: AppColors.accent.withValues(alpha: 0.2),
                  ),
                  child: Slider(
                    value: lineSpacing.clamp(1.6, 3.0),
                    min: 1.6,
                    max: 3.0,
                    divisions: 14,
                    onChanged: onLineSpacingChanged,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Done button
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text('حفظ التفضيلات', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
