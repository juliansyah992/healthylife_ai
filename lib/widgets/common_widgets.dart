import 'package:flutter/material.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'food_image_preview.dart';
import 'glass_widgets.dart';
import 'motion_widgets.dart';

export 'app_bottom_navigation.dart';
export 'app_button.dart';
export 'app_card.dart';
export 'app_icon.dart';
export 'date_strip.dart';
export 'glass_widgets.dart';
export 'motion_widgets.dart';

class AuthScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: const AppBackButton(),
      ),
      body: WellnessBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                children: [
                  MotionReveal(
                    offsetY: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HEALTHYLIFE AI',
                          style: AppTextStyles.overline,
                        ),
                        const SizedBox(height: 6),
                        Text(title, style: AppTextStyles.display),
                        const SizedBox(height: 6),
                        Text(subtitle, style: AppTextStyles.bodyMuted),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  MotionReveal(
                    delayMs: 80,
                    child: GlassCard(
                      radius: AppTheme.radiusXl,
                      blur: 18,
                      tint: AppColors.glassWhiteStrong,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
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

class FoodTile extends StatelessWidget {
  final MealCategory category;
  final String title;
  final String food;
  final String calories;
  final String description;
  final String imagePath;
  final String imageData;
  final bool isConsumed;
  final bool isFavorite;
  final VoidCallback? onTap;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onToggleConsumed;
  final Widget? trailing;

  const FoodTile({
    super.key,
    required this.category,
    required this.title,
    required this.food,
    required this.calories,
    this.description = '',
    this.imagePath = '',
    this.imageData = '',
    this.isConsumed = false,
    this.isFavorite = false,
    this.onTap,
    this.onToggleFavorite,
    this.onToggleConsumed,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: isConsumed ? 0.78 : 1.0,
      duration: AppMotion.duration(context, 220),
      child: AppCard(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        borderColor: isConsumed
            ? AppColors.primary.withValues(alpha: 0.35)
            : AppColors.border,
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 86,
              height: 86,
              child: FoodImagePreview(
                foodName: food,
                imagePath: imagePath,
                imageData: imageData,
                category: category,
                width: 86,
                height: 86,
                borderRadius: 14,
                compact: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          title.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryText,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.calorieSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          calories,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.calorieDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          food,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.title.copyWith(
                            fontSize: 15,
                            decoration: isConsumed
                                ? TextDecoration.lineThrough
                                : null,
                            color: isConsumed
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (trailing != null)
                        trailing!
                      else ...[
                        if (onToggleFavorite != null)
                          Tooltip(
                            message: isFavorite
                                ? 'Hapus dari favorit'
                                : 'Tambah ke favorit',
                            child: InkWell(
                              onTap: onToggleFavorite,
                              borderRadius: BorderRadius.circular(18),
                              child: SizedBox(
                                width: 34,
                                height: 34,
                                child: AnimatedScale(
                                  scale: isFavorite ? 1.15 : 1.0,
                                  duration: AppMotion.duration(context, 180),
                                  curve: Curves.easeOutBack,
                                  child: Icon(
                                    isFavorite
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: isFavorite
                                        ? AppColors.accent
                                        : AppColors.textMuted,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (onToggleConsumed != null)
                          Tooltip(
                            message: isConsumed
                                ? 'Tandai belum dikonsumsi'
                                : 'Tandai sudah dikonsumsi',
                            child: InkWell(
                              onTap: onToggleConsumed,
                              borderRadius: BorderRadius.circular(18),
                              child: SizedBox(
                                width: 34,
                                height: 34,
                                child: AnimatedSwitcher(
                                  duration: AppMotion.duration(context, 180),
                                  child: Icon(
                                    key: ValueKey(isConsumed),
                                    isConsumed
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    color: isConsumed
                                        ? AppColors.primary
                                        : AppColors.textMuted,
                                    size: 21,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? iconBg;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
    this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg ?? AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: iconColor ?? AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.title.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BadgeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool unlocked;

  const BadgeTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.unlocked = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: unlocked
          ? AppColors.primary.withValues(alpha: 0.35)
          : AppColors.border,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor:
                unlocked ? AppColors.primarySoft : AppColors.surfaceMuted,
            child: Icon(
              icon,
              color: unlocked ? AppColors.primary : AppColors.textMuted,
              size: 24,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.title.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTextStyles.caption.copyWith(
              color: unlocked ? AppColors.primaryText : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
}

void showUndoMessage(
  BuildContext context,
  String message,
  VoidCallback onUndo,
) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: SnackBarAction(
          label: 'Batalkan',
          textColor: AppColors.primaryPill,
          onPressed: onUndo,
        ),
      ),
    );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelLabel = 'Batal',
  String confirmLabel = 'Ya, Lanjutkan',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title, style: AppTextStyles.h2),
      content: Text(message, style: AppTextStyles.bodyMuted),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor:
                destructive ? AppColors.error : AppColors.primary,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
