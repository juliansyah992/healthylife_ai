import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/health_models.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../utils/date_utils.dart';
import '../widgets/common_widgets.dart';
import '../widgets/food_image_preview.dart';
import '../widgets/menu_inspiration_carousel.dart';
import 'achievement_screen.dart';
import 'chat_screen.dart';
import 'progress_screen.dart';
import 'sleep_screen.dart';
import 'water_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int>? onSwitchTab;

  const HomeScreen({super.key, this.onSwitchTab});

  void _goTab(int index) {
    if (onSwitchTab != null) {
      onSwitchTab!(index);
    }
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'SELAMAT PAGI';
    if (hour < 15) return 'SELAMAT SIANG';
    if (hour < 18) return 'SELAMAT SORE';
    return 'SELAMAT MALAM';
  }

  Future<void> _openQuickAddSheet(
    BuildContext context,
    HealthState state,
    DateTime today,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text('Catat Progres Cepat', style: AppTextStyles.h2),
                const SizedBox(height: 14),
                AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  hasShadow: false,
                  onTap: () {
                    state.addWaterGlass(today);
                    Navigator.pop(ctx);
                    showMessage(context, 'Ditambahkan +1 gelas air minum.');
                  },
                  child: Row(
                    children: [
                      AppIcon(
                        icon: Icons.water_drop_outlined,
                        color: AppColors.hydration,
                        backgroundColor: AppColors.hydrationSoft,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Tambah +1 Gelas Air',
                          style: AppTextStyles.title,
                        ),
                      ),
                      const Icon(Icons.add_rounded, color: AppColors.primary),
                    ],
                  ),
                ),
                AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  hasShadow: false,
                  onTap: () {
                    state.addSteps(today, 500);
                    Navigator.pop(ctx);
                    showMessage(context, 'Ditambahkan +500 langkah.');
                  },
                  child: Row(
                    children: [
                      const AppIcon(icon: Icons.directions_walk_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Tambah +500 Langkah',
                          style: AppTextStyles.title,
                        ),
                      ),
                      const Icon(Icons.add_rounded, color: AppColors.primary),
                    ],
                  ),
                ),
                AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  hasShadow: false,
                  onTap: () {
                    Navigator.pop(ctx);
                    _goTab(1);
                  },
                  child: Row(
                    children: [
                      AppIcon(
                        icon: Icons.restaurant_outlined,
                        color: AppColors.accentGoldDark,
                        backgroundColor: AppColors.accentGoldSoft,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Catat / Pilih Makanan',
                          style: AppTextStyles.title,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  hasShadow: false,
                  onTap: () {
                    Navigator.pop(ctx);
                    _goTab(3);
                  },
                  child: Row(
                    children: [
                      const AppIcon(icon: Icons.fitness_center_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Mulai Latihan Olahraga',
                          style: AppTextStyles.title,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderAvatar(HealthState state, String initials) {
    Widget avatar;
    if (state.avatarData.isNotEmpty) {
      try {
        final bytes = base64Decode(state.avatarData);
        avatar = CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primarySoft,
          backgroundImage: MemoryImage(bytes),
        );
      } catch (_) {
        avatar = _initialsCircle(initials);
      }
    } else {
      avatar = _initialsCircle(initials);
    }

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      child: avatar,
    );
  }

  Widget _initialsCircle(String initials) {
    return CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.primary,
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 13.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    if (state.isLoading) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: LoadingView(),
      );
    }
    if (state.errorMessage != null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ErrorStateView(
              message: state.errorMessage!,
              onRetry: state.load,
            ),
          ),
        ),
      );
    }

    final today = AppDateUtils.today();
    final log = state.todayLog;
    final progress = state.dailyProgress(today);
    final isDesktop = Responsive.isDesktop(context);
    final firstName = state.name.trim().isEmpty
        ? 'Sahabat'
        : state.name.trim().split(' ').first;
    final initials = state.name.trim().isEmpty
        ? 'HL'
        : state.name
            .trim()
            .split(' ')
            .where((p) => p.isNotEmpty)
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join();

    final wellnessHeroCard = _WellnessSummaryHeroCard(
      progress: progress,
      goalSummary: state.healthGoalsSummary,
      consumedCalories: log.consumedCalories,
      targetCalories: state.dailyCalorieTarget,
      waterGlasses: log.waterGlasses,
      waterTarget: state.dailyWaterTarget,
      exerciseMinutes: log.exerciseMinutes,
      exerciseTarget: state.dailyExerciseTarget,
      onQuickAdd: () => _openQuickAddSheet(context, state, today),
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
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: Responsive.pagePadding(context),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Editorial Minimalist Header
                      MotionReveal(
                        delayMs: 0,
                        offsetY: 14,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_timeGreeting()}  •  ${AppDateUtils.formatDayMonth(today).toUpperCase()}',
                                    style: AppTextStyles.overline,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Halo, $firstName',
                                    style: AppTextStyles.hero,
                                  ),
                                ],
                              ),
                            ),
                            GlassPill(
                              tint: AppColors.glassWhiteStrong,
                              borderColor: AppColors.glassBorder,
                              padding: const EdgeInsets.all(11),
                              onTap: () => Navigator.push(
                                context,
                                SmoothPageRoute(
                                  builder: (_) => const ChatScreen(),
                                ),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_outlined,
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Tooltip(
                              message: 'Buka Profil',
                              child: InkWell(
                                onTap: () => _goTab(4),
                                borderRadius: BorderRadius.circular(28),
                                child: _buildHeaderAvatar(state, initials),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Hero Bento Section: 10-Image Carousel + Wellness Goal Card
                      if (isDesktop)
                        MotionReveal(
                          delayMs: 70,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Expanded(
                                flex: 7,
                                child: MenuInspirationCarousel(height: 360),
                              ),
                              const SizedBox(width: 22),
                              Expanded(
                                flex: 5,
                                child: SizedBox(
                                  height: 360,
                                  child: wellnessHeroCard,
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        MotionReveal(
                          delayMs: 60,
                          child: wellnessHeroCard,
                        ),
                        const SizedBox(height: 22),
                        const MotionReveal(
                          delayMs: 120,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SectionHeader(title: 'Inspirasi Menu Sehat'),
                              MenuInspirationCarousel(height: 292),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 26),

                      // Minimalist Quick Action Pills
                      MotionReveal(
                        delayMs: 170,
                        child: Row(
                          children: [
                            Expanded(
                              child: _QuickActionOrb(
                                icon: Icons.restaurant_outlined,
                                label: 'Makan',
                                accent: AppColors.accentGoldDark,
                                bg: AppColors.accentGoldSoft,
                                onTap: () => _goTab(1),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _QuickActionOrb(
                                icon: Icons.add_task_rounded,
                                label: 'Aktivitas',
                                accent: AppColors.primary,
                                bg: AppColors.primarySoft,
                                onTap: () =>
                                    _openQuickAddSheet(context, state, today),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _QuickActionOrb(
                                icon: Icons.water_drop_outlined,
                                label: 'Minum',
                                accent: AppColors.hydration,
                                bg: AppColors.hydrationSoft,
                                onTap: () => Navigator.push(
                                  context,
                                  SmoothPageRoute(
                                    builder: (_) => const WaterScreen(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _QuickActionOrb(
                                icon: Icons.directions_run_rounded,
                                label: 'Olahraga',
                                accent: AppColors.primaryText,
                                bg: AppColors.primarySoft,
                                onTap: () => _goTab(3),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Ringkasan Aktivitas & Nutrisi Bento Grid
                      MotionReveal(
                        delayMs: 220,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader(title: 'Aktivitas Harian'),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final cols = constraints.maxWidth > 720 ? 4 : 2;
                                return GridView.count(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  crossAxisCount: cols,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: cols == 4 ? 1.18 : 1.16,
                                  children: [
                                    _BentoMetricCard(
                                      icon: Icons.local_fire_department_rounded,
                                      iconColor: AppColors.accentGoldDark,
                                      iconBg: AppColors.accentGoldSoft,
                                      label: 'Kalori',
                                      value: AppDateUtils.formatNumber(
                                        log.consumedCalories,
                                      ),
                                      unit:
                                          '/ ${AppDateUtils.formatNumber(state.dailyCalorieTarget)} kkal',
                                      progress: state.dailyCalorieTarget > 0
                                          ? log.consumedCalories /
                                              state.dailyCalorieTarget
                                          : 0,
                                      onTap: () => _goTab(1),
                                    ),
                                    _BentoMetricCard(
                                      icon: Icons.water_drop_rounded,
                                      iconColor: AppColors.hydration,
                                      iconBg: AppColors.hydrationSoft,
                                      label: 'Hidrasi',
                                      value: '${log.waterGlasses}',
                                      unit: '/ ${state.dailyWaterTarget} gelas',
                                      progress: state.dailyWaterTarget > 0
                                          ? log.waterGlasses /
                                              state.dailyWaterTarget
                                          : 0,
                                      onTap: () => Navigator.push(
                                        context,
                                        SmoothPageRoute(
                                          builder: (_) => const WaterScreen(),
                                        ),
                                      ),
                                      onQuickPlus: () {
                                        state.addWaterGlass(today);
                                        showMessage(
                                          context,
                                          'Ditambahkan +1 gelas air minum.',
                                        );
                                      },
                                    ),
                                    _BentoMetricCard(
                                      icon: Icons.directions_walk_rounded,
                                      iconColor: AppColors.primary,
                                      iconBg: AppColors.primarySoft,
                                      label: 'Langkah',
                                      value: AppDateUtils.formatNumber(log.steps),
                                      unit:
                                          '/ ${AppDateUtils.formatNumber(state.dailyStepsTarget)}',
                                      progress: state.dailyStepsTarget > 0
                                          ? log.steps / state.dailyStepsTarget
                                          : 0,
                                      onTap: () => _goTab(3),
                                      onQuickPlus: () {
                                        state.addSteps(today, 500);
                                        showMessage(
                                          context,
                                          'Ditambahkan +500 langkah.',
                                        );
                                      },
                                    ),
                                    _BentoMetricCard(
                                      icon: Icons.bedtime_rounded,
                                      iconColor: AppColors.sleep,
                                      iconBg: AppColors.sleepSoft,
                                      label: 'Tidur',
                                      value: log.sleepHours.toStringAsFixed(1),
                                      unit: 'jam terjaga',
                                      progress: (log.sleepHours / 8.0),
                                      onTap: () => Navigator.push(
                                        context,
                                        SmoothPageRoute(
                                          builder: (_) => const SleepScreen(),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Menu Hari Ini (Editorial Image Cards Strip)
                      MotionReveal(
                        delayMs: 270,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionHeader(
                              title: 'Menu Hari Ini',
                              action: 'Lihat Meal Plan',
                              onTap: () => _goTab(1),
                            ),
                            if (log.meals.isEmpty)
                              EmptyStateView(
                                icon: Icons.restaurant_outlined,
                                title: 'Belum ada menu hari ini',
                                subtitle:
                                    'Tambahkan makanan pertamamu di halaman Meal Plan.',
                                actionLabel: 'Buka Meal Plan',
                                onAction: () => _goTab(1),
                              )
                            else
                              SizedBox(
                                height: 224,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: log.meals.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 14),
                                  itemBuilder: (context, index) {
                                    final meal = log.meals[index];
                                    return _HomeEditorialMealCard(
                                      meal: meal,
                                      onTap: () => _goTab(1),
                                      onToggleConsumed: () => state
                                          .toggleMealConsumed(today, meal.id),
                                      onToggleFavorite: () => state
                                          .toggleMealFavorite(today, meal.id),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Rekomendasi & Wellness Tools
                      MotionReveal(
                        delayMs: 320,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader(title: 'Wawasan & Asisten'),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final cols = constraints.maxWidth > 680 ? 3 : 1;
                                if (cols == 3) {
                                  return Row(
                                    children: [
                                      Expanded(
                                        child: _InsightGlassTile(
                                          icon: Icons.trending_up_rounded,
                                          iconColor: AppColors.primary,
                                          title: 'Statistik Mingguan',
                                          subtitle:
                                              'Pantau tren kepatuhan & berat badan',
                                          onTap: () => Navigator.push(
                                            context,
                                            SmoothPageRoute(
                                              builder: (_) =>
                                                  const ProgressScreen(),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _InsightGlassTile(
                                          icon: Icons.auto_awesome_rounded,
                                          iconColor: AppColors.accentGoldDark,
                                           title: 'VYRA Chat',
                                          subtitle:
                                              'Konsultasi cepat nutrisi & jadwal',
                                          onTap: () => Navigator.push(
                                            context,
                                            SmoothPageRoute(
                                              builder: (_) =>
                                                  const ChatScreen(),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _InsightGlassTile(
                                          icon: Icons.emoji_events_outlined,
                                          iconColor: AppColors.primaryText,
                                          title: 'Pencapaian & Badge',
                                          subtitle:
                                              'Lacak konsistensi kebiasaan sehat',
                                          onTap: () => Navigator.push(
                                            context,
                                            SmoothPageRoute(
                                              builder: (_) =>
                                                  const AchievementScreen(),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }
                                return Column(
                                  children: [
                                    _InsightGlassTile(
                                      icon: Icons.trending_up_rounded,
                                      iconColor: AppColors.primary,
                                      title: 'Statistik Mingguan',
                                      subtitle:
                                          'Pantau tren kepatuhan & berat badan',
                                      onTap: () => Navigator.push(
                                        context,
                                        SmoothPageRoute(
                                          builder: (_) =>
                                              const ProgressScreen(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _InsightGlassTile(
                                      icon: Icons.auto_awesome_rounded,
                                      iconColor: AppColors.accentGoldDark,
                                      title: 'VYRA Chat',
                                      subtitle:
                                          'Konsultasi cepat nutrisi & jadwal',
                                      onTap: () => Navigator.push(
                                        context,
                                        SmoothPageRoute(
                                          builder: (_) => const ChatScreen(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _InsightGlassTile(
                                      icon: Icons.emoji_events_outlined,
                                      iconColor: AppColors.primaryText,
                                      title: 'Pencapaian & Badge',
                                      subtitle:
                                          'Lacak konsistensi kebiasaan sehat',
                                      onTap: () => Navigator.push(
                                        context,
                                        SmoothPageRoute(
                                          builder: (_) =>
                                              const AchievementScreen(),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ]),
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

class _WellnessSummaryHeroCard extends StatelessWidget {
  final double progress;
  final String goalSummary;
  final int consumedCalories;
  final int targetCalories;
  final int waterGlasses;
  final int waterTarget;
  final int exerciseMinutes;
  final int exerciseTarget;
  final VoidCallback onQuickAdd;

  const _WellnessSummaryHeroCard({
    required this.progress,
    required this.goalSummary,
    required this.consumedCalories,
    required this.targetCalories,
    required this.waterGlasses,
    required this.waterTarget,
    required this.exerciseMinutes,
    required this.exerciseTarget,
    required this.onQuickAdd,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: AppTheme.glassShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Flexible(
                child: GlassPill(
                  tint: Colors.white.withValues(alpha: 0.14),
                  borderColor: Colors.white.withValues(alpha: 0.22),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.spa_rounded,
                        size: 13,
                        color: AppColors.accentGold,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          goalSummary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GlassPill(
                tint: Colors.white.withValues(alpha: 0.16),
                borderColor: Colors.white.withValues(alpha: 0.28),
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                onTap: onQuickAdd,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 15, color: Colors.white),
                    SizedBox(width: 3),
                    Text(
                      'Catat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              WellnessRing(
                progress: progress,
                size: 92,
                strokeWidth: 8.5,
                color: AppColors.accentGold,
                trackColor: Colors.white.withValues(alpha: 0.16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'SELESAI',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wellness Score',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Keseimbangan kalori, hidrasi, langkah, dan latihan harianmu.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),
            child: Row(
              children: [
                _HeroMiniStat(
                  label: 'Kalori',
                  value:
                      '${AppDateUtils.formatNumber(consumedCalories)} / ${AppDateUtils.formatNumber(targetCalories)}',
                  highlight: true,
                ),
                _HeroStatDivider(),
                _HeroMiniStat(
                  label: 'Air Minum',
                  value: '$waterGlasses / $waterTarget gls',
                ),
                _HeroStatDivider(),
                _HeroMiniStat(
                  label: 'Olahraga',
                  value: '$exerciseMinutes / $exerciseTarget mnt',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _HeroMiniStat({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: highlight ? AppColors.accentGold : Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: Colors.white.withValues(alpha: 0.18),
    );
  }
}

class _QuickActionOrb extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final Color bg;
  final VoidCallback onTap;

  const _QuickActionOrb({
    required this.icon,
    required this.label,
    required this.accent,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 20,
      blur: 14,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoMetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;
  final String unit;
  final double progress;
  final VoidCallback onTap;
  final VoidCallback? onQuickPlus;

  const _BentoMetricCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
    required this.unit,
    required this.progress,
    required this.onTap,
    this.onQuickPlus,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppTheme.radiusLg,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 19),
              ),
              const Spacer(),
              if (onQuickPlus != null)
                InkWell(
                  onTap: onQuickPlus,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: AppColors.primaryDark,
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppTextStyles.h1.copyWith(fontSize: 20),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  unit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedProgressBar(
            value: progress,
            height: 6,
            color: iconColor,
            backgroundColor: iconBg,
          ),
        ],
      ),
    );
  }
}

class _HomeEditorialMealCard extends StatelessWidget {
  final MealItem meal;
  final VoidCallback onTap;
  final VoidCallback onToggleConsumed;
  final VoidCallback onToggleFavorite;

  const _HomeEditorialMealCard({
    required this.meal,
    required this.onTap,
    required this.onToggleConsumed,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: AppCard(
        radius: AppTheme.radiusLg,
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 122,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTheme.radiusLg - 1),
                    ),
                    child: FoodImagePreview(
                      foodName: meal.name,
                      imagePath: meal.imagePath,
                      imageData: meal.imageData,
                      category: meal.category,
                      height: 122,
                      borderRadius: 0,
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: GlassPill(
                      tint: Colors.black.withValues(alpha: 0.36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      child: Text(
                        meal.category.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GlassPill(
                      tint: Colors.white.withValues(alpha: 0.82),
                      padding: const EdgeInsets.all(6),
                      onTap: onToggleFavorite,
                      child: Icon(
                        meal.isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 16,
                        color: meal.isFavorite
                            ? AppColors.accent
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title.copyWith(
                        fontSize: 13.5,
                        decoration:
                            meal.isConsumed ? TextDecoration.lineThrough : null,
                        color: meal.isConsumed
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Text(
                          '${meal.calories} kkal',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.accentGoldDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: onToggleConsumed,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: meal.isConsumed
                                  ? AppColors.primary
                                  : AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  meal.isConsumed
                                      ? Icons.check_rounded
                                      : Icons.circle_outlined,
                                  size: 12,
                                  color: meal.isConsumed
                                      ? Colors.white
                                      : AppColors.primaryDark,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  meal.isConsumed ? 'Selesai' : 'Tandai',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: meal.isConsumed
                                        ? Colors.white
                                        : AppColors.primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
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
    );
  }
}

class _InsightGlassTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _InsightGlassTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: AppTheme.radiusLg,
      blur: 14,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.title),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 14,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
