import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../data/recipe_inspirations.dart';
import '../models/health_models.dart';
import '../screens/recipe_detail_screen.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import 'glass_widgets.dart';

class MenuInspirationCarousel extends StatefulWidget {
  final List<RecipeInspiration> recipes;
  final double height;

  const MenuInspirationCarousel({
    super.key,
    this.recipes = kMenuInspirations,
    this.height = 310,
  });

  @override
  State<MenuInspirationCarousel> createState() =>
      _MenuInspirationCarouselState();
}

class _MenuInspirationCarouselState extends State<MenuInspirationCarousel> {
  late final PageController _pageController;
  Timer? _autoPlayTimer;
  int _currentIndex = 0;
  bool _userDragging = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    if (widget.recipes.length <= 1) return;
    _autoPlayTimer = Timer.periodic(const Duration(milliseconds: 3500), (_) {
      if (!mounted || _userDragging || !_pageController.hasClients) return;
      final next = (_currentIndex + 1) % widget.recipes.length;
      _pageController.animateToPage(
        next,
        duration: AppMotion.duration(context, 620),
        curve: Curves.easeInOutCubicEmphasized,
      );
    });
  }

  void _onUserInteractionStart() {
    _userDragging = true;
    _autoPlayTimer?.cancel();
  }

  void _onUserInteractionEnd() {
    _userDragging = false;
    _startAutoPlay();
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _openRecipe(RecipeInspiration recipe) {
    Navigator.push(
      context,
      SmoothPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipes = widget.recipes;
    if (recipes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: widget.height,
          child: Listener(
            onPointerDown: (_) => _onUserInteractionStart(),
            onPointerUp: (_) => _onUserInteractionEnd(),
            onPointerCancel: (_) => _onUserInteractionEnd(),
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification &&
                    notification.dragDetails != null) {
                  _onUserInteractionStart();
                } else if (notification is ScrollEndNotification) {
                  _onUserInteractionEnd();
                }
                return false;
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  boxShadow: AppTheme.glassShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  child: PageView.builder(
                    controller: _pageController,
                    physics: const BouncingScrollPhysics(),
                    itemCount: recipes.length,
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                    },
                    itemBuilder: (context, index) {
                      final recipe = recipes[index];
                      return AnimatedBuilder(
                        animation: _pageController,
                        builder: (context, child) {
                          double delta = 0;
                          if (_pageController.position.haveDimensions) {
                            delta =
                                (_pageController.page ?? _currentIndex.toDouble()) -
                                    index;
                          }
                          final parallaxX = (delta * 36).clamp(-36.0, 36.0);
                          return _PremiumCarouselSlide(
                            recipe: recipe,
                            index: index,
                            total: recipes.length,
                            parallaxX: parallaxX,
                            onTapRecipe: () => _openRecipe(recipe),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GlassPill(
              tint: AppColors.glassWhiteStrong,
              borderColor: AppColors.glassBorder,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(recipes.length, (index) {
                  final active = index == _currentIndex;
                  return GestureDetector(
                    onTap: () {
                      _onUserInteractionStart();
                      _pageController
                          .animateToPage(
                            index,
                            duration: AppMotion.duration(context, 480),
                            curve: Curves.easeOutQuart,
                          )
                          .then((_) {
                        if (mounted) _onUserInteractionEnd();
                      });
                    },
                    child: AnimatedContainer(
                      duration: AppMotion.duration(context, 260),
                      curve: Curves.easeOutQuart,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 22 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.primary
                            : AppColors.primary.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PremiumCarouselSlide extends StatelessWidget {
  final RecipeInspiration recipe;
  final int index;
  final int total;
  final double parallaxX;
  final VoidCallback onTapRecipe;

  const _PremiumCarouselSlide({
    required this.recipe,
    required this.index,
    required this.total,
    required this.parallaxX,
    required this.onTapRecipe,
  });

  @override
  Widget build(BuildContext context) {
    final counter =
        '${(index + 1).toString().padLeft(2, '0')} / ${total.toString().padLeft(2, '0')}';

    return GestureDetector(
      onTap: onTapRecipe,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Transform.translate(
            offset: Offset(parallaxX, 0),
            child: Transform.scale(
              scale: 1.08,
              child: Hero(
                tag: 'recipe_${recipe.id}',
                child: Image.asset(
                  recipe.imagePath,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          // Subtle cinematic gradient for crisp legibility
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0E261E).withValues(alpha: 0.72),
                  const Color(0xFF0E261E).withValues(alpha: 0.14),
                  const Color(0xFF0E261E).withValues(alpha: 0.30),
                ],
                stops: const [0.0, 0.55, 1.0],
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Glass Pills
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GlassPill(
                          tint: Colors.black.withValues(alpha: 0.34),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                size: 12,
                                color: AppColors.accentGold,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  recipe.category.label.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GlassPill(
                      tint: AppColors.accentGold.withValues(alpha: 0.92),
                      borderColor: Colors.white.withValues(alpha: 0.45),
                      child: Text(
                        '${recipe.calories} kkal',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GlassPill(
                      tint: Colors.black.withValues(alpha: 0.34),
                      child: Text(
                        counter,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                // Floating Frosted Glass Content Card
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
                          color: Colors.white.withValues(alpha: 0.24),
                          width: 1.1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  recipe.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  recipe.shortDescription,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.86),
                                    fontSize: 12,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${recipe.prepTimeMinutes} mnt  •  ${recipe.proteinGrams}g protein  •  ${recipe.fiberGrams}g serat',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: onTapRecipe,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primaryDark,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Lihat Resep',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, size: 15),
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
    );
  }
}
