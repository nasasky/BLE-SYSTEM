import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../services/location_repository.dart';
import '../widgets/apple_ui.dart';
import '../widgets/app_notice_dialog.dart';

class DeviceDetailPage extends StatelessWidget {
  const DeviceDetailPage({
    super.key,
    required this.deviceId,
    required this.location,
  });

  final String deviceId;
  final LocationRepository location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppleColors.systemGroupedBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          '设备详情',
          style: TextStyle(
            color: AppleColors.label,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: const IconThemeData(color: AppleColors.label),
      ),
      body: AnimatedBuilder(
        animation: location,
        builder: (context, _) {
          final item = location.findNearbyById(deviceId);
          if (item == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppleIconBadge(
                      icon: Icons.bluetooth_disabled_rounded,
                      color: AppleColors.secondaryLabel,
                      size: 64,
                      iconSize: 30,
                      radius: 20,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '设备已离开扫描范围',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppleColors.label,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      deviceId,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppleColors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final beacon = location.findRegisteredBeacon(item);
          final rawTx = beacon?.txPower ?? item.measuredTxPower ?? -59;
          // Guard against uncalibrated chip/0m power values (e.g. -24 dBm).
          final txPower = (rawTx >= -95 && rawTx <= -40) ? rawTx : -59;
          final displayName = item.isRegistered
              ? (item.registeredName ?? item.name)
              : (item.name.isNotEmpty ? item.name : '未命名蓝牙设备');
          final distance = math
              .pow(10, (txPower - item.rssi) / 25)
              .toDouble()
              .clamp(0.1, 99.9);
          final signalInfo = _signalQuality(item.rssi);
          final t = item.seenAt;
          final timeStr =
              '${t.hour.toString().padLeft(2, '0')}:'
              '${t.minute.toString().padLeft(2, '0')}:'
              '${t.second.toString().padLeft(2, '0')}';

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              // Hero Summary Card
              Container(
                padding: const EdgeInsets.all(22),
                decoration: appleCardDecoration(radius: 24),
                child: Column(
                  children: [
                    AppleIconBadge(
                      icon: item.isRegistered
                          ? Icons.verified_rounded
                          : Icons.bluetooth_searching_rounded,
                      color: item.isRegistered
                          ? AppleColors.brand
                          : AppleColors.blue,
                      size: 64,
                      iconSize: 30,
                      radius: 20,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      displayName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppleColors.label,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (item.isRegistered
                                    ? AppleColors.brand
                                    : AppleColors.orange)
                                .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.isRegistered ? '已登记信标' : '未登记设备',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: item.isRegistered
                              ? AppleColors.brand
                              : AppleColors.orange,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricTile(
                            label: '信号强度',
                            value: '${item.rssi} dBm',
                            accent: signalInfo.$2,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MetricTile(
                            label: '信号质量',
                            value: signalInfo.$1,
                            accent: signalInfo.$2,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MetricTile(
                            label: '估算距离',
                            value: '≈ ${distance.toStringAsFixed(1)} m',
                            accent: AppleColors.blue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  '设备信息',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppleColors.secondaryLabel,
                  ),
                ),
              ),
              Container(
                decoration: appleCardDecoration(radius: 22),
                child: Column(
                  children: [
                    _InfoRow(
                      label: '设备 ID',
                      value: item.id,
                      onTap: () => _copy(context, item.id, '设备 ID'),
                    ),
                    const Divider(
                      height: 1,
                      indent: 16,
                      color: AppleColors.separator,
                    ),
                    _InfoRow(
                      label: '广播名称',
                      value: item.name.isNotEmpty ? item.name : '未广播',
                      onTap: item.name.isNotEmpty
                          ? () => _copy(context, item.name, '广播名称')
                          : null,
                    ),
                    const Divider(
                      height: 1,
                      indent: 16,
                      color: AppleColors.separator,
                    ),
                    _InfoRow(
                      label: '参考 TxPower',
                      value: '$txPower dBm',
                    ),
                    const Divider(
                      height: 1,
                      indent: 16,
                      color: AppleColors.separator,
                    ),
                    _InfoRow(
                      label: '连接状态',
                      value: _connectableText(item.connectable),
                    ),
                    const Divider(
                      height: 1,
                      indent: 16,
                      color: AppleColors.separator,
                    ),
                    _InfoRow(
                      label: '最近发现',
                      value: timeStr,
                    ),
                    if (beacon != null) ...[
                      const Divider(
                        height: 1,
                        indent: 16,
                        color: AppleColors.separator,
                      ),
                      _InfoRow(
                        label: '登记坐标',
                        value:
                            '${beacon.latitude.toStringAsFixed(6)}, ${beacon.longitude.toStringAsFixed(6)}',
                      ),
                    ],
                  ],
                ),
              ),
              if (item.isIBeacon) ...[
                const SizedBox(height: 20),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'iBeacon 协议信息',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppleColors.secondaryLabel,
                    ),
                  ),
                ),
                Container(
                  decoration: appleCardDecoration(radius: 22),
                  child: Column(
                    children: [
                      _InfoRow(
                        label: 'UUID',
                        value: item.iBeaconUuid!,
                        onTap: () => _copy(context, item.iBeaconUuid!, 'UUID'),
                      ),
                      const Divider(
                        height: 1,
                        indent: 16,
                        color: AppleColors.separator,
                      ),
                      _InfoRow(
                        label: 'Major',
                        value: '${item.major ?? '-'}',
                      ),
                      const Divider(
                        height: 1,
                        indent: 16,
                        color: AppleColors.separator,
                      ),
                      _InfoRow(
                        label: 'Minor',
                        value: '${item.minor ?? '-'}',
                      ),
                      const Divider(
                        height: 1,
                        indent: 16,
                        color: AppleColors.separator,
                      ),
                      _InfoRow(
                        label: '广播 TxPower',
                        value: '${item.measuredTxPower ?? -59} dBm',
                      ),
                    ],
                  ),
                ),
              ],
              if (item.hasEddystoneUid || item.hasTelemetry) ...[
                const SizedBox(height: 20),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'Eddystone UID / 遥测信息',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppleColors.secondaryLabel,
                    ),
                  ),
                ),
                Container(
                  decoration: appleCardDecoration(radius: 22),
                  child: Column(
                    children: [
                      if (item.uidNamespace != null) ...[
                        _InfoRow(
                          label: 'Namespace UID',
                          value: item.uidNamespace!,
                          onTap: () =>
                              _copy(context, item.uidNamespace!, 'Namespace'),
                        ),
                        const Divider(
                          height: 1,
                          indent: 16,
                          color: AppleColors.separator,
                        ),
                      ],
                      if (item.uidInstance != null) ...[
                        _InfoRow(
                          label: 'Instance ID',
                          value: item.uidInstance!,
                          onTap: () =>
                              _copy(context, item.uidInstance!, 'Instance'),
                        ),
                        if (item.hasTelemetry)
                          const Divider(
                            height: 1,
                            indent: 16,
                            color: AppleColors.separator,
                          ),
                      ],
                      if (item.batteryMv != null) ...[
                        _InfoRow(
                          label: '电池电压',
                          value:
                              '${(item.batteryMv! / 1000).toStringAsFixed(2)} V (${item.batteryMv} mV)',
                        ),
                        if (item.temperatureC != null ||
                            item.advCount != null ||
                            item.uptimeSeconds != null)
                          const Divider(
                            height: 1,
                            indent: 16,
                            color: AppleColors.separator,
                          ),
                      ],
                      if (item.temperatureC != null) ...[
                        _InfoRow(
                          label: '设备温度',
                          value: '${item.temperatureC!.toStringAsFixed(1)} °C',
                        ),
                        if (item.advCount != null || item.uptimeSeconds != null)
                          const Divider(
                            height: 1,
                            indent: 16,
                            color: AppleColors.separator,
                          ),
                      ],
                      if (item.advCount != null) ...[
                        _InfoRow(
                          label: '广播帧数',
                          value: '${item.advCount}',
                        ),
                        if (item.uptimeSeconds != null)
                          const Divider(
                            height: 1,
                            indent: 16,
                            color: AppleColors.separator,
                          ),
                      ],
                      if (item.uptimeSeconds != null)
                        _InfoRow(
                          label: '运行时长',
                          value: _formatUptime(item.uptimeSeconds!),
                        ),
                    ],
                  ),
                ),
              ],
              if (item.serviceUuids.isNotEmpty ||
                  item.manufacturerHex.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    '原始广播数据',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppleColors.secondaryLabel,
                    ),
                  ),
                ),
                Container(
                  decoration: appleCardDecoration(radius: 22),
                  child: Column(
                    children: [
                      if (item.serviceUuids.isNotEmpty)
                        _InfoRow(
                          label: 'Service UUID',
                          value: item.serviceUuids.join(', '),
                          onTap: () => _copy(
                            context,
                            item.serviceUuids.join(', '),
                            'Service UUID',
                          ),
                        ),
                      if (item.serviceUuids.isNotEmpty &&
                          item.manufacturerHex.isNotEmpty)
                        const Divider(
                          height: 1,
                          indent: 16,
                          color: AppleColors.separator,
                        ),
                      if (item.manufacturerHex.isNotEmpty)
                        _InfoRow(
                          label: '厂商数据 (Hex)',
                          value: item.manufacturerHex,
                          onTap: () => _copy(
                            context,
                            item.manufacturerHex,
                            '厂商数据',
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              if (item.isRegistered) ...[
                ApplePrimaryButton(
                  label: '修改登记信息',
                  onPressed: () =>
                      _showBindDialog(context, item, existing: beacon),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  height: 50,
                  decoration: appleCardDecoration(radius: 16),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _confirmUnbind(context, item),
                      borderRadius: BorderRadius.circular(16),
                      child: const Center(
                        child: Text(
                          '解绑此信标',
                          style: TextStyle(
                            color: Color(0xFFFF3B30),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                ApplePrimaryButton(
                  label: '绑定登记此信标',
                  onPressed: () => _showBindDialog(context, item),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  height: 50,
                  decoration: appleCardDecoration(radius: 16),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _copy(context, item.id, '设备 ID'),
                      borderRadius: BorderRadius.circular(16),
                      child: const Center(
                        child: Text(
                          '复制设备 ID',
                          style: TextStyle(
                            color: AppleColors.brand,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _showBindDialog(
    BuildContext context,
    DiscoveredBeaconItem item, {
    dynamic existing,
  }) async {
    await ApiClient.instance.ensureLoaded();
    if (!context.mounted) return;
    if (!ApiClient.instance.isLoggedIn) {
      showAppNoticeDialog(
        context,
        title: '请先登录',
        message: '登录后才能将蓝牙信标绑定登记到企业后台。',
        icon: Icons.person_outline_rounded,
      );
      return;
    }

    List<AppVenue> venues = const [];
    try {
      venues = await ApiClient.instance.fetchVenues();
    } catch (_) {
      // Allow binding even if venue list fails or is empty.
    }
    if (!context.mounted) return;

    final fix = location.fix;
    final defaultLat = existing != null
        ? (existing.latitude as double)
        : (fix?.point.latitude ?? 31.23041);
    final defaultLng = existing != null
        ? (existing.longitude as double)
        : (fix?.point.longitude ?? 121.47371);
    final defaultName = item.isRegistered
        ? (item.registeredName ?? item.name)
        : (item.name.isNotEmpty
              ? item.name
              : '信标-${item.id.replaceAll(':', '').substring(math.max(0, item.id.replaceAll(':', '').length - 4))}');

    final nameCtrl = TextEditingController(text: defaultName);
    final latCtrl = TextEditingController(text: defaultLat.toStringAsFixed(6));
    final lngCtrl = TextEditingController(text: defaultLng.toStringAsFixed(6));
    final txCtrl = TextEditingController(
      text:
          '${existing != null ? existing.txPower : (item.measuredTxPower ?? -59)}',
    );
    int selectedVenueId = venues.isNotEmpty ? venues.first.id : 0;
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text(item.isRegistered ? '修改信标登记' : '绑定登记信标'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: '信标名称'),
                ),
                const SizedBox(height: 8),
                if (venues.isNotEmpty)
                  DropdownButtonFormField<int>(
                    initialValue: selectedVenueId,
                    decoration: const InputDecoration(labelText: '所属场地'),
                    items: venues
                        .map(
                          (v) => DropdownMenuItem(
                            value: v.id,
                            child: Text(v.name),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => selectedVenueId = val);
                    },
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: latCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(labelText: '纬度'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: lngCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(labelText: '经度'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: txCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: '参考 TxPower (dBm)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: saving
                  ? null
                  : () async {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) return;
                      final lat = double.tryParse(latCtrl.text.trim()) ?? 0;
                      final lng = double.tryParse(lngCtrl.text.trim()) ?? 0;
                      final tx = int.tryParse(txCtrl.text.trim()) ?? -59;
                      setState(() => saving = true);
                      try {
                        await location.bindBeacon(
                          deviceId: item.id,
                          name: name,
                          advertisedName: item.name,
                          venueId: selectedVenueId,
                          latitude: lat,
                          longitude: lng,
                          txPower: tx,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('已同步绑定到管理后台')),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) setState(() => saving = false);
                        if (context.mounted) {
                          showAppNoticeDialog(
                            context,
                            title: '操作失败',
                            message: e.toString().replaceFirst(
                              'Exception: ',
                              '',
                            ),
                            icon: Icons.error_outline_rounded,
                          );
                        }
                      }
                    },
              child: Text(saving ? '保存中...' : '确认'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    latCtrl.dispose();
    lngCtrl.dispose();
    txCtrl.dispose();
  }

  Future<void> _confirmUnbind(
    BuildContext context,
    DiscoveredBeaconItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('解绑信标'),
        content: Text(
          '确认将「${item.registeredName ?? item.name}」从后台解绑移除吗？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFFF3B30),
            ),
            child: const Text('确认解绑'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await location.unbindBeacon(item.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已解绑并同步更新后台')),
      );
    } catch (e) {
      if (!context.mounted) return;
      showAppNoticeDialog(
        context,
        title: '解绑失败',
        message: e.toString().replaceFirst('Exception: ', ''),
        icon: Icons.error_outline_rounded,
      );
    }
  }

  Future<void> _copy(BuildContext context, String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已复制$label：$value'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  (String, Color) _signalQuality(int rssi) {
    if (rssi >= -60) return ('极强', AppleColors.green);
    if (rssi >= -72) return ('良好', AppleColors.brand);
    if (rssi >= -85) return ('一般', AppleColors.orange);
    return ('较弱', const Color(0xFFFF3B30));
  }

  String _connectableText(Connectable value) => switch (value) {
    Connectable.available => '可连接',
    Connectable.unavailable => '仅广播',
    Connectable.unknown => '未知',
  };

  String _formatUptime(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (h > 0) return '$h 小时 $m 分';
    if (m > 0) return '$m 分 $s 秒';
    return '$s 秒';
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
    decoration: BoxDecoration(
      color: AppleColors.systemGroupedBg,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: accent,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppleColors.secondaryLabel,
          ),
        ),
      ],
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppleColors.secondaryLabel,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppleColors.label,
              ),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(
              Icons.copy_rounded,
              size: 15,
              color: AppleColors.tertiaryLabel,
            ),
          ],
        ],
      ),
    ),
  );
}
