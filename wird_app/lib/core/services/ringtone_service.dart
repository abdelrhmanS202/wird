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
  String? _currentlyPlayingId;

  static const List<RingtoneItem> availableRingtones = [
    // 1. آيات قرآنية وأذكار
    RingtoneItem(
      id: 'quran_wazkur',
      title: '﴿ وَاذْكُر رَّبَّكَ إِذَا نَسِيتَ ﴾ 🌿',
      subtitle: 'تلاوة خاشعة وبشرى بالهداية والرشد - مشاري العفاسي',
      category: 'آيات وأذكار',
      assetPath: 'audio/quran_wazkur.mp3',
      rawName: 'quran_wazkur',
      durationText: '6 ثوانٍ',
    ),
    RingtoneItem(
      id: 'quran_salawat',
      title: '﴿ إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ﴾ 🌸',
      subtitle: 'الصلاة والتسليم على النبي ﷺ - مشاري العفاسي',
      category: 'آيات وأذكار',
      assetPath: 'audio/quran_salawat.mp3',
      rawName: 'quran_salawat',
      durationText: '5 ثوانٍ',
    ),
    RingtoneItem(
      id: 'quran_tatmain',
      title: '﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾ 🤍',
      subtitle: 'طمأنينة القلب وسكينة النفس - مشاري العفاسي',
      category: 'آيات وأذكار',
      assetPath: 'audio/quran_tatmain.mp3',
      rawName: 'quran_tatmain',
      durationText: '5 ثوانٍ',
    ),
    RingtoneItem(
      id: 'quran_subata',
      title: '﴿ وَجَعَلْنَا نَوْمَكُمْ سُبَاتًا ﴾ 🌙',
      subtitle: 'ورد النوم وسكون الليل - مشاري العفاسي',
      category: 'آيات وأذكار',
      assetPath: 'audio/quran_subata.mp3',
      rawName: 'quran_subata',
      durationText: '3 ثوانٍ',
    ),
    RingtoneItem(
      id: 'quran_bismillah',
      title: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ 🌿',
      subtitle: 'تلاوة مباركة خاشعة - مشاري العفاسي',
      category: 'آيات وأذكار',
      assetPath: 'audio/quran_bismillah.mp3',
      rawName: 'quran_bismillah',
      durationText: '3 ثوانٍ',
    ),
    RingtoneItem(
      id: 'quran_alhamdulillah',
      title: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ 🤍',
      subtitle: 'فاتحة الكتاب المباركة - مشاري العفاسي',
      category: 'آيات وأذكار',
      assetPath: 'audio/quran_alhamdulillah.mp3',
      rawName: 'quran_alhamdulillah',
      durationText: '3 ثوانٍ',
    ),
    RingtoneItem(
      id: 'quran_ikhlas',
      title: 'قُلْ هُوَ اللَّهُ أَحَدٌ ✨',
      subtitle: 'سورة الإخلاص - مشاري العفاسي',
      category: 'آيات وأذكار',
      assetPath: 'audio/quran_ikhlas.mp3',
      rawName: 'quran_ikhlas',
      durationText: '2.5 ثانية',
    ),
    RingtoneItem(
      id: 'quran_inshirah',
      title: 'أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ 🕊️',
      subtitle: 'سورة الشرح وبشارة التيسير - مشاري العفاسي',
      category: 'آيات وأذكار',
      assetPath: 'audio/quran_inshirah.mp3',
      rawName: 'quran_inshirah',
      durationText: '3 ثوانٍ',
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
    return prefs.getString(_prefKeySelectedRingtone) ?? 'quran_bismillah';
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
      // System default preview via MethodChannel
      if (!kIsWeb && Platform.isAndroid) {
        try {
          await _channel.invokeMethod('playSystemAlarmPreview');
        } catch (_) {}
      }
      return;
    }

    try {
      _currentlyPlayingId = ringtone.id;
      _player.onPlayerComplete.listen((_) {
        _currentlyPlayingId = null;
        if (onCompleted != null) onCompleted();
      });

      await _player.play(AssetSource(ringtone.assetPath));
    } catch (_) {
      _currentlyPlayingId = null;
    }
  }

  Future<void> stopPreview() async {
    _currentlyPlayingId = null;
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
