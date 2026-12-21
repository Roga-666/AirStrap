import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:openstrap_edge/health/air_health_reader.dart';

HealthDataPoint point({
  String uuid = 'same',
  String source = googleHealthPackage,
  String sourceId = '',
  HealthPlatformType platform = HealthPlatformType.googleHealthConnect,
  int second = 0,
  num value = 72,
  HealthDataType type = HealthDataType.HEART_RATE,
}) {
  final date = DateTime.utc(2026, 12, 21, 8, 0, second);
  return HealthDataPoint(
    uuid: uuid,
    value: NumericHealthValue(numericValue: value),
    type: type,
    unit: HealthDataUnit.COUNT,
    dateFrom: date,
    dateTo: date,
    sourceId: sourceId,
    sourceName: source,
    sourceDeviceId: '',
    sourcePlatform: platform,
  );
}

void main() {
  test('requires Google Health data origin, not arbitrary app labels', () {
    expect(isGoogleHealthPoint(point()), isTrue);
    expect(isGoogleHealthPoint(point(source: 'Google Health',
        sourceId: googleHealthPackage)), isTrue);
    expect(isGoogleHealthPoint(point(source: 'Google Health')), isFalse);
    expect(isGoogleHealthPoint(point(source: 'another.app')), isFalse);
    expect(isGoogleHealthPoint(point(platform: HealthPlatformType.appleHealth)),
        isFalse);
  });

  test('does not count duplicate samples or discard distinct times in same record', () {
    final points = googleHealthPoints([
      point(),
      point(),
      point(second: 3),
      point(second: 4, source: 'other.app'),
    ], HealthDataType.HEART_RATE);
    expect(points, hasLength(2));
    expect(points.first.dateTo.second, 3);
  });

  test('does not fabricate readings from invalid or unrelated samples', () {
    expect(googleHealthPoints([
      point(value: double.nan),
      point(value: double.infinity),
      point(value: -3),
      point(value: 0),
      point(type: HealthDataType.STEPS),
    ], HealthDataType.HEART_RATE), isEmpty);
  });

  test('empty dataset is empty, not a zero reading', () {
    expect(googleHealthPoints([], HealthDataType.HEART_RATE), isEmpty);
  });
}
