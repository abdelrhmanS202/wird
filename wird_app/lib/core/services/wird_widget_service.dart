import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/prayer_times/data/models/prayer_times_model.dart';
import '../../features/quran/data/datasources/quran_data_source.dart';
import '../../features/wird_manager/domain/entities/wird_entity.dart';
import '../../features/wird_manager/data/models/wird_model.dart';
import '../../features/wird_manager/data/datasources/wird_local_data_source.dart';
import '../utils/hijri_date_helper.dart';

/// Top-level background callback when a user taps a widget action
@pragma('vm:entry-point')
Future<void> wirdWidgetBackgroundCallback(Uri? uri) async {
  if (uri == null) return;

  try {
    if (uri.host == 'toggle') {
      final idStr = uri.queryParameters['id'];
      final completedParam = uri.queryParameters['completed'];
      if (idStr != null) {
        final id = int.tryParse(idStr);
        if (id != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.reload();
          final rawJson = prefs.getString(cachedWirdsKey);
          if (rawJson != null) {
            final list = (json.decode(rawJson) as List<dynamic>)
                .map((e) => e as Map<String, dynamic>)
                .toList();

            final now = DateTime.now();
            final todayStr =
                '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

            bool? resolvedCompleted;
            final updated = list.map((item) {
              if (item['id'] == id) {
                final bool targetDone;
                if (completedParam == '0' || completedParam == 'false') {
                  targetDone = false;
                } else if (completedParam == '1' || completedParam == 'true') {
                  targetDone = true;
                } else {
                  final isDone = item['last_completed_date'] == todayStr;
                  targetDone = !isDone;
                }
                item['last_completed_date'] = targetDone ? todayStr : null;
                item['is_completed_today'] = targetDone;
                resolvedCompleted = targetDone;
              }
              return item;
            }).toList();

            await prefs.setString(cachedWirdsKey, json.encode(updated));

            // Enqueue toggle into offline sync queue so widget actions sync to backend
            if (resolvedCompleted != null) {
              const toggleQueueKey = 'SYNC_QUEUE_WIRD_TOGGLES';
              final queueRaw = prefs.getString(toggleQueueKey);
              final queueList = <Map<String, dynamic>>[];
              if (queueRaw != null && queueRaw.isNotEmpty) {
                try {
                  final decoded = json.decode(queueRaw);
                  if (decoded is List) {
                    queueList.addAll(
                      decoded.map((e) => Map<String, dynamic>.from(e as Map)),
                    );
                  }
                } catch (_) {}
              }
              queueList.removeWhere(
                (entry) => entry['wird_id'] == id && entry['log_date'] == todayStr,
              );
              queueList.add({
                '_op_id': 'wt_widget_${DateTime.now().microsecondsSinceEpoch}_$id',
                'wird_id': id,
                'completed': resolvedCompleted,
                'log_date': todayStr,
              });
              await prefs.setString(toggleQueueKey, json.encode(queueList));
            }

            // Sync widget with updated wirds
            await WirdWidgetService.syncWirdsFromCache(prefs);
          }
        }
      }
    }
  } catch (e) {
    debugPrint('Error in wirdWidgetBackgroundCallback: $e');
  }
}

class WirdWidgetService {
  static const String appGroupId = 'group.com.wird.app.wirdApp';
  static const String androidWidgetName = 'WirdWidgetProvider';
  static const String androidHijriWidgetName = 'HijriQiblaWidgetProvider';
  static const String androidSebhaWidgetName = 'SebhaWidgetProvider';
  static const String iOSWidgetName = 'WirdWidget';

  static Future<void> initialize() async {
    try {
      await HomeWidget.setAppGroupId(appGroupId);
      await HomeWidget.registerInteractivityCallback(wirdWidgetBackgroundCallback);
    } catch (e) {
      debugPrint('Error initializing WirdWidgetService: $e');
    }
  }

  /// Calculates all data and updates all 3 Home Screen Widgets
  static Future<void> updateWidgetData({
    PrayerTimesModel? prayerTimes,
    List<WirdEntity>? wirds,
    int? lastReadPage,
    String? lastReadSurah,
  }) async {
    try {
      final now = DateTime.now();
      final prefs = await SharedPreferences.getInstance();

      // ==========================================
      // 1. Resolve Prayer Times (User Location)
      // ==========================================
      PrayerTimesModel pTimes;
      if (prayerTimes != null) {
        pTimes = prayerTimes;
      } else {
        final cachedJson = prefs.getString('CACHED_PRAYER_TIMES');
        if (cachedJson != null) {
          try {
            pTimes = PrayerTimesModel.fromJson(jsonDecode(cachedJson) as Map<String, dynamic>);
          } catch (_) {
            pTimes = PrayerTimesModel.defaultCairo();
          }
        } else {
          pTimes = PrayerTimesModel.defaultCairo();
        }
      }

      final nextInfo = pTimes.getNextPrayer(now);
      DateTime previousPrayerTime = pTimes.getPrayerDateTime(nextInfo.currentActiveKey, now);
      if (previousPrayerTime.isAfter(now)) {
        previousPrayerTime = previousPrayerTime.subtract(const Duration(days: 1));
      }

      final diffFromPrev = now.difference(previousPrayerTime);
      final bool isWithin15MinWindow = diffFromPrev.inSeconds >= 0 && diffFromPrev.inMinutes < 15;

      String prayerTitle;
      String prayerSubtext;

      if (isWithin15MinWindow) {
        prayerTitle = 'مضى على أذان ${nextInfo.currentActiveName}';
        final rawActiveTime = _getRawPrayerTime(pTimes, nextInfo.currentActiveKey);
        final formattedActiveTime = PrayerTimesModel.formatTo12Hour(rawActiveTime);
        prayerSubtext = '• الأذان $formattedActiveTime';
      } else {
        prayerTitle = 'باقي على صلاة ${nextInfo.arabicName}';
        prayerSubtext = '• الأذان ${nextInfo.formattedTime}';
      }

      await HomeWidget.saveWidgetData<int>('prayer_target_timestamp', nextInfo.targetDateTime.millisecondsSinceEpoch);
      await HomeWidget.saveWidgetData<int>('prayer_azan_timestamp', previousPrayerTime.millisecondsSinceEpoch);
      await HomeWidget.saveWidgetData<String>('prayer_title', prayerTitle);
      await HomeWidget.saveWidgetData<String>('prayer_subtext', prayerSubtext);
      await HomeWidget.saveWidgetData<String>('prayer_time', nextInfo.formattedTime);
      await HomeWidget.saveWidgetData<bool>('prayer_is_active', isWithin15MinWindow);

      // Save the 5 daily prayer timestamps for tracker dots and timeline
      final fajrTime = pTimes.getPrayerDateTime('fajr', now);
      final dhuhrTime = pTimes.getPrayerDateTime('dhuhr', now);
      final asrTime = pTimes.getPrayerDateTime('asr', now);
      final maghribTime = pTimes.getPrayerDateTime('maghrib', now);
      final ishaTime = pTimes.getPrayerDateTime('isha', now);

      await HomeWidget.saveWidgetData<int>('prayer_fajr_ts', fajrTime.millisecondsSinceEpoch);
      await HomeWidget.saveWidgetData<int>('prayer_dhuhr_ts', dhuhrTime.millisecondsSinceEpoch);
      await HomeWidget.saveWidgetData<int>('prayer_asr_ts', asrTime.millisecondsSinceEpoch);
      await HomeWidget.saveWidgetData<int>('prayer_maghrib_ts', maghribTime.millisecondsSinceEpoch);
      await HomeWidget.saveWidgetData<int>('prayer_isha_ts', ishaTime.millisecondsSinceEpoch);

      // ==========================================
      // 2. Wirds List: Sorted By Time
      // ==========================================
      final effectiveWirds = wirds ?? await _loadCachedWirds();
      final completedCount = effectiveWirds.where((w) => w.isCompletedToday).length;
      final totalCount = effectiveWirds.length;
      final percent = totalCount > 0 ? ((completedCount * 100) ~/ totalCount) : 0;

      await HomeWidget.saveWidgetData<String>(
        'wird_summary',
        totalCount == 0 ? 'لا توجد أوراد مسجلة اليوم' : '$completedCount من $totalCount ($percent%)',
      );
      await HomeWidget.saveWidgetData<int>('wird_progress_percent', percent);

      final wirdsJsonList = effectiveWirds.map((w) {
        if (w is WirdModel) return w.toJson();
        return {
          'id': w.id,
          'title': w.title,
          'type': w.type,
          'schedule_type': w.scheduleType,
          'fixed_time': w.fixedTime,
          'prayer_name': w.prayerName,
          'target_units': w.targetUnits,
          'is_completed_today': w.isCompletedToday,
          'last_completed_date': w.lastCompletedDate,
        };
      }).toList();
      final wirdsJsonString = jsonEncode(wirdsJsonList);

      await HomeWidget.saveWidgetData<String>('wirds_json', wirdsJsonString);

      // ==========================================
      // 3. Quick Quran Bookmark
      // ==========================================
      int page = lastReadPage ?? 1;
      String? surah = lastReadSurah;

      if (lastReadPage == null) {
        final cachedKhatmahStr = prefs.getString('CACHED_CURRENT_KHATMAH');
        if (cachedKhatmahStr != null) {
          try {
            final kMap = jsonDecode(cachedKhatmahStr) as Map<String, dynamic>;
            final p = kMap['current_page'] as int?;
            if (p != null && p >= 1 && p <= 604) page = p;
          } catch (_) {}
        }

        if (page == 1) {
          final quranWirds = effectiveWirds
              .where((w) => w.type == 'quran' || w.title.contains('قرآن') || w.title.contains('مصحف'))
              .toList();
          if (quranWirds.isNotEmpty) page = quranWirds.first.currentPage.clamp(1, 604);
        }

        if (page == 1) {
          final lastP = prefs.getInt('last_read_quran_page');
          if (lastP != null && lastP >= 1 && lastP <= 604) page = lastP;
        }
      }

      if (surah == null) {
        try {
          final sInfo = QuranDataSource.getSurahForPage(page);
          surah = sInfo.name;
        } catch (_) {
          surah = 'سورة الفاتحة';
        }
      }

      await HomeWidget.saveWidgetData<String>('quran_bookmark', 'افتح المصحف: $surah — ص $page');
      await HomeWidget.saveWidgetData<int>('quran_page', page);

      // ==========================================
      // 4. Data for Widget 2: Hijri Calendar & Qibla
      // ==========================================
      final hijriNow = HijriDateHelper.fromGregorian(now);
      final hijriStr = pTimes.hijriDate.isNotEmpty
          ? pTimes.hijriDate
          : '${hijriNow.day} ${hijriNow.monthArabicName} ${hijriNow.year} هـ';
      final gregorianStr = '${_getArabicDayName(now.weekday)}، ${now.day} ${_getArabicMonthName(now.month)} ${now.year} م';

      // Parse Hijri day for moon phase & Ayyam Al-Beed
      int hijriDay = hijriNow.day;
      final dayMatch = RegExp(r'(\d+)').firstMatch(hijriStr);
      if (dayMatch != null) {
        hijriDay = int.tryParse(dayMatch.group(1) ?? '${hijriNow.day}') ?? hijriNow.day;
      }

      // Moon Phase
      String moonPhaseText;
      int moonPhaseIdx = 4;
      if (hijriDay >= 1 && hijriDay <= 3) {
        moonPhaseText = 'منزلة القمر: هلال جديد';
        moonPhaseIdx = 0;
      } else if (hijriDay >= 4 && hijriDay <= 6) {
        moonPhaseText = 'منزلة القمر: هلال متزايد';
        moonPhaseIdx = 1;
      } else if (hijriDay >= 7 && hijriDay <= 10) {
        moonPhaseText = 'منزلة القمر: تربيع أول';
        moonPhaseIdx = 2;
      } else if (hijriDay == 11 || hijriDay == 12) {
        moonPhaseText = 'منزلة القمر: أحدب متزايد';
        moonPhaseIdx = 3;
      } else if (hijriDay >= 13 && hijriDay <= 15) {
        moonPhaseText = 'منزلة القمر: بدر مكتمل';
        moonPhaseIdx = 4;
      } else if (hijriDay >= 16 && hijriDay <= 20) {
        moonPhaseText = 'منزلة القمر: أحدب متناقص';
        moonPhaseIdx = 5;
      } else if (hijriDay >= 21 && hijriDay <= 25) {
        moonPhaseText = 'منزلة القمر: تربيع أخير';
        moonPhaseIdx = 6;
      } else {
        moonPhaseText = 'منزلة القمر: هلال متناقص';
        moonPhaseIdx = 7;
      }

      // Ayyam Al-Beed status (Advance notification 1 day before!)
      String beedStatusText;
      if (hijriDay >= 13 && hijriDay <= 15) {
        beedStatusText = 'الأيام البيض: اليوم $hijriDay من الأيام البيض المباركة (صيام)';
      } else if (hijriDay == 12) {
        beedStatusText = 'تنبيه: غداً تبدأ الأيام البيض (13 و 14 و 15) — جهز نيتك للصيام';
      } else if (hijriDay < 12) {
        final daysLeft = 13 - hijriDay;
        beedStatusText = 'الأيام البيض: متبقي $daysLeft أيام على الأيام البيض';
      } else {
        final daysLeft = (30 - hijriDay) + 13;
        beedStatusText = 'الأيام البيض: متبقي $daysLeft يوماً على الأيام البيض القادمة';
      }

      // Tahajjud: Last third of night calculation
      // Night is from Maghrib to tomorrow's Fajr
      final tomorrowFajr = fajrTime.isBefore(maghribTime) ? fajrTime.add(const Duration(days: 1)) : fajrTime;
      final nightDuration = tomorrowFajr.difference(maghribTime);
      final lastThirdStart = maghribTime.add(Duration(milliseconds: (nightDuration.inMilliseconds * 2) ~/ 3));
      final tahajjudFormatted = 'الثلث الأخير من الليل يبدأ: ${PrayerTimesModel.formatTo12Hour('${lastThirdStart.hour.toString().padLeft(2, '0')}:${lastThirdStart.minute.toString().padLeft(2, '0')}')}';

      // Qibla heading calculation based on user coordinates
      final lat = prefs.getDouble('PREF_PRAYER_LAT') ?? prefs.getDouble('PREF_LAT') ?? 30.0444;
      final lng = prefs.getDouble('PREF_PRAYER_LNG') ?? prefs.getDouble('PREF_LNG') ?? 31.2357;
      final qiblaAngle = _calculateQibla(lat, lng);
      final qiblaHeadingText = 'اتجاه القبلة: ${qiblaAngle.toStringAsFixed(0)}° ${_getCompassCardinal(qiblaAngle)}';

      // Daily Sunnah
      String dailySunnahText;
      switch (now.weekday) {
        case 5: // Friday
          dailySunnahText = 'سنة اليوم: قراءة سورة الكهف والإكثار من الصلاة على النبي';
          break;
        case 4: // Thursday
          dailySunnahText = 'سنة اليوم: الاستعداد ليوم الجمعة وصيام الغد';
          break;
        case 1: // Monday
          dailySunnahText = 'سنة اليوم: صيام الاثنين وعرض الأعمال على الله';
          break;
        default:
          dailySunnahText = 'سنة اليوم: أذكار الصباح والمساء والصدقة الجارية';
      }

      await HomeWidget.saveWidgetData<String>('hijri_date', hijriStr);
      await HomeWidget.saveWidgetData<String>('gregorian_date', gregorianStr);
      await HomeWidget.saveWidgetData<String>('tahajjud_time', tahajjudFormatted);
      await HomeWidget.saveWidgetData<String>('moon_phase', moonPhaseText);
      await HomeWidget.saveWidgetData<int>('moon_phase_index', moonPhaseIdx);
      await HomeWidget.saveWidgetData<String>('beed_status', beedStatusText);
      await HomeWidget.saveWidgetData<String>('qibla_heading', qiblaHeadingText);
      await HomeWidget.saveWidgetData<double>('qibla_angle', qiblaAngle);
      await HomeWidget.saveWidgetData<String>('daily_sunnah', dailySunnahText);

      // ==========================================
      // 5. Data for Widget 3: Smart Sebha Dial
      // ==========================================
      try {
        await prefs.reload();
      } catch (_) {}
      final todayStr =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final savedTasbeehDate = prefs.getString('DAILY_TASBEEH_DATE');
      final dailyTasbeeh = (savedTasbeehDate == null || savedTasbeehDate == todayStr)
          ? (prefs.getInt('DAILY_TASBEEH_COUNT') ?? 0)
          : 0;
      await HomeWidget.saveWidgetData<int>('sebha_daily_total', dailyTasbeeh);

      // Refresh all 3 widgets on Android
      await HomeWidget.updateWidget(name: androidWidgetName, iOSName: iOSWidgetName);
      await HomeWidget.updateWidget(name: androidHijriWidgetName);
      await HomeWidget.updateWidget(name: androidSebhaWidgetName);
    } catch (e) {
      debugPrint('Error updating HomeWidget data: $e');
    }
  }

  static double _calculateQibla(double lat, double lng) {
    const kaabaLat = 21.4225 * math.pi / 180.0;
    const kaabaLng = 39.8262 * math.pi / 180.0;
    final userLat = lat * math.pi / 180.0;
    final userLng = lng * math.pi / 180.0;

    final dLng = kaabaLng - userLng;
    final y = math.sin(dLng);
    final x = math.cos(userLat) * math.tan(kaabaLat) - math.sin(userLat) * math.cos(dLng);
    var qibla = math.atan2(y, x) * 180.0 / math.pi;
    if (qibla < 0) qibla += 360.0;
    return qibla;
  }

  static String _getCompassCardinal(double angle) {
    if (angle >= 337.5 || angle < 22.5) return 'شمالاً';
    if (angle >= 22.5 && angle < 67.5) return 'شمال شرق';
    if (angle >= 67.5 && angle < 112.5) return 'شرقاً';
    if (angle >= 112.5 && angle < 157.5) return 'جنوب شرق';
    if (angle >= 157.5 && angle < 202.5) return 'جنوباً';
    if (angle >= 202.5 && angle < 247.5) return 'جنوب غرب';
    if (angle >= 247.5 && angle < 292.5) return 'غرباً';
    return 'شمال غرب';
  }

  static String _getArabicDayName(int weekday) {
    switch (weekday) {
      case 1: return 'الاثنين';
      case 2: return 'الثلاثاء';
      case 3: return 'الأربعاء';
      case 4: return 'الخميس';
      case 5: return 'الجمعة';
      case 6: return 'السبت';
      case 7: return 'الأحد';
      default: return '';
    }
  }

  static String _getArabicMonthName(int month) {
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];
    if (month >= 1 && month <= 12) return months[month - 1];
    return '';
  }

  static String _getRawPrayerTime(PrayerTimesModel pTimes, String key) {
    switch (key.toLowerCase()) {
      case 'fajr': return pTimes.fajr;
      case 'sunrise': return pTimes.sunrise;
      case 'dhuhr': return pTimes.dhuhr;
      case 'asr': return pTimes.asr;
      case 'maghrib': return pTimes.maghrib;
      case 'isha': return pTimes.isha;
      default: return '--:--';
    }
  }

  static Future<List<WirdModel>> _loadCachedWirds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(cachedWirdsKey);
      if (raw != null) {
        final list = json.decode(raw) as List<dynamic>;
        return list.map((e) => WirdModel.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<void> syncWirdsFromCache(SharedPreferences prefs) async {
    try {
      final raw = prefs.getString(cachedWirdsKey);
      if (raw != null) {
        final list = json.decode(raw) as List<dynamic>;
        final wirds = list.map((e) => WirdModel.fromJson(e as Map<String, dynamic>)).toList();
        await updateWidgetData(wirds: wirds);
      }
    } catch (_) {}
  }
}
