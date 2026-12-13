import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../utils/date_utils.dart';
import 'glass_widgets.dart';

class DateStrip extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final bool showMonthHeader;

  const DateStrip({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.showMonthHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final days = AppDateUtils.weekDaysFor(selectedDate);
    final today = AppDateUtils.today();

    return GlassCard(
      radius: AppTheme.radiusLg,
      blur: 14,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showMonthHeader) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppDateUtils.formatFullDate(selectedDate),
                    style: AppTextStyles.title.copyWith(fontSize: 13.5),
                  ),
                ),
                if (!AppDateUtils.isSameDay(selectedDate, today))
                  TextButton(
                    onPressed: () => onDateSelected(today),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryText,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Hari Ini',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                const SizedBox(width: 4),
                _WeekNavButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Minggu sebelumnya',
                  onTap: () => onDateSelected(
                    selectedDate.subtract(const Duration(days: 7)),
                  ),
                ),
                const SizedBox(width: 6),
                _WeekNavButton(
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Minggu berikutnya',
                  onTap: () => onDateSelected(
                    selectedDate.add(const Duration(days: 7)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          GestureDetector(
            onHorizontalDragEnd: (details) {
              final vx = details.primaryVelocity ?? 0;
              if (vx < -250) {
                onDateSelected(selectedDate.add(const Duration(days: 7)));
              } else if (vx > 250) {
                onDateSelected(selectedDate.subtract(const Duration(days: 7)));
              }
            },
            child: Row(
              children: days.map((date) {
                final isSelected = AppDateUtils.isSameDay(date, selectedDate);
                final isToday = AppDateUtils.isSameDay(date, today);

                return Expanded(
                  child: GestureDetector(
                    onTap: () => onDateSelected(date),
                    child: AnimatedContainer(
                      duration: AppMotion.duration(context, 220),
                      curve: Curves.easeOutQuart,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? const LinearGradient(
                                colors: [
                                  AppColors.primaryDark,
                                  AppColors.primary,
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              )
                            : null,
                        color: isSelected
                            ? null
                            : (isToday
                                ? AppColors.primarySoft.withValues(alpha: 0.7)
                                : Colors.transparent),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.25),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppDateUtils.shortDayName(date),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${date.day}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isToday
                                  ? (isSelected
                                      ? AppColors.accentGold
                                      : AppColors.primary)
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekNavButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _WeekNavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, size: 17, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
