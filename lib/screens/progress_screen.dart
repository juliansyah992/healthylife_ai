import 'package:flutter/material.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../utils/date_utils.dart';
import '../widgets/common_widgets.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final today = AppDateUtils.today();
    final log = state.todayLog;
    final macros = state.consumedMacros;
    final progress = state.dailyProgress(today);
    final progressPct = (progress * 100).round();
    final points = state.weeklyProgressPoints;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Progress & Statistik'),
      ),
      body: WellnessBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(title: 'Ringkasan Kesehatan'),
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      radius: AppTheme.radiusXl,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Berat Badan Saat Ini',
                                    style: AppTextStyles.caption,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${state.weight.toStringAsFixed(1)} kg',
                                    style: AppTextStyles.display,
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  'Target ${state.targetWeight.toStringAsFixed(1)} kg',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Asupan Makronutrisi Hari Ini',
                            style: AppTextStyles.label,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      Text('${macros.protein}g', style: AppTextStyles.h2.copyWith(color: AppColors.primary)),
                                      const Text('Protein', style: AppTextStyles.caption),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentGoldSoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      Text('${macros.carbs}g', style: AppTextStyles.h2.copyWith(color: AppColors.accentGoldDark)),
                                      const Text('Karbo', style: AppTextStyles.caption),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.hydrationSoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      Text('${macros.fat}g', style: AppTextStyles.h2.copyWith(color: AppColors.hydration)),
                                      const Text('Lemak', style: AppTextStyles.caption),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Tren Kepatuhan 7 Hari Terakhir',
                            style: AppTextStyles.label,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 132,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: points.map((pt) {
                                final barFactor = pt.value.clamp(0.08, 1.0);
                                return Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${(pt.value * 100).round()}%',
                                          style: AppTextStyles.label.copyWith(fontSize: 10),
                                        ),
                                        const SizedBox(height: 4),
                                        Expanded(
                                          child: Align(
                                            alignment: Alignment.bottomCenter,
                                            child: TweenAnimationBuilder<double>(
                                              tween: Tween<double>(begin: 0, end: barFactor),
                                              duration: AppMotion.duration(context, 420),
                                              curve: Curves.easeOutCubic,
                                              builder: (context, v, _) {
                                                return FractionallySizedBox(
                                                  heightFactor: v,
                                                  widthFactor: 0.72,
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      color: AppColors.primary,
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(pt.label, style: AppTextStyles.label),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Fokus: ${state.healthGoalsSummary} (${state.goalDuration})',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount = constraints.maxWidth > 520 ? 4 : 2;
                        return GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: crossAxisCount == 4 ? 1.1 : 1.1,
                          children: [
                            StatCard(
                              title: 'Kalori Hari Ini',
                              value: AppDateUtils.formatNumber(log.consumedCalories),
                              subtitle: 'dari ${AppDateUtils.formatNumber(state.dailyCalorieTarget)} kkal',
                              icon: Icons.local_fire_department_rounded,
                              iconColor: AppColors.calorieDark,
                              iconBg: AppColors.calorieSoft,
                            ),
                            StatCard(
                              title: 'Olahraga',
                              value: '${log.exerciseMinutes} mnt',
                              subtitle: 'target ${state.dailyExerciseTarget} mnt',
                              icon: Icons.directions_run_rounded,
                              iconColor: AppColors.primary,
                              iconBg: AppColors.primarySoft,
                            ),
                            StatCard(
                              title: 'Minum Air',
                              value: '${log.waterGlasses}/${state.dailyWaterTarget}',
                              subtitle: 'gelas hari ini',
                              icon: Icons.water_drop_rounded,
                              iconColor: AppColors.hydration,
                              iconBg: AppColors.hydrationSoft,
                            ),
                            StatCard(
                              title: 'Tidur',
                              value: '${log.sleepHours.toStringAsFixed(1)} jam',
                              subtitle: 'durasi terjaga',
                              icon: Icons.bedtime_rounded,
                              iconColor: AppColors.sleep,
                              iconBg: AppColors.sleepSoft,
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Pencapaian Harian',
                                style: AppTextStyles.title,
                              ),
                              Text(
                                '$progressPct%',
                                style: AppTextStyles.title.copyWith(
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          AnimatedProgressBar(value: progress, height: 10),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
