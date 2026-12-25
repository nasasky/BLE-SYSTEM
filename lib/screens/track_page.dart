import 'package:material_ui/material_ui.dart';

class TrackPage extends StatelessWidget {
  const TrackPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 118),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '轨迹',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  const Text('回看走过的路', style: TextStyle(color: Colors.black54)),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      _FilterChip(label: '全部', selected: true),
                      const SizedBox(width: 8),
                      const _FilterChip(label: '本周'),
                      const SizedBox(width: 8),
                      const _FilterChip(label: '本月'),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 34, 22, 30),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: const Color(0xFFE9ECEA)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 86,
                          height: 86,
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.route_rounded,
                            size: 38,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 19),
                        Text(
                          '还没有轨迹记录',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '开启轨迹记录后，行走路线和定位点会保存在这里。',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black54, height: 1.5),
                        ),
                        const SizedBox(height: 21),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F6F5),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 17,
                                color: Colors.black45,
                              ),
                              SizedBox(width: 7),
                              Text(
                                '轨迹记录功能将在下一阶段接入',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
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
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, this.selected = false});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
    decoration: BoxDecoration(
      color: selected ? Theme.of(context).colorScheme.primary : Colors.white,
      borderRadius: BorderRadius.circular(30),
      border: selected ? null : Border.all(color: const Color(0xFFE5E9E7)),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: selected ? Colors.white : Colors.black54,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
