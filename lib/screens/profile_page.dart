import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../models/position_fix.dart';
import '../services/location_repository.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.location});

  final LocationRepository location;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SafeArea(
      child: AnimatedBuilder(
        animation: location,
        builder: (context, _) {
          final fix = location.fix;
          final source = fix?.source;
          final sourceLabel = source == PositionSource.ble ? '室内信标' : 'GPS';
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '我的',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                            ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '账户与设备设置',
                        style: TextStyle(
                          color: Color(0xFF7B838B),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _ProfileCard(primary: primary),
                      const SizedBox(height: 22),
                      _SectionHeader(
                        title: '定位状态',
                        trailing: _StatusPill(
                          label: sourceLabel,
                          color: source == PositionSource.ble
                              ? const Color(0xFF7A5AF8)
                              : primary,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _groupDecoration,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: primary.withValues(alpha: 0.09),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(
                                    Icons.my_location_rounded,
                                    color: primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        fix == null
                                            ? '等待定位'
                                            : '$sourceLabel 正常',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        fix == null
                                            ? location.status
                                            : '精度约 ${fix.accuracyMeters.round()} 米',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF7B838B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (fix != null)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF31A77B),
                                    size: 20,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Divider(height: 1),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(
                                  Icons.bluetooth_rounded,
                                  color: Color(0xFF3979D5),
                                  size: 17,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    '室内信标',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF6F7881),
                                    ),
                                  ),
                                ),
                                Text(
                                  location.configuredBeacons == 0
                                      ? '尚未配置'
                                      : '${location.detectedBeacons} / ${location.configuredBeacons} 在线',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _SectionHeader(title: '系统设置'),
                      const SizedBox(height: 9),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          decoration: _groupDecoration,
                          child: Column(
                            children: [
                              _SettingTile(
                                icon: Icons.location_on_outlined,
                                iconColor: primary,
                                title: '位置权限',
                                subtitle: '管理手机定位服务',
                                onTap: Geolocator.openLocationSettings,
                              ),
                              const _GroupDivider(),
                              _SettingTile(
                                icon: Icons.bluetooth_outlined,
                                iconColor: const Color(0xFF3979D5),
                                title: '蓝牙权限',
                                subtitle: '管理附近信标扫描权限',
                                onTap: Geolocator.openAppSettings,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _SectionHeader(title: '关于寻迹'),
                      const SizedBox(height: 9),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          decoration: _groupDecoration,
                          child: Column(
                            children: [
                              _SettingTile(
                                icon: Icons.privacy_tip_outlined,
                                iconColor: const Color(0xFF7A5AF8),
                                title: '隐私说明',
                                subtitle: '了解位置数据如何使用',
                                onTap: () => _showPrivacy(context),
                              ),
                              const _GroupDivider(),
                              const _SettingTile(
                                icon: Icons.info_outline_rounded,
                                iconColor: Color(0xFFEC9D35),
                                title: '版本信息',
                                subtitle: '寻迹 1.0.0',
                                showChevron: false,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('隐私说明'),
        content: const Text('当前位置用于本机地图展示。当前版本不上传定位轨迹。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.primary});
  final Color primary;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _groupDecoration,
    child: Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(17),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Image.asset(
              'assets/branding/app_logo.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '本机访客',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 4),
              Text(
                '无需登录 · 数据保存在设备上',
                style: TextStyle(fontSize: 11, color: Color(0xFF7B838B)),
              ),
            ],
          ),
        ),
        Icon(
          Icons.chevron_right_rounded,
          color: Colors.black.withValues(alpha: 0.3),
        ),
      ],
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      ?trailing,
    ],
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: ListTile(
      onTap: onTap,
      minVerticalPadding: 8,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 19),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: Color(0xFF7B838B)),
      ),
      trailing: showChevron
          ? const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFFADB4BB),
              size: 20,
            )
          : null,
    ),
  );
}

class _GroupDivider extends StatelessWidget {
  const _GroupDivider();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 1,
    indent: 68,
    endIndent: 14,
    color: Color(0xFFEFF1F2),
  );
}

const _groupDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(20)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xFFE9ECEA))),
);
