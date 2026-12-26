import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import 'login_page.dart';
import 'map_home_page.dart';

class SplashPosterPage extends StatefulWidget {
  const SplashPosterPage({super.key});

  @override
  State<SplashPosterPage> createState() => _SplashPosterPageState();
}

class _SplashPosterPageState extends State<SplashPosterPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward();
  Timer? _timer;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 5), _openLogin);
  }

  Future<void> _openLogin() async {
    if (!mounted || _opening) return;
    _opening = true;
    try {
      await ApiClient.instance.ensureLoaded();
    } catch (_) {
      // Fall back to login page if local storage is unavailable.
    }
    if (!mounted) return;
    final Widget nextPage = ApiClient.instance.isLoggedIn
        ? const MapHomePage()
        : const LoginPage();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, animation, _) => nextPage,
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
    return Scaffold(
      backgroundColor: const Color(0xFF071F2A),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _openLogin,
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _entrance, curve: Curves.easeOut),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/branding/splash_cover.jpg',
                fit: BoxFit.cover,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x33071F2A),
                      Colors.transparent,
                      Color(0x99071F2A),
                    ],
                    stops: [0, 0.55, 1],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(26, 18, 26, 28),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          child: const Text(
                            '跳过',
                            style: TextStyle(
                              color: Color(0xE6FFFFFF),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/branding/app_logo.png',
                              width: 42,
                              height: 42,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '寻迹',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'GPS 定位 · BLE 信标 · 室内外衔接',
                                style: TextStyle(
                                  color: Color(0xB8FFFFFF),
                                  fontSize: 12,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
