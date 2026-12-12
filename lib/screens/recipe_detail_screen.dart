import 'package:flutter/material.dart';
import '../models/health_models.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/common_widgets.dart';

class RecipeDetailScreen extends StatelessWidget {
  final RecipeInspiration recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final today = AppDateUtils.today();
    final isWide = Responsive.isWide(context);

    final nutrition = GlassCard(
      radius: AppTheme.radiusLg,
      blur: 16,
      tint: AppColors.glassWhiteStrong,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          _NutritionBox(
            label: 'Kalori',
            value: '${recipe.calories}',
            unit: 'kkal',
            bg: AppColors.accentGoldSoft,
            fg: AppColors.accentGoldDark,
          ),
          const SizedBox(width: 8),
          _NutritionBox(
            label: 'Protein',
            value: '${recipe.proteinGrams}g',
            unit: 'protein',
            bg: AppColors.primarySoft,
            fg: AppColors.primaryDark,
          ),
          const SizedBox(width: 8),
          _NutritionBox(
            label: 'Karbo',
            value: '${recipe.carbsGrams}g',
            unit: 'karbo',
            bg: AppColors.surfaceMuted,
            fg: AppColors.textPrimary,
          ),
          const SizedBox(width: 8),
          _NutritionBox(
            label: 'Lemak',
            value: '${recipe.fatGrams}g',
            unit: 'serat ${recipe.fiberGrams}g',
            bg: AppColors.surfaceMuted,
            fg: AppColors.textPrimary,
          ),
        ],
      ),
    );

    final ingredients = AppCard(
      radius: AppTheme.radiusLg,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: recipe.ingredients.map((item) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 7),
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.accentGold,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(item, style: AppTextStyles.body)),
              ],
            ),
          );
        }).toList(),
      ),
    );

    final steps = AppCard(
      radius: AppTheme.radiusLg,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: recipe.steps.asMap().entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '${entry.key + 1}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(entry.value, style: AppTextStyles.body)),
              ],
            ),
          );
        }).toList(),
      ),
    );

    return Scaffold(
      body: WellnessBackground(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              expandedHeight: isWide ? 380 : 320,
              pinned: true,
              stretch: true,
              backgroundColor: AppColors.primaryDark,
              foregroundColor: Colors.white,
              leading: Padding(
                padding: const EdgeInsets.all(8),
                child: GlassPill(
                  tint: Colors.black.withValues(alpha: 0.3),
                  padding: const EdgeInsets.all(6),
                  onTap: () => Navigator.maybePop(context),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [
                  StretchMode.zoomBackground,
                  StretchMode.blurBackground,
                ],
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'recipe_${recipe.id}',
                      child: Image.asset(recipe.imagePath, fit: BoxFit.cover),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryDark.withValues(alpha: 0.88),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.25),
                          ],
                          stops: const [0.0, 0.55, 1.0],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 22,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GlassPill(
                            tint: Colors.white.withValues(alpha: 0.18),
                            child: Text(
                              '${recipe.category.label.toUpperCase()}  •  ${recipe.prepTimeMinutes} MENIT',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            recipe.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.7,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MotionReveal(
                          child: Text(
                            recipe.shortDescription,
                            style: AppTextStyles.bodyMuted.copyWith(
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const SectionHeader(title: 'Informasi Nutrisi'),
                        MotionReveal(delayMs: 60, child: nutrition),
                        const SizedBox(height: 22),
                        if (isWide)
                          MotionReveal(
                            delayMs: 110,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SectionHeader(title: 'Bahan-Bahan'),
                                      ingredients,
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 18),
                                Expanded(
                                  flex: 7,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SectionHeader(
                                        title: 'Cara Memasak',
                                      ),
                                      steps,
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          const SectionHeader(title: 'Bahan-Bahan'),
                          MotionReveal(delayMs: 110, child: ingredients),
                          const SizedBox(height: 22),
                          const SectionHeader(title: 'Cara Memasak'),
                          MotionReveal(delayMs: 150, child: steps),
                        ],
                        const SizedBox(height: 24),
                        AppButton(
                          label: 'Tambahkan ke Meal Plan Hari Ini',
                          icon: Icons.add_rounded,
                          onPressed: () {
                            final key = AppDateUtils.toKey(today);
                            state.addMeal(today, recipe.toMealItem(key));
                            showMessage(
                              context,
                              '✓ "${recipe.title}" ditambahkan ke Meal Plan hari ini',
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionBox extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color bg;
  final Color fg;

  const _NutritionBox({
    required this.label,
    required this.value,
    required this.unit,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(label, style: AppTextStyles.label),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTextStyles.title.copyWith(color: fg, fontSize: 16),
            ),
            Text(
              unit,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label.copyWith(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
