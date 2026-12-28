import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../quran/presentation/screens/quran_screen.dart';

/// Quranic Deep Focus Session (خلوة الورد)
///
/// A distraction-free spiritual session with an intentional focus timer,
/// allowing Muslims to immerse themselves in Quran reading and reflection.
class WirdFocusSessionScreen extends StatefulWidget {
  final int targetStartPage;
  final int targetEndPage;
  final VoidCallback? onCompleted;

  const WirdFocusSessionScreen({
    super.key,
    required this.targetStartPage,
    required this.targetEndPage,
    this.onCompleted,
  });

  @override
  State<WirdFocusSessionScreen> createState() => _WirdFocusSessionScreenState();
}

class _WirdFocusSessionScreenState extends State<WirdFocusSessionScreen> {
  int _selectedMinutes = 20; // Default 20 mins
  late int _remainingSeconds;
  Timer? _timer;
  bool _isRunning = false;

  final List<int> _durations = [15, 20, 25, 30, 45];

  @override
  void initState() {
    super.initState();
    _remainingSeconds = _selectedMinutes * 60;
  }

  void _startTimer() {
    setState(() => _isRunning = true);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        t.cancel();
        setState(() => _isRunning = false);
        _onSessionCompleted();
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() => _isRunning = false);
  }

  void _resetTimer(int minutes) {
    _timer?.cancel();
    setState(() {
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _isRunning = false;
    });
  }

  void _onSessionCompleted() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            const Icon(Icons.verified_rounded, color: AppColors.accent, size: 26),
            const SizedBox(width: 8),
            Text(
              context.tr('focus_completed_title'),
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        content: Text(
          context.tr('focus_completed_body'),
          style: GoogleFonts.rubik(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: Text(context.tr('later'), style: GoogleFonts.rubik(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
              widget.onCompleted?.call();
            },
            child: Text(
              context.tr('record_progress_now'),
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _formattedTime {
    final m = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  double get _progress {
    final total = _selectedMinutes * 60;
    if (total == 0) return 0;
    return 1.0 - (_remainingSeconds / total);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.scaffoldDark : const Color(0xFFF9F5EE),
      appBar: AppBar(
        title: Text(
          context.tr('focus_screen_title'),
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => QuranScreen(initialPage: widget.targetStartPage),
                ),
              );
            },
            icon: const Icon(Icons.auto_stories_rounded, size: 18, color: AppColors.primary),
            label: Text(
              context.tr('open_mushaf'),
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          child: Column(
            children: [
              // Inspirational Quote Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Text(
                      '﴿ وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا ﴾',
                      style: GoogleFonts.amiri(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr('focus_quote_sub'),
                      style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const Spacer(),

              // Circular Countdown Timer
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 230,
                    height: 230,
                    child: CircularProgressIndicator(
                      value: _progress,
                      strokeWidth: 10,
                      backgroundColor: isDark ? Colors.white12 : Colors.black12,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formattedTime,
                        style: GoogleFonts.rubik(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isRunning ? context.tr('focus_active') : context.tr('focus_ready'),
                        style: GoogleFonts.rubik(fontSize: 12.5, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),

              // Quick Duration Selection Chips (When not running)
              if (!_isRunning) ...[
                Text(
                  context.tr('choose_session_duration'),
                  style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _durations.map((mins) {
                    final isSelected = mins == _selectedMinutes;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text('$mins ${context.tr('minute_short')}', style: GoogleFonts.rubik(fontSize: 12)),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimaryLight),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (_) => _resetTimer(mins),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
              ],

              // Play / Pause Action Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isRunning ? _pauseTimer : _startTimer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isRunning ? const Color(0xFFC62828) : AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: Icon(_isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 24),
                  label: Text(
                    _isRunning ? context.tr('pause_timer') : context.tr('start_focus_now'),
                    style: GoogleFonts.rubik(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
