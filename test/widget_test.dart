import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthylife_ai/data/recipe_inspirations.dart';
import 'package:healthylife_ai/main.dart';
import 'package:healthylife_ai/models/health_models.dart';
import 'package:healthylife_ai/screens/activity_screen.dart';
import 'package:healthylife_ai/services/health_recommendations.dart';
import 'package:healthylife_ai/services/health_state.dart';
import 'package:healthylife_ai/theme/app_theme.dart';
import 'package:healthylife_ai/utils/date_utils.dart';
import 'package:healthylife_ai/widgets/app_bottom_navigation.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('10 menu inspirations use 10 distinct healthy food images', () {
    expect(kMenuInspirations.length, 10);
    final uniqueImages = kMenuInspirations.map((r) => r.imagePath).toSet();
    expect(uniqueImages.length, 10);
    for (final recipe in kMenuInspirations) {
      expect(recipe.ingredients, isNotEmpty);
      expect(recipe.steps, isNotEmpty);
      expect(recipe.calories, greaterThan(0));
    }
  });

  test('HealthState persists profile, meal CRUD, favorites, schedule, workout',
      () async {
    final state = HealthState();
    await state.load();
    final today = AppDateUtils.today();

    state.updateProfile(
      name: 'Raka Pratama',
      age: 26,
      gender: 'Laki-laki',
      height: 175,
      weight: 72,
      targetWeight: 68,
      healthGoals: [HealthGoal.loseWeight],
    );
    expect(state.bmi, closeTo(23.51, 0.05));

    // Add custom meal & mark favorite + consumed
    const customMeal = MealItem(
      id: 'custom_test_1',
      category: MealCategory.breakfast,
      name: 'Chia Protein Bowl',
      calories: 340,
      proteinGrams: 20,
    );
    state.addMeal(today, customMeal);
    state.toggleMealConsumed(today, 'custom_test_1');
    state.toggleMealFavorite(today, 'custom_test_1');

    // Add & edit schedule item
    const customSched = ScheduleItem(
      id: 'sched_test_1',
      title: 'Meditasi Pagi',
      subtitle: 'Fokus napas',
      timeLabel: '06.30',
      isCustom: true,
      reminderEnabled: true,
    );
    state.addScheduleItem(today, customSched);
    state.updateScheduleItem(
      today,
      customSched.copyWith(title: 'Meditasi Pagi 15m'),
    );
    state.toggleScheduleItem(today, 'sched_test_1');

    // Complete workout
    final workout = HealthRecommendations.catalog.first;
    state.completeWorkout(today, workout, elapsedSeconds: 600);

    // Reload fresh state from SharedPreferences
    final reloaded = HealthState();
    await reloaded.load();

    expect(reloaded.name, 'Raka Pratama');
    expect(reloaded.favoriteMeals.any((m) => m.name == 'Chia Protein Bowl'),
        isTrue);
    final log = reloaded.logForDate(today);
    expect(
      log.meals.any((m) => m.id == 'custom_test_1' && m.isConsumed),
      isTrue,
    );
    expect(
      log.schedules
          .any((s) => s.title == 'Meditasi Pagi 15m' && s.isCompleted),
      isTrue,
    );
    expect(reloaded.allWorkoutHistory.length, 1);
    expect(reloaded.allWorkoutHistory.first.title, workout.title);
  });

  testWidgets('Mobile & Desktop responsive layouts + Carousel autoplay',
      (tester) async {
    // Test mobile layout (390x844)
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = HealthState();
    await state.load();

    await tester.pumpWidget(MyApp(isLoggedIn: true, healthState: state));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(AppBottomNavigation), findsOneWidget);
    expect(find.textContaining('Halo,'), findsOneWidget);
    expect(find.text('01 / 10'), findsOneWidget);

    // Verify carousel auto-advances after 3.6s
    await tester.pump(const Duration(milliseconds: 3600));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('02 / 10'), findsOneWidget);

    // Switch across all 5 tabs cleanly
    await tester.tap(find.text('Meal Plan'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('NUTRISI HARIAN'), findsOneWidget);

    await tester.tap(find.text('Jadwal'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Timeline Aktivitas'), findsOneWidget);

    await tester.tap(find.text('Olahraga'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('TARGET OLAHRAGA HARIAN'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Indeks Massa Tubuh (BMI)'), findsOneWidget);

    // Test desktop layout (1280x900)
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AppDesktopNavigation), findsOneWidget);
  });

  testWidgets('Workout session timer ticks and freezes while paused',
      (tester) async {
    final state = HealthState();
    await state.load();
    final workout = HealthRecommendations.catalog.first;

    await tester.pumpWidget(
      HealthScope(
        state: state,
        child: MaterialApp(
          theme: buildAppTheme(),
          home: WorkoutSessionScreen(
            workout: workout,
            date: AppDateUtils.today(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('00:00'), findsOneWidget);

    // Advance 3 seconds while running
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:03'), findsOneWidget);

    // Pause timer
    await tester.tap(find.text('Pause'));
    await tester.pump();

    // Advance 4 seconds while paused -> must stay frozen at 00:03
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('00:03'), findsOneWidget);

    // Finish workout
    await tester.tap(find.text('Selesai'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Hebat!'), findsOneWidget);
    expect(state.allWorkoutHistory.length, 1);
  });

  testWidgets(
      'Narrow 360px mobile & 768px tablet viewports + Recipe Detail & Schedule FAB',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = HealthState();
    await state.load();

    await tester.pumpWidget(MyApp(isLoggedIn: true, healthState: state));
    await tester.pump(const Duration(milliseconds: 600));

    // Scroll outer vertical scroll view to Carousel "Lihat Resep" and open Recipe Detail
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -220),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Lihat Resep').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Informasi Nutrisi'), findsOneWidget);
    expect(find.text('Bahan-Bahan'), findsOneWidget);
    expect(find.text('Cara Memasak'), findsOneWidget);

    // Return back to Home
    await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Open Schedule & tap FAB to add activity
    await tester.tap(find.text('Jadwal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Tambah Aktivitas'), findsOneWidget);
    Navigator.of(tester.element(find.text('Tambah Aktivitas'))).pop();
    await tester.pump(const Duration(milliseconds: 400));

    // Verify 768x1024 Tablet layout across tabs
    tester.view.physicalSize = const Size(768, 1024);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Meal Plan'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Meal Plan'), findsWidgets);
  });

  testWidgets('Dark mode and light mode toggle updates theme, colors, and persists',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final state = HealthState();
    await state.load();
    expect(state.isDarkMode, isFalse);

    await tester.pumpWidget(MyApp(isLoggedIn: true, healthState: state));
    await tester.pump(const Duration(milliseconds: 500));

    // Verify starts in light mode
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    expect(AppColors.background, const Color(0xFFF5F8F6));

    // Navigate to Profile/Settings tab and enable Dark Mode
    await tester.tap(find.text('Profil'));
    await tester.pump(const Duration(milliseconds: 400));

    final darkSwitch = find.widgetWithText(SwitchListTile, 'Mode Gelap (Dark Mode)');
    await tester.ensureVisible(darkSwitch);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(darkSwitch);
    await tester.pump(const Duration(milliseconds: 400));

    expect(state.isDarkMode, isTrue);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(AppColors.background, const Color(0xFF0F1714));
    expect(AppColors.surface, const Color(0xFF16221D));
    expect(AppColors.textPrimary, const Color(0xFFECFDF5));

    // Verify dark mode persists across app reload
    final reloaded = HealthState();
    await reloaded.load();
    expect(reloaded.isDarkMode, isTrue);

    // Toggle back to Light Mode
    await tester.tap(darkSwitch);
    await tester.pump(const Duration(milliseconds: 400));

    expect(state.isDarkMode, isFalse);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    expect(AppColors.background, const Color(0xFFF5F8F6));
    expect(AppColors.surface, const Color(0xFFFFFFFF));
  });
}
