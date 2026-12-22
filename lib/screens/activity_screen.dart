import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../config/image_assets.dart';
import '../models/health_models.dart';
import '../services/health_recommendations.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../utils/date_utils.dart';
import '../widgets/common_widgets.dart';
import '../widgets/workout_visual_preview.dart';
import 'package:url_launcher/url_launcher.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  DateTime _selectedDate = AppDateUtils.today();
  WorkoutCategory _selectedCategory = WorkoutCategory.all;

  String _formatHistoryDateTime(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${AppDateUtils.formatDayMonth(dt)} • $hh.$mm';
  }

  IconData _categoryIcon(WorkoutCategory cat) {
    switch (cat) {
      case WorkoutCategory.all:
        return Icons.grid_view_rounded;
      case WorkoutCategory.running:
        return Icons.directions_run_rounded;
      case WorkoutCategory.yoga:
        return Icons.self_improvement_rounded;
      case WorkoutCategory.gym:
        return Icons.fitness_center_rounded;
      case WorkoutCategory.stretching:
        return Icons.accessibility_new_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final log = state.logForDate(_selectedDate);
    final targetMinutes = state.dailyExerciseTarget;
    final progress = targetMinutes > 0
        ? (log.exerciseMinutes / targetMinutes).clamp(0.0, 1.0)
        : 0.0;
    final workouts = HealthRecommendations.recommendedWorkouts(
      state.healthGoals,
      _selectedCategory,
    );
    final history = state.allWorkoutHistory;
    final featured = workouts.isNotEmpty
        ? workouts.first
        : HealthRecommendations.catalog.first;
    final isDesktop = Responsive.isDesktop(context);

    final heroCard = _HeroWorkoutShowcase(
      featured: featured,
      exerciseMinutes: log.exerciseMinutes,
      targetMinutes: targetMinutes,
      burnedCalories: log.burnedCalories,
      progress: progress,
      onStart: () => Navigator.push(
        context,
        SmoothPageRoute(
          builder: (_) => WorkoutDetailScreen(
            workout: featured,
            date: _selectedDate,
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: Responsive.maxContentWidth(context),
            ),
            child: ListView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: Responsive.pagePadding(context),
              children: [
                MotionReveal(
                  delayMs: 0,
                  offsetY: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('KEBUGARAN HARIAN', style: AppTextStyles.overline),
                      const SizedBox(height: 4),
                      Text('Olahraga', style: AppTextStyles.display),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Hero Workout + Calendar Split on Desktop
                MotionReveal(
                  delayMs: 60,
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: heroCard),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 5,
                              child: Column(
                                children: [
                                  DateStrip(
                                    selectedDate: _selectedDate,
                                    onDateSelected: (d) =>
                                        setState(() => _selectedDate = d),
                                  ),
                                  const SizedBox(height: 14),
                                  GlassCard(
                                    radius: AppTheme.radiusLg,
                                    blur: 14,
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        const AppIcon(
                                          icon: Icons.directions_walk_rounded,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Langkah Hari Ini',
                                                style: AppTextStyles.caption,
                                              ),
                                              Text(
                                                '${AppDateUtils.formatNumber(log.steps)} / ${AppDateUtils.formatNumber(state.dailyStepsTarget)}',
                                                style: AppTextStyles.h2,
                                              ),
                                            ],
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            state.addSteps(_selectedDate, 500);
                                            showMessage(
                                              context,
                                              'Ditambahkan +500 langkah.',
                                            );
                                          },
                                          child: const Text('+500'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            heroCard,
                            const SizedBox(height: 14),
                            DateStrip(
                              selectedDate: _selectedDate,
                              onDateSelected: (d) =>
                                  setState(() => _selectedDate = d),
                            ),
                          ],
                        ),
                ),

                const SizedBox(height: 22),

                // Category Pills
                MotionReveal(
                  delayMs: 110,
                  child: SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: WorkoutCategory.values.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = WorkoutCategory.values[index];
                        final selected = _selectedCategory == cat;
                        return ChoiceChip(
                          avatar: Icon(
                            _categoryIcon(cat),
                            size: 16,
                            color: selected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                          label: Text(cat.label),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: BorderSide(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        );
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SectionHeader(
                  title: 'Rekomendasi Latihan',
                  action: state.healthGoal.label.split(' ').first,
                ),

                AnimatedSwitcher(
                  duration: AppMotion.duration(context, 240),
                  child: workouts.isEmpty
                      ? EmptyStateView(
                          key: const ValueKey('empty_workouts'),
                          icon: Icons.fitness_center_rounded,
                          title: 'Tidak ada latihan di kategori ini',
                          subtitle:
                              'Pilih kategori lain untuk melihat rekomendasi.',
                          actionLabel: 'Tampilkan Semua',
                          onAction: () => setState(
                            () => _selectedCategory = WorkoutCategory.all,
                          ),
                        )
                      : LayoutBuilder(
                          key: ValueKey('list_${_selectedCategory.name}'),
                          builder: (context, constraints) {
                            final cols = constraints.maxWidth >= 680 ? 2 : 1;
                            final cards = workouts.map((workout) {
                              final isRecommended = workout.recommendedFor
                                  .any((g) => state.healthGoals.contains(g));
                              final isDone =
                                  log.completedWorkoutIds.contains(workout.id);
                              return _PremiumWorkoutCard(
                                workout: workout,
                                isRecommended: isRecommended,
                                isDone: isDone,
                                onTap: () => Navigator.push(
                                  context,
                                  SmoothPageRoute(
                                    builder: (_) => WorkoutDetailScreen(
                                      workout: workout,
                                      date: _selectedDate,
                                    ),
                                  ),
                                ),
                              );
                            }).toList();

                            if (cols == 1) {
                              return Column(
                                children: cards
                                    .map(
                                      (c) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 16),
                                        child: c,
                                      ),
                                    )
                                    .toList(),
                              );
                            }

                            return GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: cols,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                              childAspectRatio: 0.98,
                              children: cards,
                            );
                          },
                        ),
                ),

                const SizedBox(height: 24),
                const SectionHeader(title: 'Riwayat Aktivitas Olahraga'),
                if (history.isEmpty)
                  const EmptyStateView(
                    icon: Icons.history_rounded,
                    title: 'Belum ada riwayat latihan',
                    subtitle:
                        'Mulai dan selesaikan salah satu sesi latihan untuk mencatat progresmu.',
                  )
                else
                  ...history.take(10).map(
                        (entry) => GlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          radius: AppTheme.radiusLg,
                          blur: 14,
                          padding: const EdgeInsets.all(15),
                          child: Row(
                            children: [
                              AppIcon(
                                icon: Icons.check_circle_rounded,
                                color: AppColors.primaryText,
                                backgroundColor: AppColors.primarySoft,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(entry.title, style: AppTextStyles.title),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${entry.category.label} • ${entry.durationMinutes} mnt • ${_formatHistoryDateTime(entry.completedAtIso)}',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accentGoldSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${entry.caloriesBurned} kkal',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.accentGoldDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroWorkoutShowcase extends StatelessWidget {
  final WorkoutItem featured;
  final int exerciseMinutes;
  final int targetMinutes;
  final int burnedCalories;
  final double progress;
  final VoidCallback onStart;

  const _HeroWorkoutShowcase({
    required this.featured,
    required this.exerciseMinutes,
    required this.targetMinutes,
    required this.burnedCalories,
    required this.progress,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 256,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: AppTheme.glassShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              featured.imagePath.isNotEmpty
                  ? featured.imagePath
                  : AppImages.exerciseCardio,
              fit: BoxFit.cover,
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryDark.withValues(alpha: 0.90),
                    AppColors.primaryDark.withValues(alpha: 0.45),
                    AppColors.primaryDark.withValues(alpha: 0.25),
                  ],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: GlassPill(
                            tint: Colors.black.withValues(alpha: 0.34),
                            child: const Text(
                              'TARGET OLAHRAGA HARIAN',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GlassPill(
                        tint: AppColors.accentGold.withValues(alpha: 0.92),
                        borderColor: Colors.white.withValues(alpha: 0.45),
                        child: Text(
                          '$burnedCalories kkal terbakar',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primaryDark.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          children: [
                            WellnessRing(
                              progress: progress,
                              size: 64,
                              strokeWidth: 6.5,
                              color: AppColors.accentGold,
                              trackColor: Colors.white.withValues(alpha: 0.2),
                              child: Text(
                                '${(progress * 100).round()}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$exerciseMinutes / $targetMinutes menit',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Sesi rekomendasi: ${featured.title}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.82),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilledButton(
                              onPressed: onStart,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primaryDark,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.play_arrow_rounded, size: 17),
                                  SizedBox(width: 2),
                                  Text(
                                    'Mulai',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PremiumWorkoutCard extends StatelessWidget {
  final WorkoutItem workout;
  final bool isRecommended;
  final bool isDone;
  final VoidCallback onTap;

  const _PremiumWorkoutCard({
    required this.workout,
    required this.isRecommended,
    required this.isDone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppTheme.radiusXl,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Hero(
                tag: 'workout_${workout.id}',
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppTheme.radiusXl - 1),
                  ),
                  child: SizedBox(
                    height: 162,
                    width: double.infinity,
                    child: Image.asset(
                      workout.imagePath,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTheme.radiusXl - 1),
                    ),
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.34),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.30),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: GlassPill(
                  tint: Colors.black.withValues(alpha: 0.38),
                  child: Text(
                    '${workout.category.label.toUpperCase()} • ${workout.difficulty}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: GlassPill(
                  tint: AppColors.accentGold.withValues(alpha: 0.92),
                  borderColor: Colors.white.withValues(alpha: 0.45),
                  child: Text(
                    '${workout.estimatedCalories} kkal',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              if (isRecommended)
                Positioned(
                  bottom: 10,
                  left: 12,
                  child: GlassPill(
                    tint: AppColors.primary.withValues(alpha: 0.85),
                    child: const Text(
                      'Sesuai Targetmu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        workout.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.title.copyWith(fontSize: 16),
                      ),
                    ),
                    if (isDone)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${workout.durationMinutes} Menit • ${workout.instructions.length} panduan gerakan',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: isDone ? 'Ulangi Latihan' : 'Mulai Latihan',
                  icon: Icons.play_arrow_rounded,
                  variant: isDone
                      ? AppButtonVariant.soft
                      : AppButtonVariant.primary,
                  onPressed: onTap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _InfoChip({
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class WorkoutDetailScreen extends StatelessWidget {
  final WorkoutItem workout;
  final DateTime date;

  const WorkoutDetailScreen({
    super.key,
    required this.workout,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WellnessBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  const SliverAppBar(
                    leading: AppBackButton(),
                    title: Text('Detail Olahraga'),
                    floating: true,
                    backgroundColor: Colors.transparent,
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        GlassCard(
                          radius: AppTheme.radiusXl,
                          blur: 14,
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Hero(
                                tag: 'workout_${workout.id}',
                                child: WorkoutVisualPreview(
                                  category: workout.category,
                                  difficulty: workout.difficulty,
                                  imagePath: workout.imagePath,
                                  height: 200,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      workout.title,
                                      style: AppTextStyles.display,
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        _InfoChip(
                                          label:
                                              '${workout.durationMinutes} Menit',
                                          bg: AppColors.primarySoft,
                                          fg: AppColors.primaryDark,
                                        ),
                                        _InfoChip(
                                          label:
                                              '${workout.estimatedCalories} kkal',
                                          bg: AppColors.accentGoldSoft,
                                          fg: AppColors.accentGoldDark,
                                        ),
                                        _InfoChip(
                                          label: workout.difficulty,
                                          bg: AppColors.surfaceMuted,
                                          fg: AppColors.textSecondary,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        const SectionHeader(title: 'Deskripsi'),
                        AppCard(
                          radius: AppTheme.radiusLg,
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            workout.description,
                            style: AppTextStyles.body,
                          ),
                        ),
                        if (workout.instructions.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          const SectionHeader(title: 'Instruksi Latihan'),
                          AppCard(
                            radius: AppTheme.radiusLg,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: workout.instructions
                                  .asMap()
                                  .entries
                                  .map((e) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 7),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 26,
                                        height: 26,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: AppColors.primarySoft,
                                          borderRadius:
                                              BorderRadius.circular(9),
                                        ),
                                        child: Text(
                                          '${e.key + 1}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primaryDark,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          e.value,
                                          style: AppTextStyles.body,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        if (workout.youtubeVideoId != null) ...[
                          AppCard(
                            color: Colors.red.withValues(alpha: 0.08),
                            borderColor: Colors.red.withValues(alpha: 0.25),
                            padding: const EdgeInsets.all(16),
                            radius: AppTheme.radiusLg,
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Tonton Video Panduan YouTube',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        workout.youtubeChannelName != null
                                            ? 'Channel: ${workout.youtubeChannelName}'
                                            : 'Video Referensi Latihan',
                                        style: AppTextStyles.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: () async {
                                    final url = Uri.parse(
                                      'https://www.youtube.com/watch?v=${workout.youtubeVideoId}',
                                    );
                                    if (await canLaunchUrl(url)) {
                                      await launchUrl(
                                        url,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    } else {
                                      if (context.mounted) {
                                        showMessage(
                                          context,
                                          'Gagal membuka video YouTube.',
                                        );
                                      }
                                    }
                                  },
                                  child: const Text('Buka YT'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        AppButton(
                          label: 'Mulai Sesi Latihan',
                          icon: Icons.play_arrow_rounded,
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              SmoothPageRoute(
                                builder: (_) => WorkoutSessionScreen(
                                  workout: workout,
                                  date: date,
                                ),
                              ),
                            );
                          },
                        ),
                      ]),
                    ),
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

class WorkoutSessionScreen extends StatefulWidget {
  final WorkoutItem workout;
  final DateTime date;

  const WorkoutSessionScreen({
    super.key,
    required this.workout,
    required this.date,
  });

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  Timer? _timer;
  late int _totalSeconds;
  late int _remainingSeconds;
  int _elapsedSeconds = 0;
  bool _running = true;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.workout.durationMinutes * 60;
    _remainingSeconds = _totalSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_running || _completed) return;
      setState(() {
        _elapsedSeconds++;
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        }
      });
      if (_remainingSeconds == 0) {
        _finishSession();
      }
    });
  }

  void _togglePause() {
    if (_completed) return;
    setState(() => _running = !_running);
  }

  void _finishSession() {
    if (_completed) return;
    _timer?.cancel();
    setState(() {
      _running = false;
      _completed = true;
    });
    final state = HealthScope.of(context);
    state.completeWorkout(
      widget.date,
      widget.workout,
      elapsedSeconds: _elapsedSeconds,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatClock(int totalSec) {
    final mins = (totalSec ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSec % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _completed
        ? 1.0
        : (_totalSeconds > 0
            ? (_elapsedSeconds / _totalSeconds).clamp(0.0, 1.0)
            : 1.0);
    final instructions = widget.workout.instructions.isNotEmpty
        ? widget.workout.instructions
        : [widget.workout.description];

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Positioned(
            top: -80,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accentGold.withValues(alpha: 0.22),
                      AppColors.accentGold.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    Row(
                      children: [
                        GlassPill(
                          tint: Colors.white.withValues(alpha: 0.14),
                          padding: const EdgeInsets.all(8),
                          onTap: () => Navigator.maybePop(context),
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.workout.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.h2
                                .copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Frosted Dark Studio Timer Card
                    GlassCard(
                      dark: true,
                      tint: Colors.white.withValues(alpha: 0.12),
                      borderColor: Colors.white.withValues(alpha: 0.22),
                      radius: AppTheme.radiusXl,
                      padding: const EdgeInsets.all(26),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GlassPill(
                                tint: _completed || _running
                                    ? AppColors.accentGold
                                        .withValues(alpha: 0.9)
                                    : Colors.white.withValues(alpha: 0.18),
                                child: Text(
                                  _completed
                                      ? 'LATIHAN SELESAI'
                                      : (_running ? 'TIMER BERJALAN' : 'DIJEDA'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GlassPill(
                                tint: Colors.white.withValues(alpha: 0.14),
                                child: Text(
                                  'Target ${widget.workout.durationMinutes} mnt',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 26),
                          WellnessRing(
                            progress: progress,
                            size: 196,
                            strokeWidth: 11,
                            color: AppColors.accentGold,
                            trackColor: Colors.white.withValues(alpha: 0.16),
                            child: AnimatedSwitcher(
                              duration: AppMotion.duration(context, 300),
                              child: _completed
                                  ? Column(
                                      key: const ValueKey('done'),
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TweenAnimationBuilder<double>(
                                          tween: Tween(begin: 0.6, end: 1.0),
                                          duration: AppMotion.duration(
                                            context,
                                            460,
                                          ),
                                          curve: Curves.elasticOut,
                                          builder: (context, scale, child) =>
                                              Transform.scale(
                                            scale: scale,
                                            child: child,
                                          ),
                                          child: const Icon(
                                            Icons.check_circle_rounded,
                                            size: 62,
                                            color: AppColors.accentGold,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        const Text(
                                          'Hebat!',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      key: const ValueKey('timer'),
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _formatClock(_elapsedSeconds),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 38,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Sisa ${_formatClock(_remainingSeconds)}',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.78),
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'Estimasi pembakaran: ${widget.workout.estimatedCalories} kkal',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    if (!_completed) ...[
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _togglePause,
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.16),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.28),
                                  ),
                                ),
                              ),
                              icon: Icon(
                                _running
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(
                                _running ? 'Pause' : 'Lanjut',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _finishSession,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primaryDark,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              icon: const Icon(Icons.check_rounded),
                              label: const Text(
                                'Selesai',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'INSTRUKSI LATIHAN',
                        style: AppTextStyles.overline
                            .copyWith(color: AppColors.accentGold),
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        dark: true,
                        tint: Colors.white.withValues(alpha: 0.10),
                        borderColor: Colors.white.withValues(alpha: 0.18),
                        radius: AppTheme.radiusLg,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: instructions.asMap().entries.map((entry) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppColors.accentGold
                                          .withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${entry.key + 1}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.accentGold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      entry.value,
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.92),
                                        fontSize: 13.5,
                                        height: 1.45,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ] else ...[
                      GlassCard(
                        dark: true,
                        tint: Colors.white.withValues(alpha: 0.14),
                        borderColor: Colors.white.withValues(alpha: 0.24),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Text(
                              '+${widget.workout.durationMinutes} menit & ${widget.workout.estimatedCalories} kkal tercatat!',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Durasi aktif: ${_formatClock(_elapsedSeconds)}. Riwayat latihanmu telah disimpan.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: () => Navigator.pop(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryDark,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text(
                          'Kembali ke Olahraga',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
