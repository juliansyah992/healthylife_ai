import 'package:flutter/material.dart';
import '../config/image_assets.dart';
import '../models/health_models.dart';

/// Displays a realistic local exercise photo with a subtle bottom overlay for
/// category and difficulty badges.
class WorkoutVisualPreview extends StatelessWidget {
  final WorkoutCategory category;
  final String difficulty;
  final String imagePath;
  final double height;

  const WorkoutVisualPreview({
    super.key,
    required this.category,
    required this.difficulty,
    this.imagePath = '',
    this.height = 136,
  });

  String _fallbackForCategory() {
    switch (category) {
      case WorkoutCategory.running:
        return AppImages.exerciseRunning;
      case WorkoutCategory.yoga:
        return AppImages.exerciseYoga;
      case WorkoutCategory.gym:
        return AppImages.exerciseStrength;
      case WorkoutCategory.stretching:
        return AppImages.exerciseStretching;
      case WorkoutCategory.all:
        return AppImages.exerciseCardio;
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolved =
        imagePath.isNotEmpty ? imagePath : _fallbackForCategory();

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              resolved,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Image.asset(
                _fallbackForCategory(),
                fit: BoxFit.cover,
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.45),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.35),
                  ],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      category.label.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Level: $difficulty',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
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
