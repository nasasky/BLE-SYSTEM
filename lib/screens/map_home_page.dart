import 'dart:ui';

import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/position_fix.dart';
import 'profile_page.dart';
import '../services/location_repository.dart';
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
    if (fix == null || fix == _lastCameraFix || _mapController == null) return;
    _lastCameraFix = fix;
    _mapController!.animateCamera(CameraUpdate.newLatLngZoom(fix.point, 17));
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
    final colors = Theme.of(context).colorScheme;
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
        backgroundColor: const Color(0xFFF2F3F6),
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
                            ? const ColoredBox(color: Color(0xFFF2F3F6))
                            : AnimatedBuilder(
                                animation: _location,
                                builder: (context, _) => GoogleMap(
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
                            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: _shadow,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.asset(
                                      'assets/branding/app_logo.png',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: _shadow,
                                    ),
                                    child: const Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '寻迹',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        SizedBox(height: 1),
                                        Text(
                                          '实时位置',
                                          style: TextStyle(
                                            color: Colors.black54,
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
                        right: 18,
                        bottom: 320,
                        child: FloatingActionButton.small(
                          heroTag: 'recenter',
                          backgroundColor: Colors.white,
                          foregroundColor: colors.primary,
                          elevation: 3,
                          onPressed: _recenter,
                          child: const Icon(Icons.my_location_rounded),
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
                  ProfilePage(location: _location),
                ],
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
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
    fillColor: const Color(0x33167D74),
    strokeColor: const Color(0x66167D74),
    strokeWidth: 1,
  );
}

class _FloatingTabBar extends StatelessWidget {
  const _FloatingTabBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x180E2F2C),
              blurRadius: 26,
              offset: Offset(0, 9),
            ),
          ],
        ),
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
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: '我的',
            ),
          ],
        ),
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
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : const Color(0xFF7B838B);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => onSelected(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: selected
                  ? color.withValues(alpha: 0.11)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(selected ? activeIcon : icon, color: color, size: 21),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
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
    final color = source == PositionSource.ble
        ? const Color(0xFF7A5AF8)
        : const Color(0xFF167D74);

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: _shadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 12, 12, 12),
                child: Row(
                  children: [
                    Icon(
                      source == PositionSource.ble
                          ? Icons.sensors_rounded
                          : Icons.gps_fixed_rounded,
                      color: color,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            repository.status,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (!_expanded && fix != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              '精度约 ${fix.accuracyMeters.round()} 米 · 更新 ${_timeAgo(fix.updatedAt)}',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        source == PositionSource.ble ? '室内 BLE' : 'GPS',
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.keyboard_arrow_up_rounded,
                      color: Colors.black45,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(15, 0, 15, 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Divider(height: 1),
                          const SizedBox(height: 11),
                          if (fix != null) ...[
                            Text(
                              '${fix.point.latitude.toStringAsFixed(6)}, ${fix.point.longitude.toStringAsFixed(6)}',
                              style: const TextStyle(
                                fontFeatures: [FontFeature.tabularFigures()],
                                fontSize: 13,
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
                                  icon: source == PositionSource.ble
                                      ? Icons.sensors_rounded
                                      : Icons.access_time_rounded,
                                  label: source == PositionSource.ble
                                      ? '信标'
                                      : '更新',
                                  value: source == PositionSource.ble
                                      ? '${fix.beaconCount} 枚'
                                      : _timeAgo(fix.updatedAt),
                                ),
                              ],
                            ),
                            if (source == PositionSource.ble) ...[
                              const SizedBox(height: 8),
                              Text(
                                '估算可信度 ${((fix.confidence * 100).round())}%',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ] else ...[
                            Text(
                              repository.errorMessage ?? '请开启手机定位服务并允许应用访问位置。',
                              style: const TextStyle(
                                color: Colors.black54,
                                height: 1.4,
                                fontSize: 12,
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
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Icon(
                                repository.bluetoothReady
                                    ? Icons.bluetooth_connected_rounded
                                    : Icons.bluetooth_rounded,
                                size: 16,
                                color: repository.bluetoothReady
                                    ? const Color(0xFF3A78D4)
                                    : Colors.black38,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  repository.configuredBeacons == 0
                                      ? '室内定位待配置信标'
                                      : '${repository.detectedBeacons} / ${repository.configuredBeacons} 枚信标在线',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.black54,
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
    children: [
      Icon(icon, size: 16, color: Colors.black45),
      const SizedBox(width: 6),
      Text(
        '$label  ',
        style: const TextStyle(color: Colors.black45, fontSize: 12),
      ),
      Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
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
            color: Color(0xFF32B48D),
            shape: BoxShape.circle,
          ),
        ),
      ),
      SizedBox(width: 5),
      Text('扫描中', style: TextStyle(fontSize: 11, color: Color(0xFF32B48D))),
    ],
  );
}

const _shadow = [
  BoxShadow(color: Color(0x140E2F2C), blurRadius: 18, offset: Offset(0, 6)),
];
