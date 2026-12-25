class Beacon {
  const Beacon({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.advertisedName,
    this.txPower = -59,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String? advertisedName;
  final int txPower;

  factory Beacon.fromJson(Map<String, dynamic> json) => Beacon(
    id: json['id'] as String,
    name: json['name'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    advertisedName: json['advertisedName'] as String?,
    txPower: (json['txPower'] as num?)?.toInt() ?? -59,
  );
}
