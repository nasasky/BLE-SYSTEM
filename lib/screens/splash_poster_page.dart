import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'login_page.dart';

class SplashPosterPage extends StatefulWidget {
  const SplashPosterPage({super.key});

  @override
  State<SplashPosterPage> createState() => _SplashPosterPageState();
}

class _SplashPosterPageState extends State<SplashPosterPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..forward();
  Timer? _timer;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1750), _openLogin);
  }

  void _openLogin() {
    if (!mounted || _opening) return;
    _opening = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, animation, _) => const LoginPage(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const mint = Color(0xFFB8F1DE);
    return Scaffold(
      backgroundColor: const Color(0xFF082F35),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _openLogin,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0D5E5A),
                    Color(0xFF0A4249),
                    Color(0xFF071F2A),
                  ],
                  stops: [0, 0.48, 1],
                ),
              ),
            ),
            const Positioned.fill(
              child: CustomPaint(painter: _PosterMapPainter()),
            ),
            Positioned(
              top: -90,
              right: -110,
              child: IgnorePointer(
                child: Container(
                  width: 330,
                  height: 330,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        mint.withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
                child: FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _entrance,
                    curve: Curves.easeOut,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PosterMasthead(),
                      const Spacer(flex: 2),
                      Text(
                        '此刻所在，\n一目了然。',
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              color: Colors.white,
                              height: 1.13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.4,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '实时位置 · 清晰方向 · 室内外衔接',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const Spacer(flex: 2),
                      Center(
                        child: SizedBox(
                          width: 250,
                          height: 250,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 228,
                                height: 228,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.12),
                                  ),
                                ),
                              ),
                              Container(
                                width: 174,
                                height: 174,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.035),
                                  border: Border.all(
                                    color: mint.withValues(alpha: 0.22),
                                  ),
                                ),
                              ),
                              Container(
                                width: 122,
                                height: 122,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      const Color(0xFF8CE1C6),
                                      const Color(0xFF1B9383)
                                          .withValues(alpha: 0.4),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: mint.withValues(alpha: 0.2),
                                      blurRadius: 42,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.location_on_rounded,
                                color: Color(0xFFF4FFFC),
                                size: 130,
                              ),
                              Positioned(
                                right: 32,
                                bottom: 38,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: mint,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: mint.withValues(alpha: 0.65),
                                        blurRadius: 15,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(flex: 2),
                      Row(
                        children: [
                          const Expanded(
                            child: _FeatureLine(
                              icon: Icons.gps_fixed_rounded,
                              title: 'GPS 定位',
                              subtitle: '室外实时',
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 35,
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          const SizedBox(width: 18),
                          const Expanded(
                            child: _FeatureLine(
                              icon: Icons.bluetooth_searching_rounded,
                              title: 'BLE 信标',
                              subtitle: '室内辅助',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 1,
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'SEEK YOUR POSITION',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.48),
                              fontSize: 9,
                              letterSpacing: 2.1,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              height: 1,
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosterMasthead extends StatelessWidget {
  const _PosterMasthead();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Image.asset(
          'assets/branding/app_logo.png',
          width: 42,
          height: 42,
          fit: BoxFit.cover,
        ),
      ),
      const SizedBox(width: 11),
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '寻迹',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'LOCATION AWARENESS',
            style: TextStyle(
              color: Color(0x99FFFFFF),
              fontSize: 8,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
      const Spacer(),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withValues(alpha: 0.06),
        ),
        child: const Text(
          'POSITION / 01',
          style: TextStyle(
            color: Color(0xDFFFFFFF),
            fontSize: 8,
            letterSpacing: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 19, color: const Color(0xFFB8F1DE)),
      const SizedBox(width: 9),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(color: Color(0xAFFFFFFF), fontSize: 10),
          ),
        ],
      ),
    ],
  );
}

class _PosterMapPainter extends CustomPainter {
  const _PosterMapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFB8F1DE).withValues(alpha: 0.09);
    final width = size.width;
    final height = size.height;

    for (var index = 0; index < 8; index++) {
      final offset = index * 28.0;
      final path = Path()
        ..moveTo(-40, height * 0.22 + offset)
        ..cubicTo(
          width * 0.24,
          height * 0.10 + offset,
          width * 0.48,
          height * 0.36 + offset,
          width + 45,
          height * 0.20 + offset,
        );
      canvas.drawPath(path, linePaint);
    }

    for (var index = 0; index < 7; index++) {
      final y = height * 0.28 + index * 36.0;
      final route = Path()
        ..moveTo(width * 0.77, y)
        ..lineTo(width * 0.58, y + 34)
        ..lineTo(width * 0.70, y + 81)
        ..lineTo(width * 0.49, y + 125);
      canvas.drawPath(route, linePaint..strokeWidth = 0.7);
    }

    final nodePaint = Paint()
      ..color = const Color(0xFFB8F1DE).withValues(alpha: 0.3);
    for (var index = 0; index < 8; index++) {
      final angle = index * math.pi / 4;
      final point = Offset(
        width * 0.82 + math.cos(angle) * 46,
        height * 0.55 + math.sin(angle) * 46,
      );
      canvas.drawCircle(point, 2.2, nodePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PosterMapPainter oldDelegate) => false;
}
