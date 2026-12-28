import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/services/prayer_times_service.dart';
import '../../services/notification_service.dart';
import '../../../../core/services/general_dhikr_service.dart';
import '../../../../core/services/hadith_treasures_service.dart';
import '../../../../core/services/sunnah_reminders_service.dart';
import '../../../../core/services/wird_widget_service.dart';
import 'prayer_times_state.dart';

class PrayerTimesCubit extends Cubit<PrayerTimesState> {
  final PrayerTimesService _service;
  Timer? _countdownTimer;
  String? _loadedDateStr;
  bool _isReloadingForNewDay = false;

  PrayerTimesCubit({required PrayerTimesService service})
      : _service = service,
        super(PrayerTimesInitial());

  PrayerTimesService get service => _service;

  String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> loadPrayerTimes({bool forceRefresh = false}) async {
    if (isClosed) return;
    emit(PrayerTimesLoading());
    try {
      final timings = await _service.getTodayTimings(forceRefresh: forceRefresh);
      if (isClosed) return;
      _loadedDateStr = _formatDate(DateTime.now());
      final next = timings.getNextPrayer();

      final azanEnabled = _service.isAzanEnabled;
      final preAlertEnabled = _service.isPreAlertEnabled;

      // Schedule notifications for today's prayers and user's configured pre-alert minutes
      NotificationService.instance.scheduleDailyPrayers(
        timings: timings,
        enableAzan: azanEnabled,
        enablePreAlert: preAlertEnabled,
        preAlertMinutes: _service.preAlertMinutes,
        prayerService: _service,
      );

      // Schedule default Friday Salawat & optional General Dhikr reminders
      unawaited(GeneralDhikrService.instance.load().then((dhikrConfig) {
        return NotificationService.instance.scheduleGeneralDhikrReminders(
          dhikrConfig,
          upcomingPrayerTimes: [
            timings.getPrayerDateTime('fajr'),
            timings.getPrayerDateTime('dhuhr'),
            timings.getPrayerDateTime('asr'),
            timings.getPrayerDateTime('maghrib'),
            timings.getPrayerDateTime('isha'),
          ],
        );
      }));

      // Schedule Sunnah (Mon/Thu, White Days, Friday Eve/Kahf, Suhoor) reminders
      unawaited(SunnahRemindersService.instance.load().then((sunnahConfig) {
        return NotificationService.instance.scheduleSunnahAndTrackingReminders(
          sunnahConfig,
          fajrTime: timings.getPrayerDateTime('fajr'),
          maghribTime: timings.getPrayerDateTime('maghrib'),
        );
      }));

      // Schedule Hadith Treasures (before sunrise/sunset, before sleep, daily rotating)
      unawaited(HadithTreasuresService.instance.load().then((hadithConfig) {
        return NotificationService.instance.scheduleHadithTreasuresReminders(
          hadithConfig,
          fajrTime: timings.getPrayerDateTime('fajr'),
          maghribTime: timings.getPrayerDateTime('maghrib'),
        );
      }));

      if (isClosed) return;
      emit(PrayerTimesLoaded(
        timings: timings,
        nextPrayer: next,
        remaining: next.remaining,
        enableAzan: azanEnabled,
        enablePreAlert: preAlertEnabled,
        enabledAzanPrayers: _service.enabledAzanPrayers,
      ));

      WirdWidgetService.updateWidgetData(prayerTimes: timings);

      _startTimer();
    } catch (e) {
      if (isClosed) return;
      emit(PrayerTimesError('تعذر جلب مواقيت الصلاة: ${e.toString()}'));
    }
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      final currentState = state;
      if (currentState is PrayerTimesLoaded) {
        final now = DateTime.now();
        final todayStr = _formatDate(now);
        if (_loadedDateStr != null && todayStr != _loadedDateStr && !_isReloadingForNewDay) {
          _isReloadingForNewDay = true;
          unawaited(
            loadPrayerTimes(forceRefresh: true).whenComplete(() {
              _isReloadingForNewDay = false;
            }),
          );
          return;
        }
        final next = currentState.timings.getNextPrayer(now);
        final rem = next.targetDateTime.difference(now);

        if (isClosed) return;
        emit(currentState.copyWith(
          nextPrayer: next,
          remaining: rem.isNegative ? Duration.zero : rem,
        ));
      }
    });
  }

  Future<void> syncFromBackendAndReload() async {
    final updated = await _service.fetchSettingsFromBackend();
    if (updated) {
      await loadPrayerTimes(forceRefresh: true);
    }
  }

  Future<void> toggleAzan() async {
    final currentState = state;
    if (currentState is PrayerTimesLoaded) {
      final newVal = !currentState.enableAzan;
      await _service.saveAzanEnabled(newVal);
      if (isClosed) return;
      emit(currentState.copyWith(enableAzan: newVal));
      await NotificationService.instance.scheduleDailyPrayers(
        timings: currentState.timings,
        enableAzan: newVal,
        enablePreAlert: currentState.enablePreAlert,
        preAlertMinutes: _service.preAlertMinutes,
        prayerService: _service,
      );
      unawaited(_service.syncSettingsToBackend());
    }
  }

  Future<void> togglePrayerAzan(String prayerKey) async {
    final newVal = !_service.isAzanEnabledForPrayer(prayerKey);
    await _service.saveAzanEnabledForPrayer(prayerKey, newVal);
    if (isClosed) return;

    final currentState = state;
    if (currentState is PrayerTimesLoaded) {
      emit(currentState.copyWith(enabledAzanPrayers: _service.enabledAzanPrayers));
      await NotificationService.instance.scheduleDailyPrayers(
        timings: currentState.timings,
        enableAzan: currentState.enableAzan,
        enablePreAlert: currentState.enablePreAlert,
        preAlertMinutes: _service.preAlertMinutes,
        prayerService: _service,
      );
      unawaited(_service.syncSettingsToBackend());
    }
  }

  Future<void> togglePreAlert() async {
    final currentState = state;
    if (currentState is PrayerTimesLoaded) {
      final newVal = !currentState.enablePreAlert;
      await _service.savePreAlertEnabled(newVal);
      if (isClosed) return;
      emit(currentState.copyWith(enablePreAlert: newVal));
      await NotificationService.instance.scheduleDailyPrayers(
        timings: currentState.timings,
        enableAzan: currentState.enableAzan,
        enablePreAlert: newVal,
        preAlertMinutes: _service.preAlertMinutes,
        prayerService: _service,
      );
      unawaited(_service.syncSettingsToBackend());
    }
  }

  Future<void> updatePreAlertMinutes(int minutes) async {
    await _service.savePreAlertMinutes(minutes);
    if (isClosed) return;
    final currentState = state;
    if (currentState is PrayerTimesLoaded) {
      await NotificationService.instance.scheduleDailyPrayers(
        timings: currentState.timings,
        enableAzan: currentState.enableAzan,
        enablePreAlert: currentState.enablePreAlert,
        preAlertMinutes: _service.preAlertMinutes,
        prayerService: _service,
      );
    }
    unawaited(_service.syncSettingsToBackend());
  }

  Future<void> updateCityAndCountry({
    required String city,
    required String country,
    int? method,
    double? latitude,
    double? longitude,
    bool useGps = false,
    String? fullAddress,
  }) async {
    await _service.saveLocationPreferences(
      city: city,
      country: country,
      method: method,
      latitude: latitude,
      longitude: longitude,
      useGps: useGps,
      fullAddress: fullAddress,
    );
    await loadPrayerTimes(forceRefresh: true);
    unawaited(_service.syncSettingsToBackend());
  }

  Future<void> updateAzanVoice(String voiceKey) async {
    await _service.saveAzanVoice(voiceKey);
    await _service.saveCustomAzan(path: null, name: null);
    await NotificationService.instance.syncPrayerSoundConfigs(prayerService: _service);
    unawaited(_service.syncSettingsToBackend());
  }

  Future<void> updatePreSound(String soundKey) async {
    await _service.savePreSound(soundKey);
    await _service.saveCustomPreSound(path: null, name: null);
    await NotificationService.instance.syncPrayerSoundConfigs(prayerService: _service);
    unawaited(_service.syncSettingsToBackend());
  }

  Future<void> updateCustomAzan({String? path, String? name}) async {
    await _service.saveCustomAzan(path: path, name: name);
    await NotificationService.instance.syncPrayerSoundConfigs(prayerService: _service);
    if (path != null && path.isNotEmpty) {
      unawaited(_service.uploadCustomAudioToBackend(
        slot: 'azan',
        filePath: path,
        fileName: name ?? 'custom_azan.mp3',
      ));
    } else {
      unawaited(_service.syncSettingsToBackend());
    }
  }

  Future<void> updateCustomPreSound({String? path, String? name}) async {
    await _service.saveCustomPreSound(path: path, name: name);
    await NotificationService.instance.syncPrayerSoundConfigs(prayerService: _service);
    if (path != null && path.isNotEmpty) {
      unawaited(_service.uploadCustomAudioToBackend(
        slot: 'pre',
        filePath: path,
        fileName: name ?? 'custom_pre.mp3',
      ));
    } else {
      unawaited(_service.syncSettingsToBackend());
    }
  }

  Future<void> updateBehaviorSettings({
    required bool ringOnSilent,
    required bool flipToSilence,
  }) async {
    await _service.saveRingOnSilentEnabled(ringOnSilent);
    await _service.saveFlipToSilenceEnabled(flipToSilence);
    await NotificationService.instance.syncPrayerSoundConfigs(prayerService: _service);
    unawaited(_service.syncSettingsToBackend());
  }

  @override
  Future<void> close() {
    _countdownTimer?.cancel();
    return super.close();
  }
}
