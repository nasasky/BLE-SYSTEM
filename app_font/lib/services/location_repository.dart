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
import 'api_client.dart';
import 'push_service.dart';

class LocationRepository extends ChangeNotifier {
  LocationRepository() : _ble = FlutterReactiveBle();

  final FlutterReactiveBle _ble;
  final Map<String, Beacon> _registry = {};
  final Map<String, _BeaconReading> _readings = {};
  final Map<String, DiscoveredBeaconItem> _nearby = {};
  final Map<String, DateTime> _lastCheckinAttempt = {};
  final Map<String, _BeaconReportState> _lastReports = {};
  final List<PositionFix> _uploadQueue = [];
  Timer? _uploadTimer;
  Timer? _nearbyNotifyTimer;
  Timer? _observeTimer;
  bool _nearbyDirty = false;
  StreamSubscription<Position>? _gpsSubscription;
  StreamSubscription<DiscoveredDevice>? _bleSubscription;
  StreamSubscription<BleStatus>? _bleStatusSubscription;

  PositionFix? fix;
  String status = '正在获取位置';
  String? errorMessage;
  bool bluetoothReady = false;
  bool bluetoothPermissionGranted = false;
  bool scanning = false;
  bool notificationGranted = false;

  int get detectedBeacons => _readings.length;
  int get configuredBeacons => _registry.length;
  DiscoveredBeaconItem? findNearbyById(String id) => _nearby[id.toLowerCase()];

  Beacon? findRegisteredBeacon(DiscoveredBeaconItem item) {
    return _registry.values.cast<Beacon?>().firstWhere(
      (b) =>
          b != null &&
          ((b.advertisedName != null && b.advertisedName!.isNotEmpty)
              ? b.advertisedName!.toLowerCase() == item.name.toLowerCase()
              : b.id.toLowerCase() == item.id.toLowerCase()),
      orElse: () => null,
    );
  }

  List<DiscoveredBeaconItem> get nearbyDevices {
    final now = DateTime.now();
    _nearby.removeWhere(
      (_, item) => now.difference(item.seenAt).inSeconds > 20,
    );
    // Sort closest first using quantized distance buckets (registered first)
    // so nearby devices stay at the top without micro-jitter swapping.
    final items = _nearby.values.toList()
      ..sort((a, b) {
        if (a.isRegistered != b.isRegistered) {
          return a.isRegistered ? -1 : 1;
        }
        final da = _estimatedDistanceBucket(a);
        final db = _estimatedDistanceBucket(b);
        if (da != db) {
          return da.compareTo(db);
        }
        return a.firstSeenAt.compareTo(b.firstSeenAt);
      });
    return items;
  }

  int _estimatedDistanceBucket(DiscoveredBeaconItem item) {
    final tx = item.measuredTxPower ?? -59;
    // Indoor path-loss exponent n = 2.5 (divisor = 25) is more realistic than free-space 20.
    final dist = math.pow(10, (tx - item.rssi) / 25).toDouble();
    // Quantize to 1-meter buckets to avoid constant row swapping from jitter.
    return dist.round();
  }

  Future<void> start() async {
    await _loadBeacons();
    ApiClient.instance.syncDeviceInfo().catchError((_) {});
    PushService.instance.init().catchError((_) {});
    _uploadTimer?.cancel();
    _uploadTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _flushUploads(),
    );
    _nearbyNotifyTimer?.cancel();
    _nearbyNotifyTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (_nearbyDirty) {
        _nearbyDirty = false;
        notifyListeners();
      }
    });
    _observeTimer?.cancel();
    _observeTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _flushBeaconObservations(),
    );
    await _startGps();
    await _startBle();
    await _initNotificationPermission();
    notifyListeners();
  }

  Future<void> reloadBeacons() async {
    await _loadBeacons();
    // Refresh registration flags on currently visible nearby items immediately.
    _nearby.updateAll((key, item) {
      final matched = findRegisteredBeacon(item);
      return DiscoveredBeaconItem(
        id: item.id,
        name: item.name,
        rssi: item.rssi,
        seenAt: item.seenAt,
        firstSeenAt: item.firstSeenAt,
        isRegistered: matched != null,
        registeredName: matched?.name,
        iBeaconUuid: item.iBeaconUuid,
        major: item.major,
        minor: item.minor,
        measuredTxPower: item.measuredTxPower,
        uidNamespace: item.uidNamespace,
        uidInstance: item.uidInstance,
        batteryMv: item.batteryMv,
        temperatureC: item.temperatureC,
        advCount: item.advCount,
        uptimeSeconds: item.uptimeSeconds,
        serviceUuids: item.serviceUuids,
        manufacturerHex: item.manufacturerHex,
        connectable: item.connectable,
      );
    });
    _readings.removeWhere((k, _) => !_registry.containsKey(k));
    notifyListeners();
  }

  Future<void> bindBeacon({
    required String deviceId,
    required String name,
    String advertisedName = '',
    int venueId = 0,
    required double latitude,
    required double longitude,
    int txPower = -59,
  }) async {
    await ApiClient.instance.bindBeacon(
      deviceId: deviceId,
      name: name,
      advertisedName: advertisedName,
      venueId: venueId,
      latitude: latitude,
      longitude: longitude,
      txPower: txPower,
    );
    await reloadBeacons();
  }

  Future<void> unbindBeacon(String deviceId) async {
    await ApiClient.instance.unbindBeacon(deviceId);
    await reloadBeacons();
  }

  Future<void> _loadBeacons() async {
    _registry.clear();
    await ApiClient.instance.ensureLoaded();
    if (ApiClient.instance.isLoggedIn) {
      try {
        final cloudBeacons = await ApiClient.instance.fetchBeacons();
        for (final beacon in cloudBeacons) {
          _registry[beacon.id.toLowerCase()] = beacon;
        }
        return;
      } catch (_) {
        // Fallback to local asset if server is unreachable.
      }
    }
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
  }

  void _enqueueFix(PositionFix next) {
    if (!ApiClient.instance.isLoggedIn) return;
    _uploadQueue.add(next);
    if (_uploadQueue.length >= 10) {
      _flushUploads();
    }
  }

  Future<void> _flushUploads() async {
    if (!ApiClient.instance.isLoggedIn || _uploadQueue.isEmpty) return;
    final batch = List<PositionFix>.from(_uploadQueue);
    _uploadQueue.clear();
    try {
      await ApiClient.instance.uploadLocations(batch);
    } catch (_) {
      // Keep points for retry on next tick, capped to avoid unbounded growth.
      if (_uploadQueue.length < 100) {
        _uploadQueue.insertAll(0, batch);
      }
    }
  }

  Future<void> _flushBeaconObservations() async {
    if (!ApiClient.instance.isLoggedIn) return;
    final now = DateTime.now();
    final observed = <Map<String, dynamic>>[];

    for (final item in _nearby.values) {
      if (!item.isRegistered || now.difference(item.seenAt).inSeconds > 15) {
        continue;
      }
      final registered = findRegisteredBeacon(item);
      final devId = registered?.id ?? item.id;
      final key = devId.toLowerCase();
      final prev = _lastReports[key];

      String? reason;
      if (prev == null || now.difference(prev.reportedAt).inSeconds > 60) {
        reason = 'first_seen';
      } else if (now.difference(prev.reportedAt).inSeconds >= 5 &&
          (item.rssi - prev.rssi).abs() >= 5) {
        reason = 'signal_change';
      } else if (now.difference(prev.reportedAt).inSeconds >= 30) {
        reason = 'heartbeat';
      }
      if (reason == null) continue;

      final rawTx = registered?.txPower ?? item.measuredTxPower ?? -59;
      final tx = (rawTx >= -95 && rawTx <= -40) ? rawTx : -59;
      final distance = math
          .pow(10, (tx - item.rssi) / 25)
          .toDouble()
          .clamp(0.1, 99.9);

      final currentFix = fix;
      observed.add(<String, dynamic>{
        'device_id': devId,
        'rssi': item.rssi,
        'distance_m': double.parse(distance.toStringAsFixed(1)),
        'reason': reason,
        if (currentFix != null) ...{
          'latitude': currentFix.point.latitude,
          'longitude': currentFix.point.longitude,
          'accuracy': currentFix.accuracyMeters,
        },
        if (item.batteryMv != null) 'battery_mv': item.batteryMv,
        if (item.temperatureC != null) 'temperature_c': item.temperatureC,
      });
      _lastReports[key] = _BeaconReportState(
        rssi: item.rssi,
        reportedAt: now,
      );
    }

    if (observed.isEmpty) return;
    try {
      await ApiClient.instance.reportBeaconObservations(observed);
    } catch (_) {
      // Allow retry on next 5s tick if network failed.
      for (final o in observed) {
        _lastReports.remove((o['device_id'] as String).toLowerCase());
      }
    }
  }

  Future<void> _maybeAutoCheckin(
    String deviceId,
    int rssi,
    DateTime now,
  ) async {
    if (!ApiClient.instance.isLoggedIn || rssi < -85) return;
    final key = deviceId.toLowerCase();
    final last = _lastCheckinAttempt[key];
    if (last != null && now.difference(last).inSeconds < 60) return;
    _lastCheckinAttempt[key] = now;
    try {
      final res = await ApiClient.instance.autoPatrolCheckin(
        deviceId: deviceId,
        rssi: rssi,
      );
      if (res['matched'] == true) {
        status = '已自动巡检打卡：${res['point_name'] ?? deviceId}';
        notifyListeners();
      }
    } catch (_) {
      // Retry on next 60s window.
    }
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
                final prev = fix;
                if (prev != null &&
                    prev.source == PositionSource.gps &&
                    position.accuracy > 100 &&
                    prev.accuracyMeters < 30 &&
                    DateTime.now().difference(prev.updatedAt).inSeconds < 15) {
                  return;
                }
                fix = PositionFix(
                  point: LatLng(position.latitude, position.longitude),
                  source: PositionSource.gps,
                  accuracyMeters: position.accuracy,
                  updatedAt: position.timestamp,
                );
                _enqueueFix(fix!);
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
    final granted = await _ensureBluetoothPermissions();
    if (!granted) {
      status = '请允许蓝牙权限以扫描室内信标';
      return;
    }
    if (_registry.isEmpty && status != '请开启手机定位服务') {
      status = 'GPS 已启用 · 正在扫描附近蓝牙';
    }
    _bleSubscription = _ble
        .scanForDevices(withServices: const [], scanMode: ScanMode.lowLatency)
        .listen(
          (device) {
            final beacon = _registry.values.cast<Beacon?>().firstWhere(
              (item) =>
                  item != null &&
                  ((item.advertisedName != null &&
                          item.advertisedName!.isNotEmpty)
                      ? item.advertisedName!.toLowerCase() ==
                            device.name.toLowerCase()
                      : item.id.toLowerCase() == device.id.toLowerCase()),
              orElse: () => null,
            );
            final now = DateTime.now();
            final key = device.id.toLowerCase();
            final prev = _nearby[key];
            final smoothedRssi = prev == null
                ? device.rssi
                : (prev.rssi * 0.7 + device.rssi * 0.3).round();
            final isNew = prev == null;
            final iBeacon = _parseIBeacon(device.manufacturerData);
            final eddystone = _parseEddystone(device.serviceData);
            final serviceUuids = device.serviceUuids
                .map((u) => u.toString())
                .toList(growable: false);
            final mfgHex = _toHex(device.manufacturerData);
            _nearby[key] = DiscoveredBeaconItem(
              id: device.id,
              name: device.name.isNotEmpty ? device.name : (prev?.name ?? ''),
              rssi: smoothedRssi,
              seenAt: now,
              firstSeenAt: prev?.firstSeenAt ?? now,
              isRegistered: beacon != null,
              registeredName: beacon?.name,
              iBeaconUuid: iBeacon?.uuid ?? prev?.iBeaconUuid,
              major: iBeacon?.major ?? prev?.major,
              minor: iBeacon?.minor ?? prev?.minor,
              measuredTxPower:
                  iBeacon?.txPower ??
                  eddystone?.rangingData ??
                  prev?.measuredTxPower,
              uidNamespace: eddystone?.namespace ?? prev?.uidNamespace,
              uidInstance: eddystone?.instance ?? prev?.uidInstance,
              batteryMv: eddystone?.batteryMv ?? prev?.batteryMv,
              temperatureC: eddystone?.temperatureC ?? prev?.temperatureC,
              advCount: eddystone?.advCount ?? prev?.advCount,
              uptimeSeconds: eddystone?.uptimeSeconds ?? prev?.uptimeSeconds,
              serviceUuids: serviceUuids.isNotEmpty
                  ? serviceUuids
                  : (prev?.serviceUuids ?? const []),
              manufacturerHex: mfgHex.isNotEmpty
                  ? mfgHex
                  : (prev?.manufacturerHex ?? ''),
              connectable: device.connectable,
            );
            if (beacon != null) {
              final rKey = beacon.id.toLowerCase();
              final prevReading = _readings[rKey];
              final rssiSmoothed = prevReading == null
                  ? device.rssi
                  : (prevReading.rssi * 0.7 + device.rssi * 0.3).round();
              _readings[rKey] = _BeaconReading(
                beacon: beacon,
                rssi: rssiSmoothed,
                seenAt: now,
              );
              _maybeAutoCheckin(beacon.id, rssiSmoothed, now);
              // First appearance triggers an immediate report for real-time monitoring.
              if (prevReading == null) {
                unawaited(_flushBeaconObservations());
              }
              if (_tryIndoorEstimate()) {
                notifyListeners();
              } else {
                _nearbyDirty = true;
              }
            } else if (isNew) {
              notifyListeners();
            } else {
              _nearbyDirty = true;
            }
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

  bool _tryIndoorEstimate() {
    final now = DateTime.now();
    _readings.removeWhere(
      (_, reading) => now.difference(reading.seenAt).inSeconds > 12,
    );
    final active = _readings.values
        .where((reading) => now.difference(reading.seenAt).inSeconds <= 12)
        .toList();
    if (active.length < 3) return false;

    final prev = fix;
    if (prev != null &&
        prev.source == PositionSource.ble &&
        now.difference(prev.updatedAt).inMilliseconds < 2000) {
      return false;
    }

    var totalWeight = 0.0;
    var lat = 0.0;
    var lng = 0.0;
    for (final reading in active) {
      final distance = math
          .pow(10, (reading.beacon.txPower - reading.rssi) / 25)
          .toDouble();
      final weight = 1 / math.max(distance * distance, 1);
      totalWeight += weight;
      lat += reading.beacon.latitude * weight;
      lng += reading.beacon.longitude * weight;
    }
    var nextLat = lat / totalWeight;
    var nextLng = lng / totalWeight;
    if (prev != null && prev.source == PositionSource.ble) {
      nextLat = prev.point.latitude * 0.75 + nextLat * 0.25;
      nextLng = prev.point.longitude * 0.75 + nextLng * 0.25;
    }
    final confidence = (active.length / 5).clamp(0.35, 0.9).toDouble();
    fix = PositionFix(
      point: LatLng(nextLat, nextLng),
      source: PositionSource.ble,
      accuracyMeters: math.max(8, 28 / active.length),
      updatedAt: now,
      confidence: confidence,
      beaconCount: active.length,
    );
    _enqueueFix(fix!);
    status = '室内信标估算';
    return true;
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
    await _syncBluetoothPermission();
    await _syncNotificationPermission();
    notifyListeners();
  }

  List<Permission> get _bluetoothPermissions =>
      defaultTargetPlatform == TargetPlatform.android
      ? const [Permission.bluetoothScan, Permission.bluetoothConnect]
      : const [Permission.bluetooth];

  Future<bool> _ensureBluetoothPermissions() async {
    try {
      final statuses = await _bluetoothPermissions.request();
      bluetoothPermissionGranted = statuses.values.every(
        (value) => value.isGranted,
      );
      return bluetoothPermissionGranted;
    } catch (_) {
      bluetoothPermissionGranted = false;
      return false;
    }
  }

  Future<void> _syncBluetoothPermission() async {
    try {
      final statuses = await Future.wait(
        _bluetoothPermissions.map((permission) => permission.status),
      );
      bluetoothPermissionGranted = statuses.every((value) => value.isGranted);
    } catch (_) {
      bluetoothPermissionGranted = false;
    }
  }

  Future<bool> requestBluetoothPermission() async {
    final granted = await _ensureBluetoothPermissions();
    if (granted) {
      await _startBle();
    }
    notifyListeners();
    return granted;
  }

  Future<void> _initNotificationPermission() async {
    try {
      var status = await Permission.notification.status;
      if (status.isDenied) {
        status = await Permission.notification.request();
      }
      notificationGranted = status.isGranted || status.isProvisional;
    } catch (_) {
      notificationGranted = false;
    }
  }

  Future<void> _syncNotificationPermission() async {
    try {
      final status = await Permission.notification.status;
      notificationGranted = status.isGranted || status.isProvisional;
    } catch (_) {
      notificationGranted = false;
    }
  }

  Future<PermissionStatus> requestNotificationPermission() async {
    final status = await Permission.notification.request();
    notificationGranted = status.isGranted || status.isProvisional;
    notifyListeners();
    return status;
  }

  @override
  void dispose() {
    _uploadTimer?.cancel();
    _nearbyNotifyTimer?.cancel();
    _observeTimer?.cancel();
    _gpsSubscription?.cancel();
    _bleSubscription?.cancel();
    _bleStatusSubscription?.cancel();
    super.dispose();
  }
}

class DiscoveredBeaconItem {
  const DiscoveredBeaconItem({
    required this.id,
    required this.name,
    required this.rssi,
    required this.seenAt,
    required this.firstSeenAt,
    required this.isRegistered,
    this.registeredName,
    this.iBeaconUuid,
    this.major,
    this.minor,
    this.measuredTxPower,
    this.uidNamespace,
    this.uidInstance,
    this.batteryMv,
    this.temperatureC,
    this.advCount,
    this.uptimeSeconds,
    this.serviceUuids = const [],
    this.manufacturerHex = '',
    this.connectable = Connectable.unknown,
  });

  final String id;
  final String name;
  final int rssi;
  final DateTime seenAt;
  final DateTime firstSeenAt;
  final bool isRegistered;
  final String? registeredName;
  final String? iBeaconUuid;
  final int? major;
  final int? minor;
  final int? measuredTxPower;
  final String? uidNamespace;
  final String? uidInstance;
  final int? batteryMv;
  final double? temperatureC;
  final int? advCount;
  final int? uptimeSeconds;
  final List<String> serviceUuids;
  final String manufacturerHex;
  final Connectable connectable;

  bool get isIBeacon => iBeaconUuid != null;
  bool get hasEddystoneUid => uidNamespace != null && uidInstance != null;
  bool get hasTelemetry => batteryMv != null || temperatureC != null;
}

class _EddystoneData {
  const _EddystoneData({
    this.namespace,
    this.instance,
    this.rangingData,
    this.batteryMv,
    this.temperatureC,
    this.advCount,
    this.uptimeSeconds,
  });

  final String? namespace;
  final String? instance;
  final int? rangingData;
  final int? batteryMv;
  final double? temperatureC;
  final int? advCount;
  final int? uptimeSeconds;
}

_EddystoneData? _parseEddystone(Map<Uuid, Uint8List> serviceData) {
  Uint8List? frame;
  for (final entry in serviceData.entries) {
    final key = entry.key.toString().toLowerCase();
    if (key == 'feaa' || key.startsWith('0000feaa-')) {
      frame = entry.value;
      break;
    }
  }
  if (frame == null || frame.isEmpty) return null;

  final frameType = frame[0];
  // Eddystone-UID (0x00): [type, txPower@0m(int8), namespace(10), instance(6)]
  if (frameType == 0x00 && frame.length >= 18) {
    final txAt0m = frame[1].toSigned(8);
    // Spec defines rangingData at 0m; convert to approximate 1m TxPower (-41 dBm).
    final txAt1m = txAt0m - 41;
    final ns = frame
        .sublist(2, 12)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
    final inst = frame
        .sublist(12, 18)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
    return _EddystoneData(namespace: ns, instance: inst, rangingData: txAt1m);
  }

  // Eddystone-TLM (0x20, version 0x00):
  // [type, version, vbatt(2 BE mV), temp(2 8.8 signed), advCnt(4 BE), secCnt(4 BE 0.1s)]
  if (frameType == 0x20 && frame.length >= 14 && frame[1] == 0x00) {
    final vbatt = (frame[2] << 8) | frame[3];
    final tempInt = frame[4].toSigned(8);
    final tempFrac = frame[5];
    final rawTemp = tempInt + (tempFrac / 256.0);
    final tempC = (tempInt == -128 && tempFrac == 0) ? null : rawTemp;
    final advCnt =
        (frame[6] << 24) | (frame[7] << 16) | (frame[8] << 8) | frame[9];
    final tenths =
        (frame[10] << 24) | (frame[11] << 16) | (frame[12] << 8) | frame[13];
    return _EddystoneData(
      batteryMv: vbatt > 0 ? vbatt : null,
      temperatureC: tempC,
      advCount: advCnt,
      uptimeSeconds: tenths ~/ 10,
    );
  }
  return null;
}

class _IBeaconData {
  const _IBeaconData({
    required this.uuid,
    required this.major,
    required this.minor,
    required this.txPower,
  });

  final String uuid;
  final int major;
  final int minor;
  final int txPower;
}

_IBeaconData? _parseIBeacon(Uint8List data) {
  // Apple iBeacon frame inside manufacturerData:
  // [0x4C, 0x00, 0x02, 0x15, 16-byte UUID, 2-byte Major, 2-byte Minor, 1-byte TxPower]
  if (data.length < 25) return null;
  if (data[0] != 0x4C || data[1] != 0x00 || data[2] != 0x02 || data[3] != 0x15) {
    return null;
  }
  final hex = data
      .sublist(4, 20)
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join()
      .toUpperCase();
  final uuid =
      '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20, 32)}';
  final major = (data[20] << 8) | data[21];
  final minor = (data[22] << 8) | data[23];
  final rawTx = data[24].toSigned(8);
  // Standard 1m iBeacon measured RSSI sits in [-95, -40] dBm.
  // Some beacons (e.g. CP101) emit chip/0m power like -24 dBm; ignore those.
  final txPower = (rawTx >= -95 && rawTx <= -40) ? rawTx : -59;
  return _IBeaconData(uuid: uuid, major: major, minor: minor, txPower: txPower);
}

String _toHex(Uint8List data) {
  if (data.isEmpty) return '';
  return data
      .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');
}

class _BeaconReportState {
  const _BeaconReportState({required this.rssi, required this.reportedAt});

  final int rssi;
  final DateTime reportedAt;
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
