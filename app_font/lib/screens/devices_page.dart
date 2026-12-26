import 'package:material_ui/material_ui.dart';

import '../services/location_repository.dart';
import '../widgets/apple_ui.dart';
import 'device_detail_page.dart';

class DevicesPage extends StatelessWidget {
  const DevicesPage({super.key, required this.location});

  final LocationRepository location;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: location,
    builder: (context, _) {
      final bluetoothReady = location.bluetoothReady;
      final configured = location.configuredBeacons;
      final detected = location.detectedBeacons;
      final nearby = location.nearbyDevices;
      final scanLabel = !bluetoothReady
          ? '蓝牙未就绪'
          : location.scanning
          ? '正在扫描附近信标'
          : '等待扫描';

      return SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '设备',
                      style: TextStyle(
                        color: AppleColors.label,
                        fontSize: 32,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '管理定位设备与室内信标',
                      style: TextStyle(
                        color: AppleColors.secondaryLabel,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _StatusCard(
                      bluetoothReady: bluetoothReady,
                      scanLabel: scanLabel,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _CountCard(
                            label: '已配置信标',
                            value: '$configured',
                            icon: Icons.settings_input_antenna_rounded,
                            color: AppleColors.brand,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _CountCard(
                            label: '当前发现',
                            value: '$detected',
                            icon: Icons.radar_rounded,
                            color: AppleColors.indigo,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 10),
                      child: Row(
                        children: [
                          const Text(
                            '附近蓝牙设备（点击查看详情）',
                            style: TextStyle(
                              color: AppleColors.secondaryLabel,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '共 ${nearby.length} 台',
                            style: const TextStyle(
                              color: AppleColors.tertiaryLabel,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (nearby.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
                    decoration: appleCardDecoration(radius: 22),
                    child: Column(
                      children: [
                        const AppleIconBadge(
                          icon: Icons.sensors_rounded,
                          color: AppleColors.brand,
                          size: 56,
                          iconSize: 27,
                          radius: 17,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          location.scanning ? '正在扫描附近蓝牙信标' : '尚未开始扫描',
                          style: const TextStyle(
                            color: AppleColors.label,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          location.scanning
                              ? '请确认手机蓝牙与定位服务已开启，且信标处于广播状态。'
                              : '点击下方刷新设备状态重新申请蓝牙扫描。',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppleColors.secondaryLabel,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              // Virtualized SliverList avoids lag with many nearby BLE devices.
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: nearby.length,
                  itemBuilder: (ctx, index) {
                    final item = nearby[index];
                    return RepaintBoundary(
                      key: ValueKey(item.id),
                      child: _DeviceRowCard(
                        item: item,
                        onTap: () {
                          Navigator.of(ctx).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DeviceDetailPage(
                                deviceId: item.id,
                                location: location,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 118),
              sliver: SliverToBoxAdapter(
                child: Container(
                  height: 50,
                  decoration: appleCardDecoration(radius: 16),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: location.resume,
                      borderRadius: BorderRadius.circular(16),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.refresh_rounded,
                            size: 19,
                            color: AppleColors.brand,
                          ),
                          SizedBox(width: 7),
                          Text(
                            '刷新设备状态',
                            style: TextStyle(
                              color: AppleColors.brand,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.bluetoothReady, required this.scanLabel});

  final bool bluetoothReady;
  final String scanLabel;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: appleCardDecoration(radius: 22),
    child: Row(
      children: [
        const AppleIconBadge(
          icon: Icons.bluetooth_rounded,
          color: AppleColors.blue,
          size: 44,
          iconSize: 22,
          radius: 13,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '蓝牙扫描',
                style: TextStyle(
                  color: AppleColors.label,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                scanLabel,
                style: const TextStyle(
                  color: AppleColors.secondaryLabel,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: (bluetoothReady ? AppleColors.green : AppleColors.orange)
                .withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            bluetoothReady ? '已就绪' : '未就绪',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: bluetoothReady ? AppleColors.green : AppleColors.orange,
            ),
          ),
        ),
      ],
    ),
  );
}

class _DeviceRowCard extends StatelessWidget {
  const _DeviceRowCard({required this.item, required this.onTap});

  final DiscoveredBeaconItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayName = item.isRegistered
        ? (item.registeredName ?? item.name)
        : (item.name.isNotEmpty ? item.name : '未命名蓝牙设备');
    final protocolTag = item.isIBeacon
        ? 'iBeacon'
        : (item.hasEddystoneUid || item.hasTelemetry ? 'Eddystone' : null);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppleColors.cardBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                AppleIconBadge(
                  icon: item.isRegistered
                      ? Icons.verified_rounded
                      : Icons.bluetooth_searching_rounded,
                  color: item.isRegistered
                      ? AppleColors.brand
                      : AppleColors.blue,
                  size: 38,
                  iconSize: 18,
                  radius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: AppleColors.label,
                              ),
                            ),
                          ),
                          if (protocolTag != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppleColors.indigo.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                protocolTag,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppleColors.indigo,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.id} · ${item.rssi} dBm'
                        '${item.batteryMv != null ? ' · ${(item.batteryMv! / 1000).toStringAsFixed(1)}V' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppleColors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: item.isRegistered
                        ? AppleColors.brand.withValues(alpha: 0.12)
                        : AppleColors.fill,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.isRegistered ? '已登记' : '未登记',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: item.isRegistered
                          ? AppleColors.brand
                          : AppleColors.secondaryLabel,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppleColors.tertiaryLabel,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: appleCardDecoration(radius: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppleIconBadge(
          icon: icon,
          color: color,
          size: 34,
          iconSize: 18,
          radius: 10,
        ),
        const SizedBox(height: 14),
        Text(
          value,
          style: const TextStyle(
            color: AppleColors.label,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppleColors.secondaryLabel,
            fontSize: 12,
          ),
        ),
      ],
    ),
  );
}
