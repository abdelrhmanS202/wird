import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/services/prayer_times_service.dart';
import '../../services/notification_service.dart';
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

      // Schedule notifications for today's prayers and 15-minute reminders
      NotificationService.instance.scheduleDailyPrayers(
        timings: timings,
        enableAzan: true,
        enablePreAlert: true,
        preAlertMinutes: 15,
      );

      emit(PrayerTimesLoaded(
        timings: timings,
        nextPrayer: next,
        remaining: next.remaining,
      ));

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

  Future<void> toggleAzan() async {
    final currentState = state;
    if (currentState is PrayerTimesLoaded) {
      final newVal = !currentState.enableAzan;
      emit(currentState.copyWith(enableAzan: newVal));
      NotificationService.instance.scheduleDailyPrayers(
        timings: currentState.timings,
        enableAzan: newVal,
        enablePreAlert: currentState.enablePreAlert,
      );
    }
  }

  Future<void> togglePreAlert() async {
    final currentState = state;
    if (currentState is PrayerTimesLoaded) {
      final newVal = !currentState.enablePreAlert;
      emit(currentState.copyWith(enablePreAlert: newVal));
      NotificationService.instance.scheduleDailyPrayers(
        timings: currentState.timings,
        enableAzan: currentState.enableAzan,
        enablePreAlert: newVal,
      );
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
  }

  Future<void> updateAzanVoice(String voiceKey) async {
    await _service.saveAzanVoice(voiceKey);
  }

  Future<void> updatePreSound(String soundKey) async {
    await _service.savePreSound(soundKey);
  }

  @override
  Future<void> close() {
    _countdownTimer?.cancel();
    return super.close();
  }
}
