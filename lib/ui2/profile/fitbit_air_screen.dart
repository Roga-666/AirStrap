// Experimental Android-only AirStrap Fitbit Air connection and data preview.
// Each Bluetooth operation is user-triggered and closes its link on completion.
// No settings writes or attempts to retrieve/acknowledge encrypted history.
import 'package:fitbit_air/fitbit_air.dart';
import 'package:flutter/material.dart';
import 'package:health/health.dart';

import '../../health/air_health_reader.dart';
import '../ui2.dart';

class FitbitAirScreen extends StatefulWidget {
  const FitbitAirScreen({super.key});

  @override
  State<FitbitAirScreen> createState() => _FitbitAirScreenState();
}

class _FitbitAirScreenState extends State<FitbitAirScreen> {
  bool _busy = false;
  String? _status;
  bool? _paired;
  AirDeviceInfo? _info;
  int? _battery;
  AirHeartRate? _heartRate;
  Map<HealthDataType, AirHealthResult>? _health;

  Future<void> _run(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      await operation();
    } on FitbitAirException catch (e) {
      if (mounted) {
        setState(() => _status = 'Bluetooth read failed (${e.code}). '
            'Keep the Air paired in Google Health, check Nearby devices '
            'permission, and retry once Google Health is idle.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _status = 'Read failed. Check permissions and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _detect() => _run(() async {
    setState(() {
      _paired = null;
      _info = null;
    });
    final paired = await FitbitAir.isAirPaired();
    if (!mounted) return;
    setState(() => _paired = paired);
    if (!paired) return;
    final info = await FitbitAir.readDeviceInfo();
    if (mounted) setState(() => _info = info);
  });

  Future<void> _readBattery() => _run(() async {
    setState(() => _battery = null);
    final result = await FitbitAir.readBattery();
    if (!mounted) return;
    setState(() {
      if (result.percent >= 0 && result.percent <= 100) {
        _battery = result.percent;
      } else {
        _status = 'The Air returned an invalid battery reading.';
      }
    });
  });

  Future<void> _readHeartRate() => _run(() async {
    setState(() => _heartRate = null);
    final result = await FitbitAir.readHeartRate();
    if (!mounted) return;
    setState(() {
      if (result.contactDetected != false && result.beatsPerMinute > 0) {
        _heartRate = result;
      } else {
        _status = 'No valid heart-rate sample. Wear the Air snugly and retry.';
      }
    });
  });

  Future<void> _readHealth() => _run(() async {
    setState(() => _health = null);
    final records = await AirHealthReader().readRecent();
    if (mounted) setState(() => _health = records);
  });

  String _dateTime(BuildContext context, DateTime date) {
    final local = date.toLocal();
    final format = MaterialLocalizations.of(context);
    return '${format.formatShortDate(local)} '
        '${format.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  String _value(HealthDataPoint p) {
    if (isAirSleepType(p.type)) {
      return '${p.dateTo.difference(p.dateFrom).inMinutes} min interval';
    }
    final v = p.value;
    if (v is NumericHealthValue) {
      return '${v.numericValue} ${p.unit.name}';
    }
    if (v is WorkoutHealthValue) {
      return v.workoutActivityType.name;
    }
    return 'Recorded interval';
  }

  Widget _healthRow(BuildContext c, HealthDataType type, AirHealthResult result) {
    final label = airHealthLabels[type]!;
    if (result.points.isEmpty) {
      return ListTile(
        title: Text(label),
        subtitle: Text(switch (result.status) {
          AirHealthReadStatus.available => 'No records',
          AirHealthReadStatus.noRecords => 'No Google Health records found',
          AirHealthReadStatus.notGranted => 'Read permission not granted',
          AirHealthReadStatus.failed => 'Read failed — retry',
        }),
      );
    }
    final latest = result.points.first;
    return ExpansionTile(
      title: Text(label),
      subtitle: Text('${result.points.length} records · Latest: ${_value(latest)}'),
      children: [
        for (final point in result.points.take(20))
          ListTile(
            dense: true,
            title: Text(_value(point)),
            subtitle: Text('${_dateTime(c, point.dateFrom)} — '
                '${_dateTime(c, point.dateTo)} · Google Health'),
          ),
        if (result.points.length > 20)
          const ListTile(subtitle: Text('Showing the latest 20 records.')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final firmware = _info?.firmware;
    return Scaffold(
      appBar: AppBar(title: const Text('Fitbit Air (experimental)')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Direct Bluetooth', style: F.over),
            const SizedBox(height: 8),
            const Text('Pair your Air in Google Health first. For live heart '
                'rate, enable Share heart rate in the Air settings in Google '
                'Health. These tests are read-only.'),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy ? null : _detect,
              child: const Text('Detect paired Air'),
            ),
            if (_paired != null)
              ListTile(
                title: Text(_paired! ? 'Paired Air found' : 'No paired Air found'),
                subtitle: _info == null ? null : Text(
                    'Model: ${_info!.model ?? _info!.name}\n'
                    'Firmware: ${firmware ?? 'Not reported'}'),
              ),
            if (firmware != null && !FitbitAir.testedFirmware.contains(firmware))
              const Text('Firmware not yet validated by the Bluetooth library.'),
            OutlinedButton(
              onPressed: _busy ? null : _readBattery,
              child: const Text('Read battery'),
            ),
            if (_battery != null)
              ListTile(
                title: const Text('Last battery reading'),
                trailing: Text('$_battery%'),
              ),
            OutlinedButton(
              onPressed: _busy ? null : _readHeartRate,
              child: const Text('Read one live heart-rate sample'),
            ),
            if (_heartRate != null)
              ListTile(
                title: Text('${_heartRate!.beatsPerMinute} bpm'),
                subtitle: Text('Received at ${_dateTime(context, _heartRate!.receivedAt)}'),
              ),
            const Divider(height: 32),
            const Text('Google Health via Health Connect', style: F.over),
            const SizedBox(height: 8),
            const Text('Sync in Google Health and allow it to write Health '
                'Connect data. AirStrap reads the last seven calendar days. '
                'This is app-attributed data; Google Health may combine multiple '
                'trackers. It does not drive recovery or strain yet.'),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: _busy ? null : _readHealth,
              child: const Text('Read or refresh health records'),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_status != null) ListTile(title: Text(_status!)),
            if (_health != null)
              for (final entry in _health!.entries)
                _healthRow(context, entry.key, entry.value),
            const SizedBox(height: 16),
            const Text('No data is transmitted by this screen. The preview '
                'is not persistent storage, and it is not intended for medical use.'),
          ],
        ),
      ),
    );
  }
}
