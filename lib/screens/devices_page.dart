import 'package:material_ui/material_ui.dart';

import '../services/location_repository.dart';
import '../widgets/apple_ui.dart';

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
      final scanLabel = !bluetoothReady
          ? '蓝牙未就绪'
          : location.scanning
          ? '正在扫描附近信标'
          : '等待扫描';

      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 118),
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
              style: TextStyle(color: AppleColors.secondaryLabel, fontSize: 14),
            ),
            const SizedBox(height: 22),
            Container(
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
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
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
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: bluetoothReady
                          ? AppleColors.green
                          : AppleColors.tertiaryLabel,
                      boxShadow: bluetoothReady
                          ? [
                              BoxShadow(
                                color: AppleColors.green.withValues(alpha: 0.4),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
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
            const SizedBox(height: 24),
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Text(
                '室内信标',
                style: TextStyle(
                  color: AppleColors.secondaryLabel,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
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
                    configured == 0 ? '还没有添加室内信标' : '正在查找附近信标',
                    style: const TextStyle(
                      color: AppleColors.label,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    configured == 0 ? '添加信标后，可在室内辅助判断当前位置。' : '发现信标后会显示在这里。',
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
            const SizedBox(height: 16),
            Container(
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
          ],
        ),
      );
    },
  );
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
