import 'package:material_ui/material_ui.dart';

import 'screens/splash_poster_page.dart';
import 'widgets/apple_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LocateApp());
}

class LocateApp extends StatelessWidget {
  const LocateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '寻迹',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppleColors.brand,
          surface: AppleColors.systemGroupedBg,
        ),
        scaffoldBackgroundColor: AppleColors.systemGroupedBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      home: const SplashPosterPage(),
    );
  }
}
