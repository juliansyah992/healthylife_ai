import 'package:flutter/material.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SleepScreen extends StatelessWidget {
  const SleepScreen({super.key});

  Future<void> _chooseTime(
    BuildContext context,
    HealthState state,
    bool isBedtime,
  ) async {
    final initial = isBedtime
        ? TimeOfDay(hour: state.bedtimeHour, minute: state.bedtimeMinute)
        : TimeOfDay(hour: state.wakeHour, minute: state.wakeMinute);

    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;

    state.updateSleepSchedule(
      bedtime: isBedtime
          ? picked
          : TimeOfDay(hour: state.bedtimeHour, minute: state.bedtimeMinute),
      wake: isBedtime
          ? TimeOfDay(hour: state.wakeHour, minute: state.wakeMinute)
          : picked,
    );
  }

  String _formatTime(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}.${minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final log = state.todayLog;
    final recentSleep = state.recentSleepSummary;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Tidur'),
      ),
      body: WellnessBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              AppCard(
                color: AppColors.sleepSoft,
                borderColor: AppColors.sleep.withValues(alpha: 0.25),
                padding: const EdgeInsets.all(22),
                radius: AppTheme.radiusXl,
                child: Column(
                  children: [
                    const Icon(
                      Icons.nightlight_round,
                      color: AppColors.sleep,
                      size: 40,
                    ),
                    const SizedBox(height: 6),
                    const Text('Jadwal Tidur', style: AppTextStyles.caption),
                    const SizedBox(height: 4),
                    Text(
                      'Durasi ${log.sleepHours.toStringAsFixed(1)} jam',
                      style: AppTextStyles.h2.copyWith(color: AppColors.sleep),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: AppCard(
                            hasShadow: false,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            onTap: () => _chooseTime(context, state, true),
                            child: Column(
                              children: [
                                const Text(
                                  'Waktu Tidur',
                                  style: AppTextStyles.caption,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _formatTime(
                                    state.bedtimeHour,
                                    state.bedtimeMinute,
                                  ),
                                  style: AppTextStyles.h1,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppCard(
                            hasShadow: false,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            onTap: () => _chooseTime(context, state, false),
                            child: Column(
                              children: [
                                const Text(
                                  'Bangun',
                                  style: AppTextStyles.caption,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _formatTime(state.wakeHour, state.wakeMinute),
                                  style: AppTextStyles.h1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Ketuk waktu untuk mengubah jadwal tidur',
                      style: AppTextStyles.label,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const SectionHeader(title: 'Tips Tidur Sehat'),
              const InfoNote(
                backgroundColor: AppColors.sleepSoft,
                iconColor: AppColors.sleep,
                text: 'Usahakan jadwal tidur dan bangun konsisten setiap hari, '
                    'kurangi kafein menjelang malam, dan jauhkan layar 30 menit sebelum tidur.',
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Ringkasan Tidur'),
              ...recentSleep.map(
                (item) => AppCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.sleepSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.bedtime_rounded,
                          color: AppColors.sleep,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(item.label, style: AppTextStyles.title),
                      ),
                      Text(
                        '${item.hours.toStringAsFixed(1)} jam',
                        style: AppTextStyles.bodyMuted,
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
      ),
    );
  }
}
