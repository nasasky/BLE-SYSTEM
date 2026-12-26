import 'package:material_ui/material_ui.dart';

import '../widgets/apple_ui.dart';

class TrackPage extends StatefulWidget {
  const TrackPage({super.key});

  @override
  State<TrackPage> createState() => _TrackPageState();
}

class _TrackPageState extends State<TrackPage> {
  int _filterIndex = 0;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 118),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '轨迹',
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
                  '回看走过的路',
                  style: TextStyle(
                    color: AppleColors.secondaryLabel,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 22),
                AppleSegmentedControl(
                  labels: const ['全部', '本周', '本月'],
                  selectedIndex: _filterIndex,
                  onChanged: (index) => setState(() => _filterIndex = index),
                ),
                const SizedBox(height: 18),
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
                      const Text(
                        '开启轨迹记录后，行走路线和定位点会保存在这里。',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppleColors.secondaryLabel,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppleColors.systemGroupedBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: AppleColors.secondaryLabel,
                            ),
                            SizedBox(width: 6),
                            Text(
                              '轨迹记录功能将在下一阶段接入',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppleColors.secondaryLabel,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
