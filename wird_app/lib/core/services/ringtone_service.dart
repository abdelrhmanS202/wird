import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RingtoneItem {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String assetPath;
  final String rawName;
  final String durationText;

  const RingtoneItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.assetPath,
    required this.rawName,
    required this.durationText,
  });
}

class RingtoneService {
  static final RingtoneService instance = RingtoneService._internal();
  factory RingtoneService() => instance;
  RingtoneService._internal();

  static const String _prefKeySelectedRingtone = 'wird_selected_ringtone_id';
  static const MethodChannel _channel = MethodChannel('com.wird.app/system_permissions');

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;
  Timer? _systemPreviewTimer;
  String? _currentlyPlayingId;

  static const List<RingtoneItem> availableRingtones = [
    // 1. نغمات الورد والمنبه
    RingtoneItem(
      id: 'wird_tone_1',
      title: 'نغمة الورد الهادئة 🌸',
      subtitle: 'تنبيه روحاني هادئ للأوراد اليومية',
      category: 'نغمات الورد والمنبه',
      assetPath: 'audio/1.mp4',
      rawName: 'wird_tone_1',
      durationText: 'نغمة مميزة',
    ),
    RingtoneItem(
      id: 'wird_tone_2',
      title: 'رنّة المنبه الروحية ✨',
      subtitle: 'نغمة متوازنة واضحة للتذكير بالورد',
      category: 'نغمات الورد والمنبه',
      assetPath: 'audio/2.mp4',
      rawName: 'wird_tone_2',
      durationText: 'نغمة مميزة',
    ),
    RingtoneItem(
      id: 'wird_tone_3',
      title: 'نغمة التذكير النقية 🕊️',
      subtitle: 'صوت نقي ولطيف لتنبيهات الأذكار',
      category: 'نغمات الورد والمنبه',
      assetPath: 'audio/3.mp4',
      rawName: 'wird_tone_3',
      durationText: 'نغمة مميزة',
    ),
    RingtoneItem(
      id: 'wird_tone_4',
      title: 'رنّة السكينة المباركة 🌙',
      subtitle: 'تنبيه لطيف ومريح للأعصاب',
      category: 'نغمات الورد والمنبه',
      assetPath: 'audio/4.mp4',
      rawName: 'wird_tone_4',
      durationText: 'نغمة مميزة',
    ),

    // 2. آيات الأوراد (بصوت الشيخ ياسر الدوسري)
    RingtoneItem(
      id: 'wird_dosari_sabbih',
      title: '﴿ وَسَبِّحْ بِحَمْدِ رَبِّكَ قَبْلَ طُلُوعِ الشَّمْسِ وَقَبْلَ غُرُوبِهَا ﴾ 🌅',
      subtitle: 'مثالية لورد أذكار الصباح والمساء - ياسر الدوسري',
      category: 'آيات الأوراد (ياسر الدوسري)',
      assetPath: 'audio/wird_dosari_sabbih.mp3',
      rawName: 'wird_dosari_sabbih',
      durationText: '19 ثانية',
    ),
    RingtoneItem(
      id: 'wird_dosari_fazkuruni',
      title: '﴿ فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ ﴾ 🌿',
      subtitle: 'تذكير بالذكر والشكر - ياسر الدوسري',
      category: 'آيات الأوراد (ياسر الدوسري)',
      assetPath: 'audio/wird_dosari_fazkuruni.mp3',
      rawName: 'wird_dosari_fazkuruni',
      durationText: '11 ثانية',
    ),
    RingtoneItem(
      id: 'wird_dosari_tabattal',
      title: '﴿ وَاذْكُرِ اسْمَ رَبِّكَ وَتَبَتَّلْ إِلَيْهِ تَبْتِيلًا ﴾ ✨',
      subtitle: 'تلاوة خاشعة لبدء الورد - ياسر الدوسري',
      category: 'آيات الأوراد (ياسر الدوسري)',
      assetPath: 'audio/wird_dosari_tabattal.mp3',
      rawName: 'wird_dosari_tabattal',
      durationText: '5 ثوانٍ',
    ),
    RingtoneItem(
      id: 'wird_dosari_rabbana',
      title: '﴿ رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً ﴾ 🤲',
      subtitle: 'دعاء جامع للخير - ياسر الدوسري',
      category: 'آيات الأوراد (ياسر الدوسري)',
      assetPath: 'audio/wird_dosari_rabbana.mp3',
      rawName: 'wird_dosari_rabbana',
      durationText: '25 ثانية',
    ),
    RingtoneItem(
      id: 'wird_dosari_yunus',
      title: '﴿ لَا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ ﴾ 🤍',
      subtitle: 'دعاء الاستغفار وتفريج الكرب - ياسر الدوسري',
      category: 'آيات الأوراد (ياسر الدوسري)',
      assetPath: 'audio/wird_dosari_yunus.mp3',
      rawName: 'wird_dosari_yunus',
      durationText: '29 ثانية',
    ),

    // 2. رنات هادئة وسريعة
    RingtoneItem(
      id: 'tone_gentle',
      title: 'رنة هادئة ناعمة 🔔',
      subtitle: 'نغمة جرس متناغم هادئ وسريع',
      category: 'نغمات هادئة قصيرة',
      assetPath: 'audio/tone_gentle.wav',
      rawName: 'tone_gentle',
      durationText: 'ثانيتان',
    ),
    RingtoneItem(
      id: 'tone_serene',
      title: 'نغمة الصفاء والسكينة 🌸',
      subtitle: 'نغمة روحية عميقة مريحة للأعصاب',
      category: 'نغمات هادئة قصيرة',
      assetPath: 'audio/tone_serene.wav',
      rawName: 'tone_serene',
      durationText: '1.8 ثانية',
    ),
    RingtoneItem(
      id: 'tone_ping',
      title: 'نقرة تنبيه خفيفة ⚡',
      subtitle: 'تنبيه سريع جداً وبسيط',
      category: 'نغمات هادئة قصيرة',
      assetPath: 'audio/tone_ping.wav',
      rawName: 'tone_ping',
      durationText: 'ثانية واحدة',
    ),

    // 3. نغمات النظام
    RingtoneItem(
      id: 'system_default',
      title: 'نغمة المنبه الافتراضية للجهاز 📱',
      subtitle: 'رنة المنبه الأصلية الخاصة بهاتفك (تغلق تلقائياً بعد 4 ثوانٍ)',
      category: 'نغمات النظام',
      assetPath: '',
      rawName: 'system',
      durationText: '4 ثوانٍ',
    ),
  ];

  Future<String> getSelectedRingtoneId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKeySelectedRingtone) ?? 'wird_tone_1';
  }

  Future<RingtoneItem> getSelectedRingtone() async {
    final id = await getSelectedRingtoneId();
    return availableRingtones.firstWhere(
      (r) => r.id == id,
      orElse: () => availableRingtones.first,
    );
  }

  Future<void> setSelectedRingtoneId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeySelectedRingtone, id);

    final item = availableRingtones.firstWhere((r) => r.id == id, orElse: () => availableRingtones.first);

    // Sync to Android Native
    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _channel.invokeMethod('setSelectedRingtone', {
          'id': item.id,
          'rawName': item.rawName,
        });
      } catch (_) {}
    }
  }

  String? get currentlyPlayingId => _currentlyPlayingId;

  Future<void> playPreview(RingtoneItem ringtone, {VoidCallback? onCompleted}) async {
    await stopPreview();

    if (ringtone.assetPath.isEmpty) {
      // System default preview via MethodChannel (auto-completes after 4 seconds)
      if (!kIsWeb && Platform.isAndroid) {
        try {
          _currentlyPlayingId = ringtone.id;
          await _channel.invokeMethod('playSystemAlarmPreview');
          _systemPreviewTimer = Timer(const Duration(seconds: 4), () {
            _currentlyPlayingId = null;
            onCompleted?.call();
          });
          return;
        } catch (_) {
          _currentlyPlayingId = null;
          onCompleted?.call();
          return;
        }
      }
      _currentlyPlayingId = null;
      onCompleted?.call();
      return;
    }

    try {
      _currentlyPlayingId = ringtone.id;
      await _completeSub?.cancel();
      _completeSub = _player.onPlayerComplete.listen((_) {
        _currentlyPlayingId = null;
        if (onCompleted != null) onCompleted();
      });

      await _player.play(AssetSource(ringtone.assetPath));
    } catch (_) {
      _currentlyPlayingId = null;
      onCompleted?.call();
    }
  }

  Future<void> stopPreview() async {
    _currentlyPlayingId = null;
    _systemPreviewTimer?.cancel();
    _systemPreviewTimer = null;
    await _completeSub?.cancel();
    _completeSub = null;
    try {
      await _player.stop();
    } catch (_) {}
    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _channel.invokeMethod('stopAlarm');
      } catch (_) {}
    }
  }
}
