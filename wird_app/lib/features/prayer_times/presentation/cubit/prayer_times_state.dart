import 'package:equatable/equatable.dart';
import '../../data/models/prayer_times_model.dart';

abstract class PrayerTimesState extends Equatable {
  const PrayerTimesState();

  @override
  List<Object?> get props => [];
}

class PrayerTimesInitial extends PrayerTimesState {}

class PrayerTimesLoading extends PrayerTimesState {}

class PrayerTimesLoaded extends PrayerTimesState {
  final PrayerTimesModel timings;
  final NextPrayerInfo nextPrayer;
  final Duration remaining;
  final bool enableAzan;
  final bool enablePreAlert;
  final Map<String, bool> enabledAzanPrayers;

  static const Map<String, bool> defaultEnabledAzanPrayers = {
    'fajr': true,
    'dhuhr': true,
    'asr': true,
    'maghrib': true,
    'isha': true,
  };

  const PrayerTimesLoaded({
    required this.timings,
    required this.nextPrayer,
    required this.remaining,
    this.enableAzan = true,
    this.enablePreAlert = true,
    this.enabledAzanPrayers = defaultEnabledAzanPrayers,
  });

  PrayerTimesLoaded copyWith({
    PrayerTimesModel? timings,
    NextPrayerInfo? nextPrayer,
    Duration? remaining,
    bool? enableAzan,
    bool? enablePreAlert,
    Map<String, bool>? enabledAzanPrayers,
  }) {
    return PrayerTimesLoaded(
      timings: timings ?? this.timings,
      nextPrayer: nextPrayer ?? this.nextPrayer,
      remaining: remaining ?? this.remaining,
      enableAzan: enableAzan ?? this.enableAzan,
      enablePreAlert: enablePreAlert ?? this.enablePreAlert,
      enabledAzanPrayers: enabledAzanPrayers ?? this.enabledAzanPrayers,
    );
  }

  @override
  List<Object?> get props => [
        timings,
        nextPrayer,
        remaining.inSeconds,
        enableAzan,
        enablePreAlert,
        enabledAzanPrayers,
      ];
}

class PrayerTimesError extends PrayerTimesState {
  final String message;

  const PrayerTimesError(this.message);

  @override
  List<Object?> get props => [message];
}
