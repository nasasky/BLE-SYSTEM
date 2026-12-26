import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/position_fix.dart';
import '../services/api_client.dart';
import '../services/location_repository.dart';
import '../services/push_service.dart';
import '../widgets/apple_ui.dart';
import 'login_page.dart';
import 'messages_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.location});

  final LocationRepository location;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
    PushService.instance.onForegroundMessage = (_) => _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    await ApiClient.instance.ensureLoaded();
    if (!ApiClient.instance.isLoggedIn) return;
    try {
      final res = await ApiClient.instance.fetchMessages();
      if (mounted) setState(() => _unreadCount = res.unreadCount);
    } catch (_) {
      // Keep previous badge count when offline.
    }
  }

  Future<void> _openMessages() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MessagesPage()),
    );
    await _loadUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    return SafeArea(
      child: AnimatedBuilder(
        animation: location,
        builder: (context, _) {
          final fix = location.fix;
          final isBle = fix?.source == PositionSource.ble;
          final sourceLabel = isBle ? '室内信标' : 'GPS';
          final sourceColor = isBle ? AppleColors.indigo : AppleColors.brand;

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '我的',
                                  style: TextStyle(
                                    color: AppleColors.label,
                                    fontSize: 32,
                                    height: 1.15,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.8,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  '账户与设备设置',
                                  style: TextStyle(
                                    color: AppleColors.secondaryLabel,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _MessageBadgeButton(
                            unreadCount: _unreadCount,
                            onTap: _openMessages,
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _ProfileCard(
                        onTap: () => _showAccountActions(context),
                      ),
                      const SizedBox(height: 24),
                      _SectionHeader(
                        title: '定位状态',
                        trailing: _StatusPill(
                          label: sourceLabel,
                          color: sourceColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: appleCardDecoration(radius: 22),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                AppleIconBadge(
                                  icon: Icons.my_location_rounded,
                                  color: sourceColor,
                                  size: 40,
                                  iconSize: 20,
                                  radius: 12,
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
                                          color: AppleColors.label,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        fix == null
                                            ? location.status
                                            : '精度约 ${fix.accuracyMeters.round()} 米',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppleColors.secondaryLabel,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (fix != null)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppleColors.green,
                                    size: 21,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Divider(
                              height: 1,
                              thickness: 0.6,
                              color: AppleColors.separator,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(
                                  Icons.bluetooth_rounded,
                                  color: AppleColors.blue,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    '室内信标',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppleColors.secondaryLabel,
                                    ),
                                  ),
                                ),
                                Text(
                                  location.configuredBeacons == 0
                                      ? '尚未配置'
                                      : '${location.detectedBeacons} / ${location.configuredBeacons} 在线',
                                  style: const TextStyle(
                                    color: AppleColors.label,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const _SectionHeader(title: '系统设置'),
                      const SizedBox(height: 8),
                      Container(
                        decoration: appleCardDecoration(radius: 22),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Column(
                            children: [
                              _SettingTile(
                                icon: Icons.location_on_rounded,
                                iconColor: AppleColors.brand,
                                title: '位置权限',
                                subtitle: '管理手机定位服务',
                                onTap: Geolocator.openLocationSettings,
                              ),
                              const _GroupDivider(),
                              _SettingTile(
                                icon: Icons.bluetooth_rounded,
                                iconColor: AppleColors.blue,
                                title: '蓝牙权限',
                                subtitle: location.bluetoothPermissionGranted
                                    ? '已开启 · 扫描附近室内信标'
                                    : '未开启 · 点击开启蓝牙权限',
                                onTap: () => _handleBluetoothTap(location),
                              ),
                              const _GroupDivider(),
                              _SettingTile(
                                icon: Icons.mark_email_unread_rounded,
                                iconColor: AppleColors.brand,
                                title: '消息中心',
                                subtitle: _unreadCount > 0
                                    ? '你有 $_unreadCount 条未读消息'
                                    : '查看管理平台推送的通知与告警',
                                onTap: _openMessages,
                              ),
                              const _GroupDivider(),
                              _SettingTile(
                                icon: Icons.notifications_rounded,
                                iconColor: const Color(0xFFFF3B30),
                                title: '推送通知',
                                subtitle: location.notificationGranted
                                    ? '已开启 · 接收位置与设备提醒'
                                    : '未开启 · 点击开启推送通知',
                                onTap: () => _handleNotificationTap(location),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const _SectionHeader(title: '关于寻迹'),
                      const SizedBox(height: 8),
                      Container(
                        decoration: appleCardDecoration(radius: 22),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Column(
                            children: [
                              _SettingTile(
                                icon: Icons.privacy_tip_rounded,
                                iconColor: AppleColors.indigo,
                                title: '隐私说明',
                                subtitle: '了解位置数据如何使用',
                                onTap: () => _showPrivacy(context),
                              ),
                              const _GroupDivider(),
                              const _SettingTile(
                                icon: Icons.info_rounded,
                                iconColor: AppleColors.orange,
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

  Future<void> _handleBluetoothTap(LocationRepository location) async {
    if (location.bluetoothPermissionGranted) {
      await openAppSettings();
      return;
    }
    final granted = await location.requestBluetoothPermission();
    if (!granted) {
      await openAppSettings();
    }
  }

  Future<void> _handleNotificationTap(LocationRepository location) async {
    if (location.notificationGranted) {
      await openAppSettings();
      return;
    }
    final status = await location.requestNotificationPermission();
    if (status.isPermanentlyDenied || status.isRestricted) {
      await openAppSettings();
    }
  }

  void _showPrivacy(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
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

  void _showAccountActions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppleColors.systemGroupedBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '本机访客',
                style: TextStyle(
                  color: AppleColors.label,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '退出后将返回登录页面。',
                style: TextStyle(
                  color: AppleColors.secondaryLabel,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 18),
              ApplePrimaryButton(
                label: '退出登录',
                icon: Icons.logout_rounded,
                height: 50,
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  await ApiClient.instance.logout();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginPage(),
                    ),
                    (_) => false,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    decoration: appleCardDecoration(radius: 22),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: appleCardShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/branding/app_logo.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ApiClient.instance.isLoggedIn
                          ? (ApiClient.instance.session!.nickname.isNotEmpty
                                ? ApiClient.instance.session!.nickname
                                : ApiClient.instance.session!.username)
                          : '本机访客',
                      style: const TextStyle(
                        color: AppleColors.label,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ApiClient.instance.isLoggedIn
                          ? '已连接 · ${ApiClient.instance.session!.tenantName.isNotEmpty ? ApiClient.instance.session!.tenantName : ApiClient.instance.session!.tenantCode}'
                          : '未登录 · 仅使用本机定位',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppleColors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppleColors.tertiaryLabel,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppleColors.secondaryLabel,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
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
    color: Colors.transparent,
    child: ListTile(
      onTap: onTap,
      minVerticalPadding: 10,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: AppleIconBadge(
        icon: icon,
        color: iconColor,
        size: 36,
        iconSize: 19,
        radius: 10,
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: AppleColors.label,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12,
          color: AppleColors.secondaryLabel,
        ),
      ),
      trailing: showChevron
          ? const Icon(
              Icons.chevron_right_rounded,
              color: AppleColors.tertiaryLabel,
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
    thickness: 0.6,
    indent: 68,
    endIndent: 0,
    color: AppleColors.separator,
  );
}

class _MessageBadgeButton extends StatelessWidget {
  const _MessageBadgeButton({required this.unreadCount, required this.onTap});

  final int unreadCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeText = unreadCount > 99 ? '99+' : '$unreadCount';
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: appleCardDecoration(radius: 14),
            child: Icon(
              unreadCount > 0
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              color: unreadCount > 0 ? AppleColors.brand : AppleColors.label,
              size: 22,
            ),
          ),
          if (unreadCount > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF3B30),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
