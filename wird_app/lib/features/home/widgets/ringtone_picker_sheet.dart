import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/ringtone_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../prayer_times/services/notification_service.dart';

class RingtonePickerSheet extends StatefulWidget {
  const RingtonePickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const RingtonePickerSheet(),
    );
  }

  @override
  State<RingtonePickerSheet> createState() => _RingtonePickerSheetState();
}

class _RingtonePickerSheetState extends State<RingtonePickerSheet> {
  String _selectedId = 'wird_tone_1';
  String? _playingId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCurrentRingtone();
  }

  @override
  void dispose() {
    RingtoneService.instance.stopPreview();
    super.dispose();
  }

  Future<void> _loadCurrentRingtone() async {
    final id = await RingtoneService.instance.getSelectedRingtoneId();
    if (mounted) {
      setState(() {
        _selectedId = id;
        _isLoading = false;
      });
    }
  }

  Future<void> _onSelect(RingtoneItem item) async {
    setState(() {
      _selectedId = item.id;
    });
    await RingtoneService.instance.setSelectedRingtoneId(item.id);
    if (!mounted) return;
    await _togglePlay(item);
  }

  Future<void> _togglePlay(RingtoneItem item) async {
    if (_playingId == item.id) {
      await RingtoneService.instance.stopPreview();
      if (!mounted) return;
      setState(() => _playingId = null);
    } else {
      setState(() => _playingId = item.id);
      await RingtoneService.instance.playPreview(
        item,
        onCompleted: () {
          if (mounted) setState(() => _playingId = null);
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : AppColors.scaffoldLight;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 25,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Drag Handle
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

                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.music_note_rounded,
                        color: AppColors.accent,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'نغمات ورنات الورد والمنبه',
                            style: GoogleFonts.rubik(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'اختر رنة خفيفة للورد والمنبه (نغمات هادئة وقصيرة)',
                            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // List of Ringtones
                Expanded(
                  child: ListView(
                    children: [
                      _buildSectionTitle('نغمات الورد والمنبه', isDark),
                      ...RingtoneService.availableRingtones
                          .where((r) => r.category == 'نغمات الورد والمنبه')
                          .map((r) => _buildRingtoneTile(r, cardBg, isDark)),

                      const SizedBox(height: 14),
                      _buildSectionTitle('آيات الأوراد (ياسر الدوسري)', isDark),
                      ...RingtoneService.availableRingtones
                          .where((r) => r.category == 'آيات الأوراد (ياسر الدوسري)')
                          .map((r) => _buildRingtoneTile(r, cardBg, isDark)),

                      const SizedBox(height: 14),
                      _buildSectionTitle('نغمات هادئة وسريعة (ثانية إلى ثانيتين)', isDark),
                      ...RingtoneService.availableRingtones
                          .where((r) => r.category == 'نغمات هادئة قصيرة')
                          .map((r) => _buildRingtoneTile(r, cardBg, isDark)),

                      const SizedBox(height: 14),
                      _buildSectionTitle('نغمات النظام', isDark),
                      ...RingtoneService.availableRingtones
                          .where((r) => r.category == 'نغمات النظام')
                          .map((r) => _buildRingtoneTile(r, cardBg, isDark)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final item = RingtoneService.availableRingtones.firstWhere(
                            (r) => r.id == _selectedId,
                            orElse: () => RingtoneService.availableRingtones.first,
                          );
                          Navigator.pop(context);
                          await NotificationService.instance.testAlarmInSeconds(seconds: 10, rawName: item.rawName);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('تم ضبط المنبه بعد 10 ثوانٍ برنة: ${item.title}! اقفل الشاشة للتجربة'),
                              backgroundColor: AppColors.primary,
                              duration: const Duration(seconds: 4),
                            ),
                          );
                        },
                        icon: const Icon(Icons.timer_outlined, color: AppColors.primary, size: 18),
                        label: Text(
                          'تجربة رنين 10 ثوانٍ',
                          style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          'حفظ واختيار ✅',
                          style: GoogleFonts.rubik(fontSize: 13.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: GoogleFonts.rubik(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppColors.accent,
        ),
      ),
    );
  }

  Widget _buildRingtoneTile(RingtoneItem item, Color cardBg, bool isDark) {
    final isSelected = _selectedId == item.id;
    final isPlaying = _playingId == item.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected ? AppColors.accent.withValues(alpha: 0.12) : cardBg,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isSelected ? AppColors.accent : Colors.grey.withValues(alpha: 0.15),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: ListTile(
        onTap: () => _onSelect(item),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.accent : (isDark ? Colors.white12 : Colors.black12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isSelected ? Icons.check_rounded : Icons.music_note_rounded,
            color: isSelected ? AppColors.primary : Colors.grey,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.title,
                style: GoogleFonts.rubik(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? (isDark ? AppColors.accent : AppColors.primary) : null,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                item.durationText,
                style: GoogleFonts.rubik(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(
          item.subtitle,
          style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
        ),
        trailing: IconButton(
          onPressed: () => _togglePlay(item),
          icon: Icon(
            isPlaying ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded,
            color: isPlaying ? Colors.redAccent : AppColors.accent,
            size: 32,
          ),
          tooltip: isPlaying ? 'إيقاف الاستماع' : 'استماع للرنة',
        ),
      ),
      ),
    );
  }
}
