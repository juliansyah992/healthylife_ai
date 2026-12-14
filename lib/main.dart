import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/auth_screens.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'services/health_state.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final isLoggedIn = await AuthService.checkLoginStatus();
  final healthState = HealthState();
  await healthState.checkPermission();
  await healthState.initNotifications();
  await healthState.load();
  runApp(MyApp(isLoggedIn: isLoggedIn, healthState: healthState));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  final HealthState healthState;

  const MyApp({
    super.key,
    required this.isLoggedIn,
    required this.healthState,
  });

  @override
  Widget build(BuildContext context) {
    return HealthScope(
      state: healthState,
      child: ListenableBuilder(
        listenable: healthState,
        builder: (context, _) {
          AppColors.isDark = healthState.isDarkMode;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'VYRA',
            theme: buildAppTheme(isDarkMode: false),
            darkTheme: buildAppTheme(isDarkMode: true),
            themeMode:
                healthState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            scrollBehavior: const WellnessScrollBehavior(),
            initialRoute: isLoggedIn ? '/home' : '/auth',
            routes: {
              '/auth': (context) => const WelcomeScreen(),
              '/home': (context) => const MainShell(),
            },
          );
        },
      ),
    );
  }
}
