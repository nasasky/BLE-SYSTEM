import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/beacon.dart';
import '../models/position_fix.dart';

class LocationRepository extends ChangeNotifier {
  LocationRepository() : _ble = FlutterReactiveBle();

  final FlutterReactiveBle _ble;
  final Map<String, Beacon> _registry = {};
  final Map<String, _BeaconReading> _readings = {};
  StreamSubscription<Position>? _gpsSubscription;
  StreamSubscription<DiscoveredDevice>? _bleSubscription;
  StreamSubscription<BleStatus>? _bleStatusSubscription;

  PositionFix? fix;
  String status = '正在获取位置';
  String? errorMessage;
  bool bluetoothReady = false;
  bool scanning = false;

  int get detectedBeacons => _readings.length;
  int get configuredBeacons => _registry.length;

  Future<void> start() async {
    try {
      final raw = await rootBundle.loadString('assets/beacons.json');
      final rows = jsonDecode(raw) as List<dynamic>;
      for (final row in rows) {
        final beacon = Beacon.fromJson(row as Map<String, dynamic>);
        _registry[beacon.id.toLowerCase()] = beacon;
      }
    } catch (_) {
      errorMessage = '信标配置读取失败';
    }
    await _startGps();
    await _startBle();
    notifyListeners();
  }

  Future<void> _startGps() async {
    try {
      await _gpsSubscription?.cancel();
      if (!await Geolocator.isLocationServiceEnabled()) {
        status = '请开启手机定位服务';
        notifyListeners();
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        status = permission == LocationPermission.deniedForever
            ? '定位权限已关闭，请在设置中开启'
            : '需要定位权限才能显示当前位置';
        notifyListeners();
        return;
      }

      _gpsSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            ),
          ).listen(
            (position) {
              if (position.accuracy.isFinite && position.latitude.isFinite) {
                if (_hasFreshIndoorReadings()) return;
                fix = PositionFix(
                  point: LatLng(position.latitude, position.longitude),
                  source: PositionSource.gps,
                  accuracyMeters: position.accuracy,
                  updatedAt: position.timestamp,
                );
                status = 'GPS 定位正常';
                errorMessage = null;
                notifyListeners();
              }
            },
            onError: (Object error) {
              status = 'GPS 暂不可用';
              errorMessage = error.toString();
              notifyListeners();
            },
          );
    } catch (error) {
      status = 'GPS 启动失败';
      errorMessage = error.toString();
      notifyListeners();
    }
  }

  Future<void> _startBle() async {
    await _bleSubscription?.cancel();
    await _bleStatusSubscription?.cancel();
    _bleStatusSubscription = _ble.statusStream.listen((value) {
      bluetoothReady = value == BleStatus.ready;
      if (!bluetoothReady) {
        status = value == BleStatus.unauthorized ? '请允许蓝牙权限' : '蓝牙未就绪';
      }
      notifyListeners();
    });
    if (_registry.isEmpty) {
      if (status != '请开启手机定位服务') {
        status = 'GPS 已启用 · 尚未配置室内信标';
      }
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final permissions = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request();
      if (permissions.values.any((value) => !value.isGranted)) {
        status = '请允许蓝牙权限以扫描室内信标';
        return;
      }
    }
    _bleSubscription = _ble
        .scanForDevices(withServices: const [], scanMode: ScanMode.lowLatency)
        .listen(
          (device) {
            final beacon = _registry.values.cast<Beacon?>().firstWhere(
              (item) =>
                  item != null &&
                  (item.advertisedName != null
                      ? item.advertisedName!.toLowerCase() ==
                            device.name.toLowerCase()
                      : item.id.toLowerCase() == device.id.toLowerCase()),
              orElse: () => null,
            );
            if (beacon == null) return;
            _readings[beacon.id.toLowerCase()] = _BeaconReading(
              beacon: beacon,
              rssi: device.rssi,
              seenAt: DateTime.now(),
            );
            _tryIndoorEstimate();
            notifyListeners();
          },
          onError: (Object error) {
            status = 'BLE 扫描暂不可用';
            errorMessage = error.toString();
            scanning = false;
            notifyListeners();
          },
        );
    scanning = true;
  }

  void _tryIndoorEstimate() {
    final now = DateTime.now();
    _readings.removeWhere(
      (_, reading) => now.difference(reading.seenAt).inSeconds > 12,
    );
    final active = _readings.values
        .where((reading) => now.difference(reading.seenAt).inSeconds <= 12)
        .toList();
    if (active.length < 3) return;

    var totalWeight = 0.0;
    var lat = 0.0;
    var lng = 0.0;
    for (final reading in active) {
      final distance = math
          .pow(10, (reading.beacon.txPower - reading.rssi) / 20)
          .toDouble();
      final weight = 1 / math.max(distance * distance, 1);
      totalWeight += weight;
      lat += reading.beacon.latitude * weight;
      lng += reading.beacon.longitude * weight;
    }
    final confidence = (active.length / 5).clamp(0.35, 0.9).toDouble();
    fix = PositionFix(
      point: LatLng(lat / totalWeight, lng / totalWeight),
      source: PositionSource.ble,
      accuracyMeters: math.max(8, 28 / active.length),
      updatedAt: now,
      confidence: confidence,
      beaconCount: active.length,
    );
    status = '室内信标估算';
  }

  bool _hasFreshIndoorReadings() {
    final now = DateTime.now();
    return _readings.values
            .where((reading) => now.difference(reading.seenAt).inSeconds <= 12)
            .length >=
        3;
  }

  Future<void> refresh() async {
    await resume();
  }

  Future<void> resume() async {
    await _startGps();
    await _startBle();
  }

  @override
  void dispose() {
    _gpsSubscription?.cancel();
    _bleSubscription?.cancel();
    _bleStatusSubscription?.cancel();
    super.dispose();
  }
}

class _BeaconReading {
  const _BeaconReading({
    required this.beacon,
    required this.rssi,
    required this.seenAt,
  });

  final Beacon beacon;
  final int rssi;
  final DateTime seenAt;
}
