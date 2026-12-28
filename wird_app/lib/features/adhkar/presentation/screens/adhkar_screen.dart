import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../data/models/dhikr_model.dart';
import '../cubit/adhkar_cubit.dart';
import '../cubit/adhkar_state.dart';
import '../controllers/adhkar_audio_controller.dart';
import '../widgets/adhkar_audio_player_sheet.dart';

class AdhkarScreen extends StatelessWidget {
  final String initialCategory; // 'sabah' or 'masaa'
  final int? linkedWirdId;

  const AdhkarScreen({
    super.key,
    this.initialCategory = 'sabah',
    this.linkedWirdId,
  });

  static Route route({String initialCategory = 'sabah', int? linkedWirdId}) {
    return MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) => AdhkarCubit()..loadCategory(initialCategory),
        child: AdhkarScreen(
          initialCategory: initialCategory,
          linkedWirdId: linkedWirdId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool hasProvider = false;
    try {
      context.read<AdhkarCubit>();
      hasProvider = true;
    } catch (_) {
      hasProvider = false;
    }

    if (!hasProvider) {
      return BlocProvider(
        create: (_) => AdhkarCubit()..loadCategory(initialCategory),
        child: _AdhkarScreenContent(
          initialCategory: initialCategory,
          linkedWirdId: linkedWirdId,
        ),
      );
    }

    return _AdhkarScreenContent(
      initialCategory: initialCategory,
      linkedWirdId: linkedWirdId,
    );
  }
}

class _AdhkarScreenContent extends StatefulWidget {
  final String initialCategory;
  final int? linkedWirdId;

  const _AdhkarScreenContent({
    required this.initialCategory,
    this.linkedWirdId,
  });

  @override
  State<_AdhkarScreenContent> createState() => _AdhkarScreenContentState();
}

class _AdhkarScreenContentState extends State<_AdhkarScreenContent> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final cubit = context.read<AdhkarCubit>();
        debugPrint('🔔 [AdhkarScreen] فتح الشاشة للقسم: ${widget.initialCategory}');
        if (cubit.state is! AdhkarLoaded ||
            (cubit.state as AdhkarLoaded).activeCategory != widget.initialCategory ||
            (cubit.state as AdhkarLoaded).items.isEmpty) {
          cubit.loadCategory(widget.initialCategory);
        }
      }
    });
  }

  String _getCategoryTitle(String cat) {
    switch (cat) {
      case 'sabah':
        return 'أذكار الصباح ☀️';
      case 'masaa':
        return 'أذكار المساء 🌙';
      case 'sleep':
        return 'أذكار النوم والسكينة 🛌';
      case 'after_prayer':
        return 'أذكار بعد الصلاة 🕌';
      case 'masjid':
        return 'أذكار المسجد 🏛️';
      case 'waking_up':
        return 'أذكار الاستيقاظ 🌅';
      case 'quranic_dua':
        return 'أدعية قرآنية 📖';
      case 'prophetic_dua':
        return 'أدعية نبوية مأثورة 🤲';
      case 'ruqyah':
        return 'الرقية الشرعية 🛡️';
      case 'travel':
        return 'دعاء السفر ✈️';
      default:
        return 'الأذكار المأثورة 📿';
    }
  }

  String _getCategoryDisplayName(String cat) {
    switch (cat) {
      case 'sabah':
        return 'أذكار الصباح';
      case 'masaa':
        return 'أذكار المساء';
      case 'sleep':
        return 'أذكار النوم والسكينة';
      case 'after_prayer':
        return 'أذكار بعد الصلاة';
      case 'masjid':
        return 'أذكار المسجد';
      case 'waking_up':
        return 'أذكار الاستيقاظ';
      case 'quranic_dua':
        return 'الأدعية القرآنية';
      case 'prophetic_dua':
        return 'الأدعية النبوية';
      case 'ruqyah':
        return 'الرقية الشرعية';
      case 'travel':
        return 'دعاء السفر';
      default:
        return 'الأذكار';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<AdhkarCubit, AdhkarState>(
      listener: (context, state) {
        if (state is AdhkarLoaded && state.justCompletedAll) {
          // If linked to a wird, mark it completed idempotently (never un-complete)
          if (widget.linkedWirdId != null) {
            context.read<WirdCubit>().markCompletedToday(widget.linkedWirdId!);
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: Colors.white, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'مبارك! أتممت جميع ${_getCategoryDisplayName(state.activeCategory)} وحُفظت بحفظ الله ✨',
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
      },
      builder: (context, state) {
        if (state is AdhkarLoading) {
          return Scaffold(
            appBar: AppBar(
              title: Text(_getCategoryTitle(widget.initialCategory), style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
            ),
            body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          );
        }

        if (state is AdhkarError) {
          return Scaffold(
            appBar: AppBar(title: const Text('خطأ')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 48),
                  const SizedBox(height: 12),
                  Text(state.message, style: GoogleFonts.rubik()),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<AdhkarCubit>().loadCategory(widget.initialCategory),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          );
        }

        final loaded = state as AdhkarLoaded;
        final isSabah = loaded.activeCategory == 'sabah';
        final isMasaa = loaded.activeCategory == 'masaa';
        final isMorningOrEvening = isSabah || isMasaa;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _getCategoryTitle(loaded.activeCategory),
              style: GoogleFonts.rubik(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            actions: [
              // Sheikh Audio Player Button
              if (isMorningOrEvening)
                ListenableBuilder(
                  listenable: AdhkarAudioController.instance,
                  builder: (context, _) {
                    final isPlaying = AdhkarAudioController.instance.isPlaying;
                    return IconButton(
                      tooltip: isPlaying ? 'الصوت يعمل في الخلفية - اضغط للتحكم' : 'الاستماع بأصوات الشيوخ',
                      icon: isPlaying
                          ? Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.graphic_eq_rounded, color: AppColors.primary, size: 22),
                            )
                          : const Icon(Icons.headphones_rounded, color: AppColors.primary, size: 24),
                      onPressed: () {
                        AdhkarAudioPlayerSheet.show(
                          context,
                          category: loaded.activeCategory,
                          categoryDisplayName: _getCategoryDisplayName(loaded.activeCategory),
                        );
                      },
                    );
                  },
                ),
              // Font Size Decrease
              IconButton(
                tooltip: 'تصغير الخط',
                icon: const Icon(Icons.text_decrease_rounded, size: 20),
                onPressed: () => context.read<AdhkarCubit>().adjustFontScale(-0.1),
              ),
              // Font Size Increase
              IconButton(
                tooltip: 'تكبير الخط',
                icon: const Icon(Icons.text_increase_rounded, size: 20),
                onPressed: () => context.read<AdhkarCubit>().adjustFontScale(0.1),
              ),
              // Reset Menu
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (val) {
                  if (val == 'reset') {
                    _showResetConfirmDialog(context);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'reset',
                    child: Row(
                      children: [
                        const Icon(Icons.restart_alt_rounded, color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        Text('إعادة تصفير عدادات اليوم', style: GoogleFonts.rubik(fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              const SizedBox(height: 8),

              // Segmented Category Switcher (only for Sabah / Masaa)
              if (isMorningOrEvening) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF13251D) : const Color(0xFFF0EBE1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.white10 : const Color(0xFFE2D9C8),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Sabah Tab
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              if (!isSabah) {
                                context.read<AdhkarCubit>().switchCategory('sabah');
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSabah ? AppColors.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: isSabah
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primary.withValues(alpha: 0.25),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.wb_sunny_rounded,
                                    size: 16,
                                    color: isSabah ? const Color(0xFFFFD54F) : Colors.grey,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'أذكار الصباح',
                                    style: GoogleFonts.rubik(
                                      fontSize: 13,
                                      fontWeight: isSabah ? FontWeight.bold : FontWeight.w600,
                                      color: isSabah ? Colors.white : (isDark ? Colors.white60 : AppColors.textSecondaryLight),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Masaa Tab
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              if (isSabah) {
                                context.read<AdhkarCubit>().switchCategory('masaa');
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: !isSabah ? AppColors.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: !isSabah
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primary.withValues(alpha: 0.25),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.nightlight_round,
                                    size: 16,
                                    color: !isSabah ? const Color(0xFFFFD54F) : Colors.grey,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'أذكار المساء',
                                    style: GoogleFonts.rubik(
                                      fontSize: 13,
                                      fontWeight: !isSabah ? FontWeight.bold : FontWeight.w600,
                                      color: !isSabah ? Colors.white : (isDark ? Colors.white60 : AppColors.textSecondaryLight),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Progress Bar & Stats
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
                                loaded.isAllCompleted ? Icons.verified_rounded : Icons.pie_chart_rounded,
                                color: loaded.isAllCompleted ? AppColors.accent : AppColors.primary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                loaded.isAllCompleted
                                    ? 'تم إكمال جميع الأذكار بحمد الله'
                                    : 'إنجاز ${_getCategoryDisplayName(loaded.activeCategory)}',
                                style: GoogleFonts.rubik(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${loaded.completedItems} / ${loaded.totalItems} ذكراً',
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: loaded.isAllCompleted ? AppColors.accent : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: loaded.progressPercentage,
                          minHeight: 6,
                          backgroundColor: isDark ? Colors.white12 : const Color(0xFFEBE3D5),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            loaded.isAllCompleted ? AppColors.accent : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Adhkar List View
              Expanded(
                child: loaded.items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.auto_stories_rounded, color: AppColors.primary, size: 54),
                              const SizedBox(height: 16),
                              Text(
                                'جاري تجهيز الأذكار...',
                                style: GoogleFonts.rubik(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'إذا لم تظهر الأذكار، انقر أدناه لإعادة التحميل الفوري',
                                style: GoogleFonts.rubik(fontSize: 12.5, color: Colors.grey),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: () => context.read<AdhkarCubit>().loadCategory(loaded.activeCategory),
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('إعادة تحميل الأذكار'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                        physics: const BouncingScrollPhysics(),
                        itemCount: loaded.items.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final item = loaded.items[index];
                          final remaining = loaded.remainingCounts[item.id] ?? item.count;
                          final isItemDone = remaining <= 0;

                          return _DhikrCard(
                            item: item,
                            remaining: remaining,
                            isCompleted: isItemDone,
                            fontScale: loaded.fontScale,
                            onTapDecrement: () => context.read<AdhkarCubit>().decrementDhikr(item.id),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showResetConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('إعادة تصفير العدادات', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Text(
          'هل تريد تصفير عدادات الأذكار لهذا اليوم للبدء من جديد؟',
          style: GoogleFonts.rubik(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.rubik(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AdhkarCubit>().resetCategory();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text('تأكيد', style: GoogleFonts.rubik(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class _DhikrCard extends StatefulWidget {
  final DhikrItem item;
  final int remaining;
  final bool isCompleted;
  final double fontScale;
  final VoidCallback onTapDecrement;

  const _DhikrCard({
    required this.item,
    required this.remaining,
    required this.isCompleted,
    required this.fontScale,
    required this.onTapDecrement,
  });

  @override
  State<_DhikrCard> createState() => _DhikrCardState();
}

class _DhikrCardState extends State<_DhikrCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: widget.isCompleted
            ? (isDark ? const Color(0xFF10241A) : const Color(0xFFF1F8F0))
            : (isDark ? AppColors.surfaceDark : AppColors.white),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.isCompleted
              ? AppColors.primary.withValues(alpha: 0.35)
              : (isDark ? Colors.white10 : const Color(0xFFE2D9C8)),
          width: widget.isCompleted ? 1.5 : 1.0,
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
          // Card Header: Title + Target Badge + Expand Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: widget.isCompleted ? 0.2 : 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.isCompleted ? Icons.check_circle_rounded : Icons.auto_awesome_rounded,
                          color: widget.isCompleted ? AppColors.primary : AppColors.goldBonus,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.item.title,
                          style: GoogleFonts.rubik(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: widget.isCompleted
                        ? AppColors.primary.withValues(alpha: 0.15)
                        : AppColors.goldBonus.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'التكرار: ${widget.item.count} مرات',
                    style: GoogleFonts.rubik(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: widget.isCompleted ? AppColors.primary : AppColors.goldBonus,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, indent: 16, endIndent: 16, thickness: 0.6),

          // Dhikr Text Body
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Text(
              widget.item.text,
              style: GoogleFonts.rubik(
                fontSize: 15.0 * widget.fontScale,
                height: 1.85,
                fontWeight: FontWeight.w500,
                color: widget.isCompleted
                    ? (isDark ? Colors.white70 : const Color(0xFF2E5945))
                    : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
              ),
              textAlign: TextAlign.justify,
            ),
          ),

          // Expandable: Fadl & Explanation & Source
          if (_isExpanded) ...[
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
                  if (widget.item.fadl.isNotEmpty) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.star_rounded, color: AppColors.goldBonus, size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'فضل الذكر: ${widget.item.fadl}',
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              color: isDark ? Colors.white70 : const Color(0xFF4A6153),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (widget.item.explanation.isNotEmpty) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.menu_book_rounded, color: AppColors.primary, size: 15),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'شرح معانيه: ${widget.item.explanation}',
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              color: isDark ? Colors.white70 : const Color(0xFF4A6153),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: AppColors.accent, size: 15),
                      const SizedBox(width: 6),
                      Text(
                        'التخريج: ${widget.item.source}',
                        style: GoogleFonts.rubik(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          // Bottom Bar: Expand Toggle & Large Interactive Tap Counter Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Toggle explanation button
                InkWell(
                  onTap: () => setState(() => _isExpanded = !_isExpanded),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _isExpanded ? 'إخفاء الفضل والشرح' : 'فضل الذكر ومعانيه',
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

                // Large Interactive Counter Button (The Tactile Sebha)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.isCompleted ? null : widget.onTapDecrement,
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: widget.isCompleted
                            ? AppColors.primary
                            : AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: widget.isCompleted ? AppColors.primary : AppColors.primary.withValues(alpha: 0.3),
                          width: 1.2,
                        ),
                        boxShadow: widget.isCompleted
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.isCompleted ? Icons.check_rounded : Icons.touch_app_rounded,
                            size: 18,
                            color: widget.isCompleted ? Colors.white : AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.isCompleted ? 'تم الإنجاز' : '${widget.remaining}',
                            style: GoogleFonts.rubik(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: widget.isCompleted ? Colors.white : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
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
