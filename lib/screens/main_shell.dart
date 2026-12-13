import 'package:flutter/material.dart';
import '../widgets/app_bottom_navigation.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/motion_widgets.dart';
import 'activity_screen.dart';
import 'home_screen.dart';
import 'meal_plan_screen.dart';
import 'schedule_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;

  const MainShell({super.key, this.initialIndex = 0});

  static MainShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<MainShellState>();

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  late int _index = widget.initialIndex;
  late final AnimationController _transitionCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1.0,
  );

  void setTab(int tabIndex) {
    if (tabIndex < 0 || tabIndex >= 5 || tabIndex == _index) return;
    setState(() => _index = tabIndex);
    if (!MediaQuery.disableAnimationsOf(context)) {
      _transitionCtrl.forward(from: 0.65);
    }
  }

  @override
  void dispose() {
    _transitionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final isDesktop = Responsive.isDesktop(context);
    final pages = [
      HomeScreen(onSwitchTab: setTab),
      const MealPlanScreen(),
      const ScheduleScreen(),
      const ActivityScreen(),
      const SettingsScreen(),
    ];

    final content = FadeTransition(
      opacity: CurvedAnimation(
        parent: _transitionCtrl,
        curve: Curves.easeOutCubic,
      ),
      child: IndexedStack(
        index: _index,
        children: pages,
      ),
    );

    if (isDesktop) {
      return Scaffold(
        body: WellnessBackground(
          child: Row(
            children: [
              AppDesktopNavigation(
                currentIndex: _index,
                onTap: setTab,
              ),
              Expanded(child: content),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: WellnessBackground(child: content),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _index,
        onTap: setTab,
      ),
    );
  }
}
