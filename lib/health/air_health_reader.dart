// AirStrap's initial, read-only Fitbit/Google Health bridge.
// Health Connect's app attribution identifies Google Health, not necessarily
// one physical tracker. Do not feed these records to native-band derivation.
//
// Deliberately no writes, raw offload ACKs, persistent keys or background tasks.
import 'package:health/health.dart';

const googleHealthPackage = 'com.fitbit.FitbitMobile';

const airHealthLabels = <HealthDataType, String>{
  HealthDataType.HEART_RATE: 'Heart rate',
  HealthDataType.RESTING_HEART_RATE: 'Resting heart rate',
  HealthDataType.HEART_RATE_VARIABILITY_RMSSD: 'HRV (RMSSD)',
  HealthDataType.RESPIRATORY_RATE: 'Breathing rate',
  HealthDataType.STEPS: 'Steps (individual intervals)',
  HealthDataType.DISTANCE_DELTA: 'Distance (individual intervals)',
  HealthDataType.TOTAL_CALORIES_BURNED: 'Energy (individual intervals)',
  HealthDataType.SLEEP_IN_BED: 'Sleep session / time in bed',
  HealthDataType.SLEEP_ASLEEP: 'Sleep (unspecified stage)',
  HealthDataType.SLEEP_LIGHT: 'Light sleep',
  HealthDataType.SLEEP_DEEP: 'Deep sleep',
  HealthDataType.SLEEP_REM: 'REM sleep',
  HealthDataType.SLEEP_AWAKE: 'Awake during sleep',
  HealthDataType.WORKOUT: 'Workouts',
};

/// Health Connect currently puts its data-origin package in sourceName;
/// some versions also supply sourceId. Match exact package names, not broad
/// brand substrings, and do not accept another app just named "Fitbit".
bool isGoogleHealthPoint(HealthDataPoint p) =>
    p.sourcePlatform == HealthPlatformType.googleHealthConnect &&
    (p.sourceName == googleHealthPackage || p.sourceId == googleHealthPackage);

bool isAirSleepType(HealthDataType type) => const {
  HealthDataType.SLEEP_IN_BED,
  HealthDataType.SLEEP_ASLEEP,
  HealthDataType.SLEEP_LIGHT,
  HealthDataType.SLEEP_DEEP,
  HealthDataType.SLEEP_REM,
  HealthDataType.SLEEP_AWAKE,
}.contains(type);

/// Keep actual records and timestamps; don't collapse sampled HR records by
/// UUID alone (multiple sample points can share a Health Connect record ID).
/// No sums across overlapping steps/sleep intervals in this first preview.
List<HealthDataPoint> googleHealthPoints(
  Iterable<HealthDataPoint> points,
  HealthDataType type,
) {
  final seen = <(String, int, int, String, String)>{};
  final out = <HealthDataPoint>[];
  for (final p in points) {
    if (p.type != type || !isGoogleHealthPoint(p)) continue;
    if (p.dateTo.isBefore(p.dateFrom)) continue;
    final value = p.value;
    if (isAirSleepType(type)) {
      if (!p.dateTo.isAfter(p.dateFrom)) continue;
    } else if (type == HealthDataType.WORKOUT) {
      if (value is! WorkoutHealthValue || !p.dateTo.isAfter(p.dateFrom)) {
        continue;
      }
    } else {
      if (value is! NumericHealthValue ||
          !value.numericValue.isFinite ||
          value.numericValue < 0) {
        continue;
      }
      if (value.numericValue == 0 &&
          const {
            HealthDataType.HEART_RATE,
            HealthDataType.RESTING_HEART_RATE,
            HealthDataType.RESPIRATORY_RATE,
          }.contains(type)) {
        continue;
      }
    }
    final entry = (
      p.uuid,
      p.dateFrom.millisecondsSinceEpoch,
      p.dateTo.millisecondsSinceEpoch,
      value is NumericHealthValue
          ? value.numericValue.toString()
          : value is WorkoutHealthValue
          ? value.workoutActivityType.name
          : '',
      p.unit.name,
    );
    if (seen.add(entry)) out.add(p);
  }
  out.sort((a, b) => b.dateTo.compareTo(a.dateTo));
  return List.unmodifiable(out);
}

enum AirHealthReadStatus { available, noRecords, notGranted, failed }

class AirHealthResult {
  const AirHealthResult(this.status, [this.points = const []]);
  final AirHealthReadStatus status;
  final List<HealthDataPoint> points;
}

class AirHealthReader {
  AirHealthReader({Health? health}) : _health = health ?? Health();
  final Health _health;

  /// Explicit foreground user action. Ask only for READ and preserve partial
  /// grants: a refusal for sleep must not hide the heart rate the user allowed.
  Future<Map<HealthDataType, AirHealthResult>> readRecent({
    DateTime? now,
  }) async {
    await _health.configure();
    final types = airHealthLabels.keys.toList(growable: false);
    final access = List.filled(types.length, HealthDataAccess.READ);
    if (await _health.hasPermissions(types, permissions: access) != true) {
      await _health.requestAuthorization(types, permissions: access);
    }
    final end = now ?? DateTime.now();
    final local = end.toLocal();
    final start = DateTime(local.year, local.month, local.day - 6);
    final results = <HealthDataType, AirHealthResult>{};
    for (final t in types) {
      try {
        final allowed = await _health.hasPermissions(
          [t],
          permissions: [HealthDataAccess.READ],
        );
        if (allowed != true) {
          results[t] = const AirHealthResult(AirHealthReadStatus.notGranted);
          continue;
        }
        final points = googleHealthPoints(
          await _health.getHealthDataFromTypes(
            types: [t],
            startTime: start,
            endTime: end,
          ),
          t,
        );
        results[t] = AirHealthResult(
          points.isEmpty ? AirHealthReadStatus.noRecords
              : AirHealthReadStatus.available,
          points,
        );
      } catch (_) {
        // No raw exception or personal health data is logged.
        results[t] = const AirHealthResult(AirHealthReadStatus.failed);
      }
    }
    return Map.unmodifiable(results);
  }
}
