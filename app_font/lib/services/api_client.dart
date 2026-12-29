import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/beacon.dart';
import '../models/position_fix.dart';

class AppSession {
  const AppSession({
    required this.token,
    required this.tenantCode,
    required this.tenantName,
    required this.username,
    required this.nickname,
  });

  final String token;
  final String tenantCode;
  final String tenantName;
  final String username;
  final String nickname;
}

class AppVenue {
  const AppVenue({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final int id;
  final String name;
  final double latitude;
  final double longitude;

  factory AppVenue.fromJson(Map<String, dynamic> json) => AppVenue(
    id: (json['id'] as num?)?.toInt() ?? 0,
    name: (json['name'] as String?) ?? '',
    latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
    longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
  );
}

class AppMessage {
  const AppMessage({
    required this.id,
    required this.title,
    required this.content,
    required this.msgType,
    required this.isRead,
    required this.isBroadcast,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String content;
  final String msgType;
  final bool isRead;
  final bool isBroadcast;
  final DateTime createdAt;

  factory AppMessage.fromJson(Map<String, dynamic> json) => AppMessage(
    id: (json['id'] as num?)?.toInt() ?? 0,
    title: (json['title'] as String?) ?? '',
    content: (json['content'] as String?) ?? '',
    msgType: (json['msg_type'] as String?) ?? 'notice',
    isRead: (json['is_read'] as bool?) ?? false,
    isBroadcast: ((json['user_id'] as num?)?.toInt() ?? 0) == 0,
    createdAt:
        DateTime.tryParse((json['created_at'] as String?) ?? '') ??
        DateTime.now(),
  );
}

class TrackRecord {
  const TrackRecord({
    required this.source,
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.confidence,
    required this.beaconCount,
    required this.recordedAt,
  });

  final String source;
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final double confidence;
  final int beaconCount;
  final DateTime recordedAt;

  factory TrackRecord.fromJson(Map<String, dynamic> json) => TrackRecord(
    source: (json['source'] as String?) ?? 'gps',
    latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
    longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
    accuracyMeters: (json['accuracy_meters'] as num?)?.toDouble() ?? 0,
    confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
    beaconCount: (json['beacon_count'] as num?)?.toInt() ?? 0,
    recordedAt:
        DateTime.tryParse((json['recorded_at'] as String?) ?? '') ??
        DateTime.now(),
  );
}

class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  static const _defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.31.231:8080/api/v1/app',
  );
  static const _kBaseUrl = 'app_api_base_url';
  static const _kToken = 'app_auth_token';
  static const _kTenantCode = 'app_tenant_code';
  static const _kTenantName = 'app_tenant_name';
  static const _kUsername = 'app_username';
  static const _kNickname = 'app_nickname';
  static const _kDeviceKey = 'app_device_key';

  String baseUrl = _defaultBaseUrl;
  AppSession? session;
  bool _loaded = false;

  bool get isLoggedIn => session != null && session!.token.isNotEmpty;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_kBaseUrl);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        baseUrl = savedUrl.trim();
      }
      final token = prefs.getString(_kToken);
      if (token != null && token.isNotEmpty) {
        session = AppSession(
          token: token,
          tenantCode: prefs.getString(_kTenantCode) ?? 'default',
          tenantName: prefs.getString(_kTenantName) ?? '',
          username: prefs.getString(_kUsername) ?? '',
          nickname: prefs.getString(_kNickname) ?? '',
        );
      }
    } catch (_) {
      // Plugin may not be registered before a full native rebuild.
    } finally {
      _loaded = true;
    }
  }

  Future<void> setBaseUrl(String value) async {
    final normalized = value.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalized.isEmpty) return;
    baseUrl = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrl, normalized);
  }

  Future<AppSession> login({
    String tenantCode = '',
    required String username,
    required String password,
  }) async {
    await ensureLoaded();
    final uri = Uri.parse('$baseUrl/auth/login');
    final resp = await http
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            if (tenantCode.trim().isNotEmpty) 'tenant_code': tenantCode.trim(),
            'username': username.trim(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 12));

    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    final code = (body['code'] as num?)?.toInt() ?? -1;
    if (resp.statusCode != 200 || code != 0) {
      throw Exception((body['message'] as String?) ?? '登录失败');
    }

    final data = body['data'] as Map<String, dynamic>;
    final user = (data['user'] as Map<String, dynamic>?) ?? {};
    final tenant = (data['tenant'] as Map<String, dynamic>?) ?? {};

    final next = AppSession(
      token: data['token'] as String,
      tenantCode: (tenant['code'] as String?) ?? tenantCode.trim(),
      tenantName: (tenant['name'] as String?) ?? '',
      username: (user['username'] as String?) ?? username.trim(),
      nickname: (user['nickname'] as String?) ?? '',
    );
    session = next;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, next.token);
    await prefs.setString(_kTenantCode, next.tenantCode);
    await prefs.setString(_kTenantName, next.tenantName);
    await prefs.setString(_kUsername, next.username);
    await prefs.setString(_kNickname, next.nickname);
    return next;
  }

  Future<void> logout() async {
    session = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kTenantCode);
    await prefs.remove(_kTenantName);
    await prefs.remove(_kUsername);
    await prefs.remove(_kNickname);
  }

  Map<String, String> _authHeaders() => {
    'Content-Type': 'application/json',
    if (session != null) 'Authorization': 'Bearer ${session!.token}',
  };

  Future<List<AppVenue>> fetchVenues() async {
    await ensureLoaded();
    if (!isLoggedIn) return const [];
    final uri = Uri.parse('$baseUrl/venues');
    final resp = await http
        .get(uri, headers: _authHeaders())
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200 || (body['code'] as num?)?.toInt() != 0) {
      throw Exception((body['message'] as String?) ?? '获取场地失败');
    }
    final rows = (body['data'] as List<dynamic>?) ?? const [];
    return rows
        .map((e) => AppVenue.fromJson(e as Map<String, dynamic>))
        .toList();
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
    await ensureLoaded();
    if (!isLoggedIn) throw Exception('请先登录账号后再绑定信标');
    final uri = Uri.parse('$baseUrl/beacons');
    final resp = await http
        .post(
          uri,
          headers: _authHeaders(),
          body: jsonEncode({
            'device_id': deviceId,
            'name': name.trim(),
            'advertised_name': advertisedName.trim(),
            'venue_id': venueId,
            'latitude': latitude,
            'longitude': longitude,
            'tx_power': txPower,
          }),
        )
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200 || (body['code'] as num?)?.toInt() != 0) {
      throw Exception((body['message'] as String?) ?? '绑定信标失败');
    }
  }

  Future<void> unbindBeacon(String deviceId) async {
    await ensureLoaded();
    if (!isLoggedIn) throw Exception('请先登录账号后再解绑信标');
    final uri = Uri.parse('$baseUrl/beacons/${Uri.encodeComponent(deviceId)}');
    final resp = await http
        .delete(uri, headers: _authHeaders())
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200 || (body['code'] as num?)?.toInt() != 0) {
      throw Exception((body['message'] as String?) ?? '解绑信标失败');
    }
  }

  Future<void> reportBeaconObservations(
    List<Map<String, dynamic>> items,
  ) async {
    await ensureLoaded();
    if (!isLoggedIn || items.isEmpty) return;
    final uri = Uri.parse('$baseUrl/beacons/observe');
    await http
        .post(
          uri,
          headers: _authHeaders(),
          body: jsonEncode({'items': items}),
        )
        .timeout(const Duration(seconds: 10));
  }

  Future<Map<String, dynamic>> autoPatrolCheckin({
    required String deviceId,
    required int rssi,
  }) async {
    await ensureLoaded();
    if (!isLoggedIn) return const {'matched': false};
    final uri = Uri.parse('$baseUrl/patrol/checkin');
    final resp = await http
        .post(
          uri,
          headers: _authHeaders(),
          body: jsonEncode({'device_id': deviceId, 'rssi': rssi}),
        )
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    return (body['data'] as Map<String, dynamic>?) ?? const {'matched': false};
  }

  Future<List<Beacon>> fetchBeacons() async {
    await ensureLoaded();
    if (!isLoggedIn) return const [];
    final uri = Uri.parse('$baseUrl/beacons');
    final resp = await http
        .get(uri, headers: _authHeaders())
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200 || (body['code'] as num?)?.toInt() != 0) {
      throw Exception((body['message'] as String?) ?? '获取信标失败');
    }
    final rows = (body['data'] as List<dynamic>?) ?? const [];
    return rows
        .map((e) => Beacon.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> uploadLocations(List<PositionFix> points) async {
    await ensureLoaded();
    if (!isLoggedIn || points.isEmpty) return;
    final uri = Uri.parse('$baseUrl/locations/batch');
    final payload = {
      'points': points
          .map(
            (p) => {
              'source': p.source == PositionSource.ble ? 'ble' : 'gps',
              'latitude': p.point.latitude,
              'longitude': p.point.longitude,
              'accuracy_meters': p.accuracyMeters,
              'confidence': p.confidence,
              'beacon_count': p.beaconCount,
              'recorded_at': p.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
    };
    final resp = await http
        .post(uri, headers: _authHeaders(), body: jsonEncode(payload))
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) {
      throw Exception('轨迹上报失败 (${resp.statusCode})');
    }
  }

  Future<List<TrackRecord>> fetchMyTracks() async {
    await ensureLoaded();
    if (!isLoggedIn) return const [];
    final uri = Uri.parse('$baseUrl/tracks');
    final resp = await http
        .get(uri, headers: _authHeaders())
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200 || (body['code'] as num?)?.toInt() != 0) {
      throw Exception((body['message'] as String?) ?? '获取轨迹失败');
    }
    final rows = (body['data'] as List<dynamic>?) ?? const [];
    return rows
        .map((e) => TrackRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> _getOrCreateDeviceKey() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_kDeviceKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final rand = Random.secure();
    final bytes = List<int>.generate(12, (_) => rand.nextInt(256));
    final key =
        'dev_${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
    await prefs.setString(_kDeviceKey, key);
    return key;
  }

  Future<void> syncDeviceInfo({String pushToken = ''}) async {
    await ensureLoaded();
    if (!isLoggedIn) return;
    final deviceKey = await _getOrCreateDeviceKey();
    final uri = Uri.parse('$baseUrl/device/sync');
    await http
        .post(
          uri,
          headers: _authHeaders(),
          body: jsonEncode({
            'device_key': deviceKey,
            'platform': Platform.operatingSystem,
            'model': Platform.localHostname,
            'os_version': Platform.operatingSystemVersion,
            'app_version': '1.0.0',
            if (pushToken.isNotEmpty) 'push_token': pushToken,
          }),
        )
        .timeout(const Duration(seconds: 10));
  }

  Future<({List<AppMessage> list, int unreadCount})> fetchMessages() async {
    await ensureLoaded();
    if (!isLoggedIn) return (list: const <AppMessage>[], unreadCount: 0);
    final uri = Uri.parse('$baseUrl/messages');
    final resp = await http
        .get(uri, headers: _authHeaders())
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200 || (body['code'] as num?)?.toInt() != 0) {
      throw Exception((body['message'] as String?) ?? '获取消息失败');
    }
    final data = (body['data'] as Map<String, dynamic>?) ?? {};
    final rows = (data['list'] as List<dynamic>?) ?? const [];
    return (
      list: rows
          .map((e) => AppMessage.fromJson(e as Map<String, dynamic>))
          .toList(),
      unreadCount: (data['unread_count'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> markMessageRead(int id) async {
    await ensureLoaded();
    if (!isLoggedIn) return;
    final uri = Uri.parse('$baseUrl/messages/$id/read');
    await http
        .post(uri, headers: _authHeaders())
        .timeout(const Duration(seconds: 10));
  }
}
