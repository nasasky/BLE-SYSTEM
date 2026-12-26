import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../widgets/apple_ui.dart';

class TrackPage extends StatefulWidget {
  const TrackPage({super.key});

  @override
  State<TrackPage> createState() => _TrackPageState();
}

class _TrackPageState extends State<TrackPage> {
  int _filterIndex = 0;
  bool _loading = false;
  List<TrackRecord> _tracks = const [];

  @override
  void initState() {
    super.initState();
    _loadTracks();
  }

  Future<void> _loadTracks() async {
    await ApiClient.instance.ensureLoaded();
    if (!ApiClient.instance.isLoggedIn) return;
    setState(() => _loading = true);
    try {
      final rows = await ApiClient.instance.fetchMyTracks();
      if (mounted) setState(() => _tracks = rows);
    } catch (_) {
      // Keep previous list if offline.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<TrackRecord> get _filtered {
    final now = DateTime.now();
    if (_filterIndex == 1) {
      return _tracks
          .where((t) => now.difference(t.recordedAt).inDays < 7)
          .toList();
    }
    if (_filterIndex == 2) {
      return _tracks
          .where((t) => now.difference(t.recordedAt).inDays < 30)
          .toList();
    }
    return _tracks;
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadTracks,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 118),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '轨迹',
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
                                '云端同步的历史定位记录',
                                style: TextStyle(
                                  color: AppleColors.secondaryLabel,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _loadTracks,
                          icon: const Icon(
                            Icons.refresh_rounded,
                            color: AppleColors.brand,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    AppleSegmentedControl(
                      labels: const ['全部', '本周', '本月'],
                      selectedIndex: _filterIndex,
                      onChanged: (index) =>
                          setState(() => _filterIndex = index),
                    ),
                    const SizedBox(height: 18),
                    if (_loading && items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (items.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
                        decoration: appleCardDecoration(radius: 24),
                        child: Column(
                          children: [
                            const AppleIconBadge(
                              icon: Icons.route_rounded,
                              color: AppleColors.brand,
                              size: 72,
                              iconSize: 34,
                              radius: 22,
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              '还没有轨迹记录',
                              style: TextStyle(
                                color: AppleColors.label,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              ApiClient.instance.isLoggedIn
                                  ? '产生定位后将自动批量上报到云端，下拉可刷新。'
                                  : '登录账号后可同步并回看云端历史轨迹。',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppleColors.secondaryLabel,
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        decoration: appleCardDecoration(radius: 22),
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 1,
                            indent: 66,
                            color: AppleColors.separator,
                          ),
                          itemBuilder: (_, index) {
                            final t = items[index];
                            final isBle = t.source == 'ble';
                            final time = t.recordedAt.toLocal();
                            final timeStr =
                                '${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')} '
                                '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}';
                            return ListTile(
                              leading: AppleIconBadge(
                                icon: isBle
                                    ? Icons.bluetooth_rounded
                                    : Icons.gps_fixed_rounded,
                                color: isBle
                                    ? AppleColors.indigo
                                    : AppleColors.brand,
                                size: 38,
                                iconSize: 18,
                                radius: 12,
                              ),
                              title: Text(
                                '${t.latitude.toStringAsFixed(5)}, ${t.longitude.toStringAsFixed(5)}',
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppleColors.label,
                                ),
                              ),
                              subtitle: Text(
                                '${isBle ? '室内信标' : 'GPS'} · 精度 ±${t.accuracyMeters.round()}m · $timeStr',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppleColors.secondaryLabel,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
