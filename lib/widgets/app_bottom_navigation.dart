import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../utils/date_utils.dart';
import 'glass_widgets.dart';

const kNavItems = [
  (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
  (Icons.restaurant_menu_outlined, Icons.restaurant_menu_rounded, 'Meal Plan'),
  (Icons.calendar_today_outlined, Icons.calendar_today_rounded, 'Jadwal'),
  (Icons.directions_run_outlined, Icons.directions_run_rounded, 'Olahraga'),
  (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
];

class AppBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(34),
                boxShadow: AppTheme.floatingNavShadow,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(34),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.glassWhiteStrong,
                      borderRadius: BorderRadius.circular(34),
                      border: Border.all(
                        color: AppColors.glassBorder,
                        width: 1.3,
                      ),
                    ),
                    child: Row(
                      children: List.generate(kNavItems.length, (i) {
                        final item = kNavItems[i];
                        final selected = i == currentIndex;
                        return Expanded(
                          child: _FloatingNavItem(
                            icon: item.$1,
                            selectedIcon: item.$2,
                            label: item.$3,
                            selected: selected,
                            onTap: () => onTap(i),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavItem extends StatefulWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FloatingNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_FloatingNavItem> createState() => _FloatingNavItemState();
}

class _FloatingNavItemState extends State<_FloatingNavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.90 : 1.0,
          duration: AppMotion.duration(context, 120),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: AppMotion.duration(context, 260),
            curve: Curves.easeOutQuart,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: widget.selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: widget.selected ? 1.08 : 1.0,
                  duration: AppMotion.duration(context, 220),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    widget.selected ? widget.selectedIcon : widget.icon,
                    size: 20,
                    color: widget.selected
                        ? Colors.white
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight:
                        widget.selected ? FontWeight.w700 : FontWeight.w500,
                    color: widget.selected
                        ? Colors.white
                        : AppColors.textSecondary,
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

class AppDesktopNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppDesktopNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final progress = state.dailyProgress(AppDateUtils.today());
    final pct = (progress * 100).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 0, 18),
      child: SizedBox(
        width: 244,
        child: GlassCard(
          radius: AppTheme.radiusXl,
          blur: 18,
          tint: AppColors.glassWhiteStrong,
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryDark, AppColors.primary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.spa_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('VYRA', style: AppTextStyles.title),
                        Text(
                          'WELLNESS AI',
                          style: AppTextStyles.overline,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.only(left: 10, bottom: 8),
                child: Text('MENU UTAMA', style: AppTextStyles.label),
              ),
              ...List.generate(kNavItems.length, (i) {
                final item = kNavItems[i];
                final selected = i == currentIndex;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onTap(i),
                      borderRadius: BorderRadius.circular(16),
                      child: AnimatedContainer(
                        duration: AppMotion.duration(context, 220),
                        curve: Curves.easeOutQuart,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected ? item.$2 : item.$1,
                              size: 20,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              item.$3,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    WellnessRing(
                      progress: progress,
                      size: 46,
                      strokeWidth: 5,
                      color: AppColors.primary,
                      trackColor: AppColors.surface,
                      child: Text(
                        '$pct%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.name.split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.title.copyWith(fontSize: 13.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Progres hari ini',
                            style: AppTextStyles.caption.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
