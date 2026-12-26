import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../models/position_fix.dart';
import '../services/location_repository.dart';
import '../widgets/apple_ui.dart';
import 'devices_page.dart';
import 'profile_page.dart';
import 'track_page.dart';

class MapHomePage extends StatefulWidget {
  const MapHomePage({super.key});

  @override
  State<MapHomePage> createState() => _MapHomePageState();
}

class _MapHomePageState extends State<MapHomePage> with WidgetsBindingObserver {
  final LocationRepository _location = LocationRepository();
  GoogleMapController? _mapController;
  PositionFix? _lastCameraFix;
  int _selectedTab = 0;
  bool _mapMounted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _location.addListener(_onLocationChanged);
    _location.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 450), () {
        if (mounted) setState(() => _mapMounted = true);
      });
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _location.resume();
    }
  }

  void _onLocationChanged() {
    final fix = _location.fix;
    if (fix == null || _mapController == null) return;
    final prev = _lastCameraFix;
    if (prev == null) {
      _lastCameraFix = fix;
      _mapController!.animateCamera(CameraUpdate.newLatLngZoom(fix.point, 17));
      return;
    }
    // Only re-center automatically if the user moved significantly (>80m),
    // so minor GPS/BLE jitter never hijacks the map camera.
    final moved = Geolocator.distanceBetween(
      prev.point.latitude,
      prev.point.longitude,
      fix.point.latitude,
      fix.point.longitude,
    );
    if (moved > 80) {
      _lastCameraFix = fix;
      _mapController!.animateCamera(CameraUpdate.newLatLng(fix.point));
    }
  }

  @override
  void dispose() {
    _location.removeListener(_onLocationChanged);
    WidgetsBinding.instance.removeObserver(this);
    _location.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_selectedTab != 0) {
          setState(() => _selectedTab = 0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppleColors.systemGroupedBg,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: _selectedTab,
                children: [
                  Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        child: !_mapMounted
                            ? const ColoredBox(
                                color: AppleColors.systemGroupedBg,
                              )
                            : AnimatedBuilder(
                                animation: _location,
                                builder: (context, _) => GoogleMap(
                                  style: _modernMapStyle,
                                  initialCameraPosition: const CameraPosition(
                                    // Keep a useful portrait map visible until GPS provides a fix.
                                    target: LatLng(34.5, 105.0),
                                    zoom: 4.2,
                                  ),
                                  onMapCreated: (controller) {
                                    _mapController = controller;
                                    _onLocationChanged();
                                  },
                                  myLocationEnabled: false,
                                  myLocationButtonEnabled: false,
                                  compassEnabled: false,
                                  mapToolbarEnabled: false,
                                  zoomControlsEnabled: false,
                                  buildingsEnabled: true,
                                  markers: _location.fix == null
                                      ? {}
                                      : {_currentMarker(_location.fix!)},
                                  circles: _location.fix == null
                                      ? {}
                                      : {_accuracyCircle(_location.fix!)},
                                ),
                              ),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: Row(
                              children: [
                                AppleGlassSurface(
                                  borderRadius: 16,
                                  padding: const EdgeInsets.all(3),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(13),
                                    child: Image.asset(
                                      'assets/branding/app_logo.png',
                                      width: 40,
                                      height: 40,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: AppleGlassSurface(
                                    borderRadius: 18,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 15,
                                      vertical: 10,
                                    ),
                                    child: const Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '寻迹',
                                          style: TextStyle(
                                            color: AppleColors.label,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                        SizedBox(height: 1),
                                        Text(
                                          '实时位置 · 室内外衔接',
                                          style: TextStyle(
                                            color: AppleColors.secondaryLabel,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 16,
                        bottom: 318,
                        child: AppleGlassSurface(
                          borderRadius: 16,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: _recenter,
                              child: const SizedBox(
                                width: 46,
                                height: 46,
                                child: Icon(
                                  Icons.near_me_rounded,
                                  color: AppleColors.brand,
                                  size: 21,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 92,
                        child: SafeArea(
                          top: false,
                          child: AnimatedBuilder(
                            animation: _location,
                            builder: (context, _) => _LocationCard(
                              repository: _location,
                              onOpenSettings: _openSettings,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const TrackPage(),
                  DevicesPage(location: _location),
                  ProfilePage(location: _location),
                ],
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 6,
              child: SafeArea(
                top: false,
                child: _FloatingTabBar(
                  selectedIndex: _selectedTab,
                  onSelected: (index) => setState(() => _selectedTab = index),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _recenter() async {
    final fix = _location.fix;
    if (fix != null) {
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(fix.point, 17),
      );
    } else {
      await _location.refresh();
    }
  }

  Future<void> _openSettings() async {
    await Geolocator.openAppSettings();
  }

  Marker _currentMarker(PositionFix fix) => Marker(
    markerId: const MarkerId('phone-location'),
    position: fix.point,
    anchor: const Offset(0.5, 0.5),
    icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
    zIndexInt: 2,
  );

  Circle _accuracyCircle(PositionFix fix) => Circle(
    circleId: const CircleId('accuracy'),
    center: fix.point,
    radius: fix.accuracyMeters,
    fillColor: const Color(0x280F7F75),
    strokeColor: const Color(0x660F7F75),
    strokeWidth: 1,
  );
}

const _modernMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#F3F5F2"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#66736D"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#F7F8F5"}]},
  {"featureType":"administrative","elementType":"geometry.stroke","stylers":[{"color":"#D9E0DB"}]},
  {"featureType":"administrative.locality","elementType":"labels.text.fill","stylers":[{"color":"#53645D"}]},
  {"featureType":"landscape.natural","elementType":"geometry","stylers":[{"color":"#E8F0E9"}]},
  {"featureType":"poi","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"poi.business","elementType":"all","stylers":[{"visibility":"off"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#DCEBE1"}]},
  {"featureType":"poi.park","elementType":"labels.text.fill","stylers":[{"color":"#789181"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#FFFFFF"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#E7EBE8"}]},
  {"featureType":"road","elementType":"labels.text.fill","stylers":[{"color":"#78847E"}]},
  {"featureType":"road.arterial","elementType":"geometry.fill","stylers":[{"color":"#FCFDFC"}]},
  {"featureType":"road.highway","elementType":"geometry.fill","stylers":[{"color":"#E5ECE8"}]},
  {"featureType":"road.highway","elementType":"geometry.stroke","stylers":[{"color":"#D8E1DC"}]},
  {"featureType":"transit","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#DCECF0"}]},
  {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#71909A"}]}
]
''';

class _FloatingTabBar extends StatelessWidget {
  const _FloatingTabBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => AppleGlassSurface(
    borderRadius: 28,
    opacity: 0.84,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    child: SizedBox(
      height: 56,
      child: Row(
        children: [
          _TabButton(
            index: 0,
            selectedIndex: selectedIndex,
            onSelected: onSelected,
            icon: Icons.map_outlined,
            activeIcon: Icons.map_rounded,
            label: '首页',
          ),
          _TabButton(
            index: 1,
            selectedIndex: selectedIndex,
            onSelected: onSelected,
            icon: Icons.route_outlined,
            activeIcon: Icons.route_rounded,
            label: '轨迹',
          ),
          _TabButton(
            index: 2,
            selectedIndex: selectedIndex,
            onSelected: onSelected,
            icon: Icons.devices_other_outlined,
            activeIcon: Icons.devices_other_rounded,
            label: '设备',
          ),
          _TabButton(
            index: 3,
            selectedIndex: selectedIndex,
            onSelected: onSelected,
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: '我的',
          ),
        ],
      ),
    ),
  );
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.index,
    required this.selectedIndex,
    required this.onSelected,
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final int index;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final IconData icon;
  final IconData activeIcon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final selected = index == selectedIndex;
    final color = selected ? AppleColors.brand : AppleColors.secondaryLabel;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSelected(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: selected
                  ? AppleColors.brand.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(selected ? activeIcon : icon, color: color, size: 22),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.1,
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationCard extends StatefulWidget {
  const _LocationCard({required this.repository, required this.onOpenSettings});

  final LocationRepository repository;
  final VoidCallback onOpenSettings;

  @override
  State<_LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends State<_LocationCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final repository = widget.repository;
    final fix = repository.fix;
    final source = fix?.source;
    final isBle = source == PositionSource.ble;
    final color = isBle ? AppleColors.indigo : AppleColors.brand;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: AppleGlassSurface(
        borderRadius: 24,
        opacity: 0.88,
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 14, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1D1D6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Row(
                        children: [
                          AppleIconBadge(
                            icon: isBle
                                ? Icons.sensors_rounded
                                : Icons.gps_fixed_rounded,
                            color: color,
                            size: 36,
                            iconSize: 18,
                            radius: 11,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  repository.status,
                                  style: const TextStyle(
                                    color: AppleColors.label,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                if (!_expanded && fix != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '精度约 ${fix.accuracyMeters.round()} 米 · 更新 ${_timeAgo(fix.updatedAt)}',
                                    style: const TextStyle(
                                      color: AppleColors.secondaryLabel,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isBle ? '室内 BLE' : 'GPS',
                              style: TextStyle(
                                color: color,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _expanded
                                ? Icons.keyboard_arrow_down_rounded
                                : Icons.keyboard_arrow_up_rounded,
                            color: AppleColors.secondaryLabel,
                            size: 20,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _expanded
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Divider(
                              height: 1,
                              thickness: 0.6,
                              color: AppleColors.separator,
                            ),
                            const SizedBox(height: 12),
                            if (fix != null) ...[
                              Text(
                                '${fix.point.latitude.toStringAsFixed(6)}, ${fix.point.longitude.toStringAsFixed(6)}',
                                style: const TextStyle(
                                  color: AppleColors.label,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 18,
                                runSpacing: 8,
                                children: [
                                  _InfoItem(
                                    icon: Icons.center_focus_strong_rounded,
                                    label: '精度',
                                    value: '约 ${fix.accuracyMeters.round()} 米',
                                  ),
                                  _InfoItem(
                                    icon: isBle
                                        ? Icons.sensors_rounded
                                        : Icons.access_time_rounded,
                                    label: isBle ? '信标' : '更新',
                                    value: isBle
                                        ? '${fix.beaconCount} 枚'
                                        : _timeAgo(fix.updatedAt),
                                  ),
                                ],
                              ),
                              if (isBle) ...[
                                const SizedBox(height: 8),
                                Text(
                                  '估算可信度 ${((fix.confidence * 100).round())}%',
                                  style: const TextStyle(
                                    color: AppleColors.secondaryLabel,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ] else ...[
                              Text(
                                repository.errorMessage ??
                                    '请开启手机定位服务并允许应用访问位置。',
                                style: const TextStyle(
                                  color: AppleColors.secondaryLabel,
                                  height: 1.4,
                                  fontSize: 12.5,
                                ),
                              ),
                              if (repository.status.contains('权限'))
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: widget.onOpenSettings,
                                    icon: const Icon(
                                      Icons.settings_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('打开设置'),
                                  ),
                                ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(
                                  repository.bluetoothReady
                                      ? Icons.bluetooth_connected_rounded
                                      : Icons.bluetooth_rounded,
                                  size: 16,
                                  color: repository.bluetoothReady
                                      ? AppleColors.blue
                                      : AppleColors.tertiaryLabel,
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    repository.configuredBeacons == 0
                                        ? '室内定位待配置信标'
                                        : '${repository.detectedBeacons} / ${repository.configuredBeacons} 枚信标在线',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppleColors.secondaryLabel,
                                    ),
                                  ),
                                ),
                                if (repository.scanning) const _PulseDot(),
                              ],
                            ),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _timeAgo(DateTime time) {
    final seconds = DateTime.now().difference(time).inSeconds;
    if (seconds < 5) return '刚刚';
    if (seconds < 60) return '$seconds 秒前';
    return '${seconds ~/ 60} 分钟前';
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: AppleColors.secondaryLabel),
      const SizedBox(width: 5),
      Text(
        '$label ',
        style: const TextStyle(color: AppleColors.secondaryLabel, fontSize: 12),
      ),
      Text(
        value,
        style: const TextStyle(
          color: AppleColors.label,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    ],
  );
}

class _PulseDot extends StatelessWidget {
  const _PulseDot();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 7,
        height: 7,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppleColors.green,
            shape: BoxShape.circle,
          ),
        ),
      ),
      SizedBox(width: 5),
      Text(
        '扫描中',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppleColors.green,
        ),
      ),
    ],
  );
}
