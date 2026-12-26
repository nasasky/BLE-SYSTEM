import 'package:google_maps_flutter/google_maps_flutter.dart';

enum PositionSource { gps, ble }

class PositionFix {
  const PositionFix({
    required this.point,
    required this.source,
    required this.accuracyMeters,
    required this.updatedAt,
    this.confidence = 1,
    this.beaconCount = 0,
  });

  final LatLng point;
  final PositionSource source;
  final double accuracyMeters;
  final DateTime updatedAt;
  final double confidence;
  final int beaconCount;
}
