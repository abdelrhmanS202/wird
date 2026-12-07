import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/services/prayer_times_service.dart';
import '../../services/notification_service.dart';
import '../../../../core/services/wird_widget_service.dart';
import 'prayer_times_state.dart';

class PrayerTimesCubit extends Cubit<PrayerTimesState> {
  final PrayerTimesService _service;
  Timer? _countdownTimer;

  PrayerTimesCubit({required PrayerTimesService service})
      : _service = service,
        super(PrayerTimesInitial());

  PrayerTimesService get service => _service;

  Future<void> loadPrayerTimes({bool forceRefresh = false}) async {
    emit(PrayerTimesLoading());
    try {
      final timings = await _service.getTodayTimings(forceRefresh: forceRefresh);
      final next = timings.getNextPrayer();

      final azanEnabled = _service.isAzanEnabled;
      final preAlertEnabled = _service.isPreAlertEnabled;

      // Schedule notifications for today's prayers and 15-minute reminders
      NotificationService.instance.scheduleDailyPrayers(
        timings: timings,
        enableAzan: azanEnabled,
        enablePreAlert: preAlertEnabled,
        preAlertMinutes: 15,
        prayerService: _service,
      );

      emit(PrayerTimesLoaded(
        timings: timings,
        nextPrayer: next,
        remaining: next.remaining,
        enableAzan: azanEnabled,
        enablePreAlert: preAlertEnabled,
      ));

      WirdWidgetService.updateWidgetData(prayerTimes: timings);

      _startTimer();
    } catch (e) {
      emit(PrayerTimesError('تعذر جلب مواقيت الصلاة: ${e.toString()}'));
    }
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final currentState = state;
      if (currentState is PrayerTimesLoaded) {
        final now = DateTime.now();
        final next = currentState.timings.getNextPrayer(now);
        final rem = next.targetDateTime.difference(now);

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
      emit(currentState.copyWith(enableAzan: newVal));
      await NotificationService.instance.scheduleDailyPrayers(
        timings: currentState.timings,
        enableAzan: newVal,
        enablePreAlert: currentState.enablePreAlert,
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
      emit(currentState.copyWith(enablePreAlert: newVal));
      await NotificationService.instance.scheduleDailyPrayers(
        timings: currentState.timings,
        enableAzan: currentState.enableAzan,
        enablePreAlert: newVal,
        prayerService: _service,
      );
      unawaited(_service.syncSettingsToBackend());
    }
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
