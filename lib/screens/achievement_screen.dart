import 'package:flutter/material.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AchievementScreen extends StatelessWidget {
  const AchievementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final log = state.todayLog;
    final consumedMeals = log.meals.where((m) => m.isConsumed).length;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Pencapaian'),
      ),
      body: WellnessBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              AppCard(
                color: AppColors.primarySoft,
                borderColor: AppColors.primary.withValues(alpha: 0.2),
                padding: const EdgeInsets.all(22),
                radius: AppTheme.radiusXl,
                child: Column(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 46,
                      color: AppColors.calorieDark,
                    ),
                    const SizedBox(height: 6),
                    const Text('Konsistensi Sehat', style: AppTextStyles.h1),
                    const SizedBox(height: 4),
                    Text(
                      'Target: ${state.healthGoalsSummary}',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMuted,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Terus jaga kebiasaan baikmu setiap hari!',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const SectionHeader(title: 'Badge Harian'),
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth > 540 ? 3 : 2;
                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.05,
                    children: [
                      BadgeTile(
                        icon: Icons.water_drop_rounded,
                        title: 'Minum Cukup',
                        subtitle:
                            '${log.waterGlasses}/${state.dailyWaterTarget} gelas',
                        unlocked: log.waterGlasses >= state.dailyWaterTarget,
                      ),
                      BadgeTile(
                        icon: Icons.directions_run_rounded,
                        title: 'Olahraga Rutin',
                        subtitle:
                            '${log.exerciseMinutes}/${state.dailyExerciseTarget} mnt',
                        unlocked:
                            log.exerciseMinutes >= state.dailyExerciseTarget,
                      ),
                      BadgeTile(
                        icon: Icons.restaurant_rounded,
                        title: 'Meal Plan',
                        subtitle: '$consumedMeals/${log.meals.length} menu',
                        unlocked: consumedMeals >= 3,
                      ),
                      BadgeTile(
                        icon: Icons.directions_walk_rounded,
                        title: 'Langkah Aktif',
                        subtitle:
                            '${log.steps}/${state.dailyStepsTarget} langkah',
                        unlocked: log.steps >= state.dailyStepsTarget,
                      ),
                      BadgeTile(
                        icon: Icons.nightlight_rounded,
                        title: 'Tidur Cukup',
                        subtitle: '${log.sleepHours.toStringAsFixed(1)} jam',
                        unlocked: log.sleepHours >= 7.0,
                      ),
                      const BadgeTile(
                        icon: Icons.spa_rounded,
                        title: 'Healthy Mind',
                        subtitle: 'Aktif hari ini',
                        unlocked: true,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
        ),
      ),
    );
  }
}
