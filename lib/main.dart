import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/auth_screens.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'services/health_state.dart';
import 'services/notification_service.dart';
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

class MyApp extends StatefulWidget {
  final bool isLoggedIn;
  final HealthState healthState;

  const MyApp({
    super.key,
    required this.isLoggedIn,
    required this.healthState,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<({String title, String body})>? _notifSub;

  @override
  void initState() {
    super.initState();
    _notifSub = NotificationService.inAppNotifications.listen((notif) {
      final messenger = _messengerKey.currentState;
      if (messenger == null) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            backgroundColor: AppColors.primaryDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: Row(
              children: [
                const Icon(
                  Icons.notifications_active_rounded,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notif.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notif.body,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HealthScope(
      state: widget.healthState,
      child: ListenableBuilder(
        listenable: widget.healthState,
        builder: (context, _) {
          AppColors.isDark = widget.healthState.isDarkMode;
          return MaterialApp(
            scaffoldMessengerKey: _messengerKey,
            debugShowCheckedModeBanner: false,
            title: 'VYRA',
            theme: buildAppTheme(isDarkMode: false),
            darkTheme: buildAppTheme(isDarkMode: true),
            themeMode:
                widget.healthState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            scrollBehavior: const WellnessScrollBehavior(),
            initialRoute: widget.isLoggedIn ? '/home' : '/auth',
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
