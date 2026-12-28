import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/services/wird_pursuit_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../protection/data/datasources/protection_native_data_source.dart';
import '../../domain/entities/wird_entity.dart';
import '../cubit/wird_cubit.dart';
import 'wird_celebration_dialog.dart';

/// Voice Oath Verification Dialog:
/// Requires the user to open the microphone and swear/pledge (in Arabic, English, or device language)
/// that they actually completed their Wird before marking it done.
class VoiceOathVerificationDialog extends StatefulWidget {
  final WirdEntity wird;
  final int toPage;

  const VoiceOathVerificationDialog({
    super.key,
    required this.wird,
    this.toPage = 1,
  });

  static Future<void> show(
    BuildContext context, {
    required WirdEntity wird,
    int? toPage,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => VoiceOathVerificationDialog(
        wird: wird,
        toPage: toPage ?? wird.todayEndPage,
      ),
    );
  }

  @override
  State<VoiceOathVerificationDialog> createState() => _VoiceOathVerificationDialogState();
}

class _VoiceOathVerificationDialogState extends State<VoiceOathVerificationDialog> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  List<stt.LocaleName> _cachedLocales = const [];
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _isVoiceVerified = false;
  String _recognizedText = '';
  String _statusHintKey = 'oath_tap_mic';
  String _selectedLang = 'ar'; // 'ar', 'en', 'auto'

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    try {
      var available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'listening') {
            setState(() => _isListening = true);
          } else if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (err) {
          if (!mounted) return;
          setState(() {
            _isListening = false;
            if (err.errorMsg == 'error_permission') {
              _statusHintKey = 'oath_perm_err';
            } else if (err.errorMsg == 'error_speech_timeout' || err.errorMsg == 'error_no_match') {
              _statusHintKey = 'oath_timeout_err';
            } else {
              _statusHintKey = 'oath_generic_err';
            }
          });
        },
        debugLogging: false,
      );

      if (!available) {
        try {
          final hasPerm = await _speech.hasPermission;
          if (!hasPerm) {
            await ProtectionNativeDataSourceImpl().requestMicrophonePermission();
            available = await _speech.initialize(debugLogging: false);
          }
        } catch (_) {}
      }

      if (available) {
        try {
          _cachedLocales = await _speech.locales();
        } catch (_) {}
      }

      if (mounted) {
        setState(() => _speechAvailable = available);
      }
    } catch (_) {
      if (mounted) setState(() => _speechAvailable = false);
    }
  }

  String? _resolveLocaleId() {
    if (_selectedLang == 'auto') return null;
    if (_cachedLocales.isNotEmpty) {
      if (_selectedLang == 'ar') {
        for (final l in _cachedLocales) {
          final id = l.localeId.toLowerCase().replaceAll('-', '_');
          if (id.startsWith('ar_eg') || id.startsWith('ar_sa')) return l.localeId;
        }
        for (final l in _cachedLocales) {
          if (l.localeId.toLowerCase().startsWith('ar')) return l.localeId;
        }
      } else if (_selectedLang == 'en') {
        for (final l in _cachedLocales) {
          final id = l.localeId.toLowerCase().replaceAll('-', '_');
          if (id.startsWith('en_us') || id.startsWith('en_gb')) return l.localeId;
        }
        for (final l in _cachedLocales) {
          if (l.localeId.toLowerCase().startsWith('en')) return l.localeId;
        }
      }
    }
    return _selectedLang == 'ar' ? 'ar_EG' : 'en_US';
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    if (!_speechAvailable) {
      await _initSpeech();
      if (!_speechAvailable) {
        if (mounted) {
          setState(() => _statusHintKey = 'oath_mic_unavailable');
        }
        return;
      }
    }

    try {
      await _speech.cancel();
    } catch (_) {}

    final localeId = _resolveLocaleId();
    setState(() {
      _isListening = true;
      _recognizedText = '';
      _statusHintKey = _selectedLang == 'en' ? 'oath_listening_en' : 'oath_listening_ar';
    });

    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: localeId,
        listenMode: stt.ListenMode.confirmation,
        partialResults: true,
        cancelOnError: false,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 4),
      ),
      onResult: (result) {
        if (!mounted) return;
        final text = result.recognizedWords.trim();
        final verified = _matchesOath(text);
        setState(() {
          _recognizedText = text;
          if (verified) {
            _isVoiceVerified = true;
            _isListening = false;
            _statusHintKey = 'oath_verified';
          }
        });
        if (verified) {
          _speech.stop();
        }
      },
    );
  }

  bool _matchesOath(String raw) {
    if (raw.isEmpty) return false;
    final lower = raw.toLowerCase();
    // Normalize Arabic diacritics & hamzas
    final norm = lower
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي');

    const arabicKeywords = [
      'اقسم بالله',
      'اشهد الله',
      'والله',
      'بالله',
      'اتممت',
      'خلصت',
      'قرات',
      'عملت الورد',
      'انجزت',
      'اديت',
    ];
    for (final kw in arabicKeywords) {
      if (norm.contains(kw)) return true;
    }

    const englishKeywords = [
      'i swear',
      'swear by god',
      'by god',
      'by allah',
      'wallahi',
      'i pledge',
      'i completed',
      'i finished',
      'completed my wird',
      'finished my wird',
      'i did it',
    ];
    for (final kw in englishKeywords) {
      if (lower.contains(kw)) return true;
    }

    return false;
  }

  bool _isSubmitting = false;

  Future<void> _confirmAndCompleteWird() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final cubit = context.read<WirdCubit>();
    final navigator = Navigator.of(context);
    final isQuran = widget.wird.type == 'quran';

    if (isQuran) {
      final fromPage = widget.wird.currentPage;
      final toPage = widget.toPage.clamp(fromPage, 604);
      final pagesRead = toPage - fromPage + 1;
      final bonus = pagesRead > widget.wird.targetUnits ? pagesRead - widget.wird.targetUnits : 0;
      final nextStart = (toPage + 1).clamp(1, 604);

      await cubit.logProgress(
        wirdId: widget.wird.id,
        fromPage: fromPage,
        toPage: toPage,
        readingMode: 'physical_mushaf',
        notes: 'إقرار صوتي بإتمام الورد: ${widget.wird.title}',
      );

      await WirdAuditSyncHelper.markQuranWirdCompletedToday(
        source: 'physical_mushaf_pledge',
      );
      await WirdPursuitService.clearPursuit();

      if (mounted) {
        navigator.pop();
      }
      if (navigator.mounted) {
        WirdCelebrationDialog.show(
          navigator.context,
          title: widget.wird.title,
          fromPage: fromPage,
          toPage: toPage,
          targetPages: widget.wird.targetUnits,
          nextStartPage: nextStart,
          bonusPages: bonus,
        );
      }
    } else {
      await cubit.markCompletedToday(widget.wird.id);
      await WirdPursuitService.clearPursuit();
      if (mounted) {
        navigator.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${context.tr('oath_title_prefix')} ${widget.wird.title}',
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('oath_subtitle'),
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
            ),
            const SizedBox(height: 12),

            // Language selector (Arabic / English / Auto)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text('العربية', style: GoogleFonts.rubik(fontSize: 11.5)),
                  selected: _selectedLang == 'ar',
                  onSelected: (_) => setState(() => _selectedLang = 'ar'),
                ),
                ChoiceChip(
                  label: Text('English', style: GoogleFonts.rubik(fontSize: 11.5)),
                  selected: _selectedLang == 'en',
                  onSelected: (_) => setState(() => _selectedLang = 'en'),
                ),
                ChoiceChip(
                  label: Text(context.tr('oath_lang_auto'), style: GoogleFonts.rubik(fontSize: 11.5)),
                  selected: _selectedLang == 'auto',
                  onSelected: (_) => setState(() => _selectedLang = 'auto'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Oath phrase box
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _selectedLang == 'en'
                    ? '"I swear by God that I completed my wird (${widget.wird.title}) honestly today."'
                    : '« أُقْسِمُ بِاللَّهِ الْعَظِيمِ أَنَّنِي أَتْمَمْتُ وَرْدِي (${widget.wird.title}) الْيَوْمَ بِأَمَانَةٍ »',
                textAlign: TextAlign.center,
                style: GoogleFonts.amiri(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  height: 1.5,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Microphone button
            Center(
              child: GestureDetector(
                onTap: _isVoiceVerified ? null : _toggleListening,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isVoiceVerified
                        ? Colors.green
                        : (_isListening ? Colors.redAccent : AppColors.primary),
                  ),
                  child: Icon(
                    _isVoiceVerified
                        ? Icons.check_rounded
                        : (_isListening ? Icons.mic_rounded : Icons.mic_none_rounded),
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              context.tr(_statusHintKey),
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 11.5,
                fontWeight: _isVoiceVerified ? FontWeight.bold : FontWeight.normal,
                color: _isVoiceVerified ? Colors.green : Colors.grey.shade600,
              ),
            ),
            if (_recognizedText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '"$_recognizedText"',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.rubik(fontSize: 12),
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Confirm Button (Enabled only after Voice Oath!)
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: _isVoiceVerified ? _confirmAndCompleteWird : null,
                icon: const Icon(Icons.verified_rounded, size: 18),
                label: Text(
                  context.tr('oath_confirm_btn'),
                  style: GoogleFonts.rubik(fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.withValues(alpha: 0.3),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                context.tr('cancel'),
                style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
