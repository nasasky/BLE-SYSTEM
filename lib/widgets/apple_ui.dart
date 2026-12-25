import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Apple-inspired design tokens & reusable surfaces with flat clarity and subtle 3D depth.
abstract final class AppleColors {
  static const systemGroupedBg = Color(0xFFF2F2F7);
  static const cardBg = Color(0xFFFFFFFF);
  static const label = Color(0xFF1C1C1E);
  static const secondaryLabel = Color(0xFF8E8E93);
  static const tertiaryLabel = Color(0xFFAEAEB2);
  static const separator = Color(0xFFE5E5EA);
  static const fill = Color(0xFFE9E9EE);
  static const brand = Color(0xFF0F7F75);
  static const brandLight = Color(0xFF1CA395);
  static const blue = Color(0xFF007AFF);
  static const indigo = Color(0xFF5856D6);
  static const green = Color(0xFF34C759);
  static const orange = Color(0xFFFF9500);
}

/// Soft multi-layer ambient shadow for subtle iOS elevation without harsh borders.
const List<BoxShadow> appleCardShadow = [
  BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 20,
    offset: Offset(0, 6),
  ),
  BoxShadow(
    color: Color(0x06000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  ),
];

/// Stronger floating shadow for map overlays and floating tab bar.
const List<BoxShadow> appleFloatingShadow = [
  BoxShadow(
    color: Color(0x180B2220),
    blurRadius: 28,
    offset: Offset(0, 10),
  ),
  BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 6,
    offset: Offset(0, 2),
  ),
];

BoxDecoration appleCardDecoration({double radius = 22}) => BoxDecoration(
  color: AppleColors.cardBg,
  borderRadius: BorderRadius.circular(radius),
  boxShadow: appleCardShadow,
);

/// Frosted-glass surface inspired by Apple Maps & iOS Control Center.
class AppleGlassSurface extends StatelessWidget {
  const AppleGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.padding,
    this.opacity = 0.82,
    this.blur = 24,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double opacity;
  final double blur;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(borderRadius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.9),
            width: 0.9,
          ),
          boxShadow: appleFloatingShadow,
        ),
        child: child,
      ),
    ),
  );
}

/// iOS-style squircle icon badge with subtle top-to-bottom 3D gradient.
class AppleIconBadge extends StatelessWidget {
  const AppleIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 38,
    this.iconSize = 20,
    this.radius = 11,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(color, Colors.white, 0.18)!,
          color,
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.28),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Icon(icon, color: Colors.white, size: iconSize),
  );
}

/// Elevated Apple-style primary action button with soft gradient and depth.
class ApplePrimaryButton extends StatelessWidget {
  const ApplePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 52,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppleColors.brandLight, AppleColors.brand],
      ),
      boxShadow: [
        BoxShadow(
          color: AppleColors.brand.withValues(alpha: 0.3),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.white, size: 19),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// iOS-style sliding segmented control.
class AppleSegmentedControl extends StatelessWidget {
  const AppleSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 38,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: const Color(0xFFE3E3E8),
      borderRadius: BorderRadius.circular(12),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final segmentWidth = constraints.maxWidth / labels.length;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              left: selectedIndex * segmentWidth,
              top: 0,
              bottom: 0,
              width: segmentWidth,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(9.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(i),
                      child: Center(
                        child: Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: i == selectedIndex
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: i == selectedIndex
                                ? AppleColors.label
                                : AppleColors.secondaryLabel,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}
