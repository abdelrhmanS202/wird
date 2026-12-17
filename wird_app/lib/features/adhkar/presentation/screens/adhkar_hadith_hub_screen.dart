import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import 'adhkar_screen.dart';
import '../../../hadith/presentation/screens/hadith_reader_screen.dart';
import '../../../hadith/presentation/screens/hadith_treasures_screen.dart';

class AdhkarHadithHubScreen extends StatefulWidget {
  final int initialTabIndex; // 0 for Adhkar, 1 for Hadith

  const AdhkarHadithHubScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<AdhkarHadithHubScreen> createState() => _AdhkarHadithHubScreenState();
}

class _AdhkarHadithHubScreenState extends State<AdhkarHadithHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<AdhkarCategoryInfo> _categories = const [
    AdhkarCategoryInfo(
      id: 'sabah',
      title: 'أذكار الصباح',
      subtitle: 'حرز الصباح ونور اليوم',
      icon: Icons.wb_sunny_rounded,
      color: Color(0xFFD97706),
      itemCount: '26 ذكراً',
      gradient: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
      darkGradient: [Color(0xFF291E0B), Color(0xFF45300B)],
    ),
    AdhkarCategoryInfo(
      id: 'masaa',
      title: 'أذكار المساء',
      subtitle: 'سكينة المساء وحفظ الليل',
      icon: Icons.nightlight_round,
      color: Color(0xFF4338CA),
      itemCount: '25 ذكراً',
      gradient: [Color(0xFFE0E7FF), Color(0xFFC7D2FE)],
      darkGradient: [Color(0xFF13183A), Color(0xFF22295E)],
    ),
    AdhkarCategoryInfo(
      id: 'sleep',
      title: 'أذكار النوم',
      subtitle: 'السكينة والمنجيات قبل النوم',
      icon: Icons.bedtime_rounded,
      color: Color(0xFF1E3A8A),
      itemCount: '7 أذكار',
      gradient: [Color(0xFFDBEAFE), Color(0xFFBFDBFE)],
      darkGradient: [Color(0xFF0F172A), Color(0xFF1E293B)],
    ),
    AdhkarCategoryInfo(
      id: 'after_prayer',
      title: 'أذكار بعد الصلاة',
      subtitle: 'عقب الصلوات المكتوبة',
      icon: Icons.mosque_rounded,
      color: Color(0xFF059669),
      itemCount: '6 أذكار',
      gradient: [Color(0xFFD1FAE5), Color(0xFFA7F3D0)],
      darkGradient: [Color(0xFF062319), Color(0xFF0A3B2B)],
    ),
    AdhkarCategoryInfo(
      id: 'masjid',
      title: 'أذكار المسجد',
      subtitle: 'الذهاب، الدخول، والخروج',
      icon: Icons.door_sliding_rounded,
      color: Color(0xFF0D9488),
      itemCount: '5 أذكار',
      gradient: [Color(0xFFCCFBF1), Color(0xFF99F6E4)],
      darkGradient: [Color(0xFF04201D), Color(0xFF0A3833)],
    ),
    AdhkarCategoryInfo(
      id: 'waking_up',
      title: 'أذكار الاستيقاظ',
      subtitle: 'حمد النشور وبداية اليوم',
      icon: Icons.wb_twilight_rounded,
      color: Color(0xFFEA580C),
      itemCount: '3 أذكار',
      gradient: [Color(0xFFFFEDD5), Color(0xFFFED7AA)],
      darkGradient: [Color(0xFF2E1305), Color(0xFF4C1D07)],
    ),
    AdhkarCategoryInfo(
      id: 'quranic_dua',
      title: 'أدعية قرآنية',
      subtitle: 'أدعية الأنبياء في التنزيل',
      icon: Icons.menu_book_rounded,
      color: Color(0xFF15803D),
      itemCount: '7 أدعية',
      gradient: [Color(0xFFDCFCE7), Color(0xFFBBF7D0)],
      darkGradient: [Color(0xFF0A2612), Color(0xFF123E1E)],
    ),
    AdhkarCategoryInfo(
      id: 'prophetic_dua',
      title: 'أدعية مأثورة',
      subtitle: 'جوامع الكلم من هدي النبي ﷺ',
      icon: Icons.favorite_rounded,
      color: Color(0xFFBE123C),
      itemCount: '6 أدعية',
      gradient: [Color(0xFFFFE4E6), Color(0xFFFECDD3)],
      darkGradient: [Color(0xFF330713), Color(0xFF500B1E)],
    ),
    AdhkarCategoryInfo(
      id: 'ruqyah',
      title: 'رقية شرعية',
      subtitle: 'الحفظ والتحصين والشفاء',
      icon: Icons.shield_rounded,
      color: Color(0xFF0284C7),
      itemCount: '8 رقى وأدعية',
      gradient: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
      darkGradient: [Color(0xFF052136), Color(0xFF0B3658)],
    ),
    AdhkarCategoryInfo(
      id: 'travel',
      title: 'دعاء السفر',
      subtitle: 'حفظ الطريق والمعونة بالترحال',
      icon: Icons.flight_takeoff_rounded,
      color: Color(0xFF0369A1),
      itemCount: '4 أدعية',
      gradient: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
      darkGradient: [Color(0xFF08273F), Color(0xFF0E3D63)],
    ),
  ];

  final List<HadithTopicInfo> _hadithTopics = const [
    HadithTopicInfo(
      id: 'relief',
      title: 'تفريج الكروب وتيسير الرزق',
      subtitle: 'الاستغفار، تفريج الكرب، وسعة الرزق والبركة',
      icon: Icons.volunteer_activism_rounded,
      color: Color(0xFF0284C7),
      badge: '٤ أحاديث',
    ),
    HadithTopicInfo(
      id: 'morals',
      title: 'مكارم الأخلاق وحسن المعاملة',
      subtitle: 'التبسم، كظم الغيظ، وحسن الخلق والرفق',
      icon: Icons.sentiment_very_satisfied_rounded,
      color: Color(0xFF10B981),
      badge: '٤ أحاديث',
    ),
    HadithTopicInfo(
      id: 'parents',
      title: 'بر الوالدين وصلة الأرحام',
      subtitle: 'رضا الوالدين، برهما، وإكرام الأقارب',
      icon: Icons.family_restroom_rounded,
      color: Color(0xFFF59E0B),
      badge: '٤ أحاديث',
    ),
    HadithTopicInfo(
      id: 'repentance',
      title: 'التوبة الصادقة ومحو الذنوب',
      subtitle: 'سعة مغفرة الله، الاستغفار، وبداية صفحة جديدة',
      icon: Icons.water_drop_rounded,
      color: Color(0xFF8B5CF6),
      badge: '٤ أحاديث',
    ),
    HadithTopicInfo(
      id: 'patience',
      title: 'الصبر واليقين عند الابتلاء',
      subtitle: 'أجر الصابرين، الرضا بالقضاء، ورفع الدرجات',
      icon: Icons.anchor_rounded,
      color: Color(0xFFEC4899),
      badge: '٤ أحاديث',
    ),
    HadithTopicInfo(
      id: 'worship',
      title: 'فضل الصلاة والذكر والعبادة',
      subtitle: 'الصلاة في وقتها، صلاة الجماعة، وكنوز الذكر',
      icon: Icons.mosque_rounded,
      color: Color(0xFF059669),
      badge: '٤ أحاديث',
    ),
    HadithTopicInfo(
      id: 'work',
      title: 'الأمانة والبركة في العمل والكسب',
      subtitle: 'الكسب الحلال، إتقان العمل، والصدق في التجارة',
      icon: Icons.handshake_rounded,
      color: Color(0xFFD97706),
      badge: '٣ أحاديث',
    ),
    HadithTopicInfo(
      id: 'brotherhood',
      title: 'المحبة والأخوة وسلامة الصدر',
      subtitle: 'إفشاء السلام، نصرة المسلم، وتطهير القلب من الغل',
      icon: Icons.favorite_rounded,
      color: Color(0xFFE11D48),
      badge: '٣ أحاديث',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.surfaceDark : const Color(0xFFFBF8F2);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(
          'الأذكار والأحاديث',
          style: GoogleFonts.rubik(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Container(
              height: 44,
              padding: const EdgeInsets.all(3.5),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF13251D) : const Color(0xFFEDE6DA),
                borderRadius: BorderRadius.circular(16),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                labelStyle: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 14),
                unselectedLabelStyle: GoogleFonts.rubik(fontWeight: FontWeight.w600, fontSize: 14),
                tabs: const [
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.auto_awesome_rounded, size: 17),
                        SizedBox(width: 8),
                        Text('الأذكار والأدعية'),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.format_quote_rounded, size: 17),
                        SizedBox(width: 8),
                        Text('الأحاديث النبوية'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ----------------------------------------------------
          // TAB 1: الأذكار والأدعية
          // ----------------------------------------------------
          _buildAdhkarTab(isDark),

          // ----------------------------------------------------
          // TAB 2: الأحاديث النبوية
          // ----------------------------------------------------
          _buildHadithTab(isDark),
        ],
      ),
    );
  }

  Widget _buildAdhkarTab(bool isDark) {
    final filteredCategories = _searchQuery.isEmpty
        ? _categories
        : _categories.where((c) {
            return c.title.contains(_searchQuery) || c.subtitle.contains(_searchQuery);
          }).toList();

    return CustomScrollView(
      slivers: [
        // Hero Header Quote
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF152A20), const Color(0xFF1D3B2D)]
                      : [const Color(0xFFE8F3EE), const Color(0xFFD3E7DE)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.15),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_stories_rounded, color: AppColors.primary, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾',
                          style: GoogleFonts.amiri(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '«مَثَلُ الَّذِي يَذْكُرُ رَبَّهُ وَالَّذِي لَا يَذْكُرُ رَبَّهُ، مَثَلُ الحَيِّ وَالمَيِّتِ»',
                          style: GoogleFonts.rubik(
                            fontSize: 11.5,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Treasures of Hasanat Card (كنوز الحسنات والأجور المضاعفة)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(22),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HadithTreasuresScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: isDark
                          ? const [Color(0xFF1A3426), Color(0xFF0E2117)]
                          : const [Color(0xFF0F4C35), Color(0xFF1B6849)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AppColors.goldBonus.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.goldBonus.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.goldBonus.withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Icon(
                              Icons.workspace_premium_rounded,
                              color: AppColors.goldBonus,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'كنوز الحسنات والأجور المضاعفة',
                                  style: GoogleFonts.rubik(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'أحاديث صحيحة في فضل الذكر مع عدّاد تسبيح وتنبيهات ذكية',
                                  style: GoogleFonts.rubik(
                                    fontSize: 11.5,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _buildTreasureTag('١٤ حديثاً موثقاً'),
                                _buildTreasureTag('قبل الشروق والغروب'),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.goldBonus,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'استكشف',
                                  style: GoogleFonts.rubik(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1A2E22),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: Color(0xFF1A2E22),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // Search Bar
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val.trim()),
              decoration: InputDecoration(
                hintText: 'ابحث في أقسام الأذكار والأدعية...',
                hintStyle: GoogleFonts.rubik(fontSize: 13, color: Colors.grey),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary, size: 22),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: isDark ? AppColors.cardDark : AppColors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: isDark ? Colors.white10 : const Color(0xFFE5DDD0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: isDark ? Colors.white10 : const Color(0xFFE5DDD0)),
                ),
              ),
            ),
          ),
        ),

        // Grid of 10 Adhkar Categories
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.15,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final cat = filteredCategories[index];
                return _buildCategoryCard(context, cat, isDark);
              },
              childCount: filteredCategories.length,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTreasureTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: GoogleFonts.rubik(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.92),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(BuildContext context, AdhkarCategoryInfo cat, bool isDark) {
    return InkWell(
      onTap: () {
        debugPrint('👉 [AdhkarHub] تم النقر على تصنيف الأذكار: "${cat.title}" (id: ${cat.id})');
        Navigator.push(
          context,
          AdhkarScreen.route(initialCategory: cat.id),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? Colors.white10 : const Color(0xFFE8E0D2),
            width: 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black.withValues(alpha: 0.2) : cat.color.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: cat.color.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(cat.icon, color: cat.color, size: 24),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF3ECE0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    cat.itemCount,
                    style: GoogleFonts.rubik(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white70 : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cat.title,
                  style: GoogleFonts.rubik(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : const Color(0xFF1A3326),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  cat.subtitle,
                  style: GoogleFonts.rubik(
                    fontSize: 11,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // TAB 2: الأحاديث النبوية
  // ----------------------------------------------------
  Widget _buildHadithTab(bool isDark) {
    final cardBg = isDark ? AppColors.cardDark : AppColors.white;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
      children: [
        // Hadith Header
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF261935), const Color(0xFF381F52)]
                  : [const Color(0xFFF3E8FF), const Color(0xFFE9D5FF)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF9333EA).withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF9333EA).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.format_quote_rounded, color: Color(0xFF9333EA), size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'السنة النبوية والأحاديث الشريفة',
                      style: GoogleFonts.rubik(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF581C87),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'قال رسول الله ﷺ: «نَضَّرَ اللَّهُ امْرَأً سَمِعَ مِنَّا حَدِيثًا، فَحَفِظَهُ حَتَّى يُبَلِّغَهُ».',
                style: GoogleFonts.amiri(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  height: 1.6,
                  color: isDark ? const Color(0xFFE9D5FF) : const Color(0xFF3B0764),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Section Title: المواضيع الحياتية
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'هدي النبي ﷺ في المواضيع الحياتية',
                style: GoogleFonts.rubik(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
                '٨ أبواب عملية',
                style: GoogleFonts.rubik(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 8 Life Topics List / Grid
        ..._hadithTopics.map((topic) => _buildHadithTopicTile(context, topic, isDark)),

        const SizedBox(height: 20),

        // Read Now Action: Riyadh Al-Saliheen (Full Book)
        Text(
          'أمهات كتب الحديث المتاحة',
          style: GoogleFonts.rubik(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              HadithReaderScreen.route(
                topicId: 'all',
                topicTitle: 'رياض الصالحين',
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.menu_book_rounded, color: AppColors.accent, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'رياض الصالحين',
                            style: GoogleFonts.rubik(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'الكتاب كاملاً',
                              style: GoogleFonts.rubik(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'من كلام سيد المرسلين للإمام النووي - قراءة الأحاديث مع الفوائد العملية',
                        style: GoogleFonts.rubik(fontSize: 12, color: AppColors.textSecondaryLight),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.accent, size: 16),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Section Title: أمهات كتب الحديث الشريف والورد اليومي
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'أمهات كتب الحديث والورد اليومي',
                style: GoogleFonts.rubik(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'متوفر للقراءة الآن 📚',
                style: GoogleFonts.rubik(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Hadith Books Cards
        _buildHadithBookProposalTile(
          title: 'الأربعون النووية',
          author: 'الإمام يحيى بن شرف النووي',
          description: 'أحاديث نبوية جامعة تشكل أصول وقواعد الدين، مع بيان الفوائد والشرح الميسر.',
          icon: Icons.bookmark_added_rounded,
          badge: 'متوفر الآن ✨',
          color: const Color(0xFF0284C7),
          isDark: isDark,
          onTap: () {
            Navigator.push(
              context,
              HadithReaderScreen.route(
                bookId: 'nawawi_40',
                bookTitle: 'الأربعون النووية',
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        _buildHadithBookProposalTile(
          title: 'صحيح البخاري ومسلم (اللؤلؤ والمرجان)',
          author: 'أصح كتب الحديث بعد كتاب الله',
          description: 'الأحاديث المتفق عليها بين الشيخين في الإيمان، الصلاة، التراحم، وفضائل الأعمال.',
          icon: Icons.verified_rounded,
          badge: 'متفق عليه 🌟',
          color: const Color(0xFF059669),
          isDark: isDark,
          onTap: () {
            Navigator.push(
              context,
              HadithReaderScreen.route(
                bookId: 'bukhari_muslim',
                bookTitle: 'صحيح البخاري ومسلم',
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        _buildHadithBookProposalTile(
          title: 'الأدب المفرد',
          author: 'الإمام محمد بن إسماعيل البخاري',
          description: 'موسوعة مكارم الأخلاق والآداب النبوية في بر الوالدين وصلة الأرحام وحسن المعاملة.',
          icon: Icons.favorite_border_rounded,
          badge: 'الآداب النبوية 💎',
          color: const Color(0xFFD97706),
          isDark: isDark,
          onTap: () {
            Navigator.push(
              context,
              HadithReaderScreen.route(
                bookId: 'adab_mufrad',
                bookTitle: 'الأدب المفرد للإمام البخاري',
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        _buildHadithBookProposalTile(
          title: 'ورد الحديث اليومي (حديث اليوم وعمل به)',
          author: 'مقرر يومي مع الفائدة العملية المباشرة',
          description: 'أحاديث يومية منتخبة مع خطة عمل تطبيقية وبطاقة أنيقة للتدبر والمشاركة.',
          icon: Icons.today_rounded,
          badge: 'ورد يومي 📅',
          color: const Color(0xFF8B5CF6),
          isDark: isDark,
          onTap: () {
            Navigator.push(
              context,
              HadithReaderScreen.route(
                bookId: 'daily_wird',
                bookTitle: 'ورد الحديث اليومي',
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildHadithTopicTile(BuildContext context, HadithTopicInfo topic, bool isDark) {
    final cardBg = isDark ? AppColors.cardDark : AppColors.white;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          debugPrint('👉 [HadithHub] تم النقر على موضوع الأحاديث: "${topic.title}" (id: ${topic.id})');
          Navigator.push(
            context,
            HadithReaderScreen.route(
              topicId: topic.id,
              topicTitle: topic.title,
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? Colors.white10 : const Color(0xFFE8E0D2),
              width: 0.9,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black.withValues(alpha: 0.2) : topic.color.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: topic.color.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(topic.icon, color: topic.color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            topic.title,
                            style: GoogleFonts.rubik(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : const Color(0xFF1A3326),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: topic.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            topic.badge,
                            style: GoogleFonts.rubik(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: topic.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      topic.subtitle,
                      style: GoogleFonts.rubik(
                        fontSize: 11.5,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: isDark ? Colors.white38 : Colors.black26,
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHadithBookProposalTile({
    required String title,
    required String author,
    required String description,
    required IconData icon,
    required String badge,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final cardBg = isDark ? AppColors.cardDark : AppColors.white;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? Colors.white10 : const Color(0xFFE8E0D2),
            width: 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black.withValues(alpha: 0.15) : color.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.rubik(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : const Color(0xFF1A3326),
                        ),
                      ),
                      Text(
                        author,
                        style: GoogleFonts.rubik(fontSize: 11.5, color: color, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge,
                    style: GoogleFonts.rubik(fontSize: 10.5, fontWeight: FontWeight.bold, color: color),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: isDark ? Colors.white38 : Colors.black26,
                  size: 14,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: GoogleFonts.rubik(
                fontSize: 12,
                height: 1.45,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdhkarCategoryInfo {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String itemCount;
  final List<Color> gradient;
  final List<Color> darkGradient;

  const AdhkarCategoryInfo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.itemCount,
    required this.gradient,
    required this.darkGradient,
  });
}

class HadithTopicInfo {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String badge;

  const HadithTopicInfo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.badge,
  });
}
