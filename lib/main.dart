import 'package:material_ui/material_ui.dart';

import 'screens/splash_poster_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LocateApp());
}

class LocateApp extends StatelessWidget {
  const LocateApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF167D74);
    return MaterialApp(
      title: '寻迹',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          surface: const Color(0xFFF7F8F7),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8F7),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      home: const SplashPosterPage(),
    );
  }
}
