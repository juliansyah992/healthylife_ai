import 'package:flutter/material.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/common_widgets.dart';

class WaterScreen extends StatelessWidget {
  const WaterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final today = AppDateUtils.today();
    final log = state.todayLog;
    final target = state.dailyWaterTarget;
    final ratio = target > 0 ? (log.waterGlasses / target).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Minum Air'),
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
                color: AppColors.hydrationSoft,
                borderColor: AppColors.hydration.withValues(alpha: 0.25),
                padding: const EdgeInsets.all(22),
                radius: AppTheme.radiusXl,
                child: Column(
                  children: [
                    const Icon(
                      Icons.water_drop_rounded,
                      color: AppColors.hydration,
                      size: 42,
                    ),
                    const SizedBox(height: 6),
                    const Text('Target Harian', style: AppTextStyles.caption),
                    const SizedBox(height: 4),
                    Text(
                      '$target gelas (± ${(target * 0.25).toStringAsFixed(1)} liter)',
                      style: AppTextStyles.h1,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: List.generate(target, (i) {
                        final filled = i < log.waterGlasses;
                        return Icon(
                          Icons.local_drink_rounded,
                          color: filled
                              ? AppColors.hydration
                              : AppColors.hydration.withValues(alpha: 0.25),
                          size: 28,
                        );
                      }),
                    ),
                    const SizedBox(height: 14),
                    AnimatedProgressBar(
                      value: ratio,
                      height: 8,
                      color: AppColors.hydration,
                      backgroundColor: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${log.waterGlasses} / $target gelas tercapai',
                      style: AppTextStyles.title.copyWith(
                        color: AppColors.hydration,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Kurangi',
                      icon: Icons.remove_rounded,
                      variant: AppButtonVariant.outlined,
                      onPressed: log.waterGlasses > 0
                          ? () => state.removeWaterGlass(today)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: '+ 1 Gelas',
                      icon: Icons.add_rounded,
                      onPressed: () {
                        state.addWaterGlass(today);
                        showMessage(context, 'Asupan air bertambah +1 gelas!');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const SectionHeader(title: 'Riwayat Minum Hari Ini'),
              if (log.waterHistory.isEmpty)
                const EmptyStateView(
                  icon: Icons.water_drop_outlined,
                  title: 'Belum ada catatan minum',
                  subtitle: 'Tekan tombol + 1 Gelas untuk mulai mencatat.',
                )
              else
                ...log.waterHistory.reversed.map(
                  (time) => AppCard(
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
                            color: AppColors.hydrationSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.water_drop_rounded,
                            color: AppColors.hydration,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(time, style: AppTextStyles.title),
                        ),
                        Text(
                          '+ 1 gelas',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.hydration,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const InfoNote(
                text: 'Kebutuhan cairan setiap orang dapat berbeda sesuai '
                    'aktivitas fisik, suhu lingkungan, dan kondisi tubuh.',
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
