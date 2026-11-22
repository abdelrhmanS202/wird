import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/quran_data_source.dart';

class SurahIndexSheet extends StatefulWidget {
  final Function(int page) onSelectPage;

  const SurahIndexSheet({super.key, required this.onSelectPage});

  static void show(BuildContext context, {required Function(int page) onSelectPage}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SurahIndexSheet(onSelectPage: onSelectPage),
    );
  }

  @override
  State<SurahIndexSheet> createState() => _SurahIndexSheetState();
}

class _SurahIndexSheetState extends State<SurahIndexSheet> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredSurahs = QuranDataSource.surahs
        .where((s) => s.name.contains(query) || s.number.toString().contains(query))
        .toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 25,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'فهرس سور القرآن الكريم',
            style: GoogleFonts.rubik(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          // Search box (NO BORDER)
          TextField(
            onChanged: (val) => setState(() => query = val.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث عن سورة بالاسم أو الرقم...',
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
              fillColor: isDark ? AppColors.scaffoldDark : const Color(0xFFF3ECE0),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          const SizedBox(height: 14),
          // Surah List
          Expanded(
            child: ListView.separated(
              itemCount: filteredSurahs.length,
              separatorBuilder: (context, index) => Divider(
                color: Colors.grey.withValues(alpha: 0.1),
                height: 1,
              ),
              itemBuilder: (context, index) {
                final surah = filteredSurahs[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  leading: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${surah.number}',
                      style: GoogleFonts.rubik(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  title: Text(
                    'سورة ${surah.name}',
                    style: GoogleFonts.rubik(
                      fontWeight: FontWeight.bold,
                      fontSize: 15.5,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                  subtitle: Text(
                    '${surah.revelationType} • ${surah.ayahCount} آية',
                    style: GoogleFonts.rubik(fontSize: 12, color: AppColors.textSecondaryLight),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'ص ${surah.startPage}',
                      style: GoogleFonts.rubik(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    widget.onSelectPage(surah.startPage);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
