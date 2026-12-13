import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Consistent rounded capsule/container icon badge used across the app.
class AppIcon extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final Color? backgroundColor;
  final double size;
  final double boxSize;
  final double radius;

  const AppIcon({
    super.key,
    required this.icon,
    this.color,
    this.backgroundColor,
    this.size = 20,
    this.boxSize = 40,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.primarySoft,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        icon,
        size: size,
        color: color ?? AppColors.primaryText,
      ),
    );
  }
}
