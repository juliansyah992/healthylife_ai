import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../config/image_assets.dart';
import '../models/health_models.dart';
import '../services/auth_service.dart';
import '../services/health_recommendations.dart';
import '../services/health_state.dart';
import '../services/report_export_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../utils/date_utils.dart';
import '../widgets/common_widgets.dart';
import 'achievement_screen.dart';
import 'auth_screens.dart';
import 'chat_screen.dart';
import 'progress_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _openAvatarPicker(BuildContext context, HealthState state) async {
    final picker = ImagePicker();
    const presets = [
      ('initials', 'Inisial Nama', Icons.person_rounded),
      ('wellness', 'Wellness Leaf', Icons.spa_rounded),
      ('runner', 'Aktif & Bugar', Icons.directions_run_rounded),
      ('nutrition', 'Nutrisi Sehat', Icons.restaurant_rounded),
    ];

    Future<void> pickPhoto(BuildContext sheetCtx, ImageSource source) async {
      try {
        final file = await picker.pickImage(
          source: source,
          maxWidth: 320,
          maxHeight: 320,
          imageQuality: 75,
        );
        if (file == null) return;
        final bytes = await file.readAsBytes();
        final encoded = base64Encode(bytes);
        debugPrint('[Avatar] Kompresi selesai: ${encoded.length} chars');
        state.updateProfile(avatarData: encoded);
        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
        if (context.mounted) {
          showMessage(context, '✓ Foto profil berhasil diperbarui.');
        }
      } catch (_) {
        if (context.mounted) {
          showMessage(
            context,
            'Tidak dapat membuka kamera atau galeri pada perangkat ini.',
          );
        }
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ubah Foto Profil', style: AppTextStyles.h2),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Galeri',
                        icon: Icons.photo_library_outlined,
                        variant: AppButtonVariant.soft,
                        onPressed: () => pickPhoto(ctx, ImageSource.gallery),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Kamera',
                        icon: Icons.photo_camera_outlined,
                        variant: AppButtonVariant.outlined,
                        onPressed: () => pickPhoto(ctx, ImageSource.camera),
                      ),
                    ),
                  ],
                ),
                if (state.avatarData.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Hapus Foto Terunggah',
                    icon: Icons.delete_outline_rounded,
                    variant: AppButtonVariant.outlined,
                    onPressed: () {
                      state.updateProfile(avatarData: '');
                      Navigator.pop(ctx);
                      showMessage(context, 'Foto profil dihapus.');
                    },
                  ),
                ],
                const SizedBox(height: 18),
                Text('Atau Pilih Avatar', style: AppTextStyles.caption),
                const SizedBox(height: 10),
                ...presets.map((p) {
                  final selected =
                      state.avatarData.isEmpty && state.avatarPreset == p.$1;
                  return AppCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    color: selected ? AppColors.primarySoft : AppColors.surface,
                    borderColor: selected ? AppColors.primary : AppColors.border,
                    hasShadow: false,
                    onTap: () {
                      state.updateProfile(avatarPreset: p.$1, avatarData: '');
                      Navigator.pop(ctx);
                      showMessage(context, 'Avatar profil diperbarui.');
                    },
                    child: Row(
                      children: [
                        AppIcon(icon: p.$3),
                        const SizedBox(width: 12),
                        Expanded(child: Text(p.$2, style: AppTextStyles.title)),
                        if (selected)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primary,
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAvatarContent(HealthState state) {
    if (state.avatarData.isNotEmpty) {
      try {
        final bytes = base64Decode(state.avatarData);
        return ClipOval(
          child: Image.memory(
            bytes,
            width: 82,
            height: 82,
            fit: BoxFit.cover,
          ),
        );
      } catch (_) {}
    }

    final initials = state.name.trim().isEmpty
        ? 'HL'
        : state.name
            .trim()
            .split(' ')
            .where((p) => p.isNotEmpty)
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join();

    switch (state.avatarPreset) {
      case 'wellness':
        return const Icon(Icons.spa_rounded, size: 38, color: AppColors.primary);
      case 'runner':
        return const Icon(
          Icons.directions_run_rounded,
          size: 38,
          color: AppColors.primary,
        );
      case 'nutrition':
        return const Icon(
          Icons.restaurant_rounded,
          size: 36,
          color: AppColors.primary,
        );
      default:
        return ClipOval(
          child: Image.asset(
            AppImages.defaultAvatar,
            width: 82,
            height: 82,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Text(
              initials,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
        );
    }
  }

  Color _bmiColor(double bmi) {
    if (bmi < 18.5) return AppColors.accentGoldDark;
    if (bmi < 25.0) return AppColors.primary;
    return AppColors.error;
  }

  void _showBmiHelp(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Apa itu BMI?', style: AppTextStyles.h2),
        content: Text(
          'Indeks Massa Tubuh (BMI) adalah panduan awal untuk memperkirakan '
          'keseimbangan berat badan terhadap tinggi badan.\n\n'
          '• < 18.5 : Berat kurang\n'
          '• 18.5 – 24.9 : Normal\n'
          '• 25.0 – 29.9 : Berat berlebih\n'
          '• ≥ 30.0 : Obesitas',
          style: AppTextStyles.bodyMuted,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final bmiValue = state.bmi.toStringAsFixed(1);
    final bmiCat = state.bmiCategory;
    final bmiNormalized = ((state.bmi - 14.0) / (34.0 - 14.0)).clamp(0.0, 1.0);
    final isDesktop = Responsive.isDesktop(context);

    final glassProfileHeader = Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: AppTheme.glassShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        child: Stack(
          children: [
            Positioned(
              top: -40,
              right: -30,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accentGold.withValues(alpha: 0.28),
                      AppColors.accentGold.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.55),
                            width: 2,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 41,
                          backgroundColor: Colors.white,
                          child: _buildAvatarContent(state),
                        ),
                      ),
                      InkWell(
                        onTap: () => _openAvatarPicker(context, state),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.accentGold,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryDark,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    state.name,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.h1.copyWith(
                      color: Colors.white,
                      fontSize: 23,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${state.gender}  •  ${state.email}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GlassPill(
                    tint: Colors.white.withValues(alpha: 0.14),
                    borderColor: Colors.white.withValues(alpha: 0.24),
                    child: Text(
                      state.healthGoalsSummary,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            _ProfileMetric(
                              label: 'Umur',
                              value: '${state.age} th',
                            ),
                            _VerticalDivider(),
                            _ProfileMetric(
                              label: 'Tinggi',
                              value: '${state.height.toStringAsFixed(0)} cm',
                            ),
                            _VerticalDivider(),
                            _ProfileMetric(
                              label: 'Berat',
                              value: '${state.weight.toStringAsFixed(1)} kg',
                            ),
                            _VerticalDivider(),
                            _ProfileMetric(
                              label: 'Target',
                              value:
                                  '${state.targetWeight.toStringAsFixed(1)} kg',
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
      ),
    );

    final bmiAndCalorieSection = Column(
      children: [
        GlassCard(
          radius: AppTheme.radiusLg,
          blur: 16,
          tint: AppColors.glassWhiteStrong,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Indeks Massa Tubuh (BMI)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.title,
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => _showBmiHelp(context),
                          borderRadius: BorderRadius.circular(12),
                          child: const Icon(
                            Icons.info_outline_rounded,
                            size: 17,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _bmiColor(state.bmi).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      bmiCat,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _bmiColor(state.bmi),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(bmiValue, style: AppTextStyles.display),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final markerX =
                      (constraints.maxWidth - 14) * bmiNormalized;
                  return SizedBox(
                    height: 18,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              colors: [
                                AppColors.accentGold,
                                AppColors.primary,
                                AppColors.accentGoldDark,
                                AppColors.error,
                              ],
                              stops: const [0.22, 0.55, 0.78, 1.0],
                            ),
                          ),
                        ),
                        AnimatedPositioned(
                          duration: AppMotion.duration(context, 420),
                          curve: Curves.easeOutQuart,
                          left: markerX,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primaryDark,
                                width: 3,
                              ),
                              boxShadow: AppTheme.softShadow,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: AppCard(
                radius: AppTheme.radiusLg,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kebutuhan Kalori', style: AppTextStyles.caption),
                    const SizedBox(height: 6),
                    Text(
                      AppDateUtils.formatNumber(state.dailyCalorieTarget),
                      style: AppTextStyles.h1.copyWith(
                        color: AppColors.accentGoldDark,
                        fontSize: 23,
                      ),
                    ),
                    Text('kkal / hari', style: AppTextStyles.label),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppCard(
                radius: AppTheme.radiusLg,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Target Harian', style: AppTextStyles.caption),
                    const SizedBox(height: 6),
                    Text(
                      '${state.dailyWaterTarget} gls • ${state.dailyExerciseTarget} mnt',
                      style: AppTextStyles.title.copyWith(
                        color: AppColors.primaryText,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppDateUtils.formatNumber(state.dailyStepsTarget)} langkah',
                      style: AppTextStyles.label,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );

    final settingsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Pengaturan Notifikasi'),
        GlassCard(
          radius: AppTheme.radiusLg,
          blur: 14,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              SwitchListTile(
                value: state.isDarkMode,
                activeThumbColor: AppColors.primary,
                secondary: AppIcon(
                  icon: state.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                ),
                title: Text(
                  'Mode Gelap (Dark Mode)',
                  style: AppTextStyles.title,
                ),
                subtitle: Text(
                  state.isDarkMode
                      ? 'Tema gelap aktif — nyaman di mata'
                      : 'Tema terang aktif',
                  style: AppTextStyles.caption,
                ),
                onChanged: (v) => state.toggleDarkMode(v),
              ),
              const Divider(height: 1),
              SwitchListTile(
                value: state.notifications,
                activeThumbColor: AppColors.primary,
                secondary: const AppIcon(
                  icon: Icons.notifications_active_outlined,
                ),
                title: Text(
                  'Notifikasi Aplikasi',
                  style: AppTextStyles.title,
                ),
                subtitle: Text(
                  'Aktifkan pengingat harian',
                  style: AppTextStyles.caption,
                ),
                onChanged: (v) =>
                    state.setNotificationPrefs(notifications: v),
              ),
              const Divider(height: 1),
              SwitchListTile(
                value: state.waterReminder,
                activeThumbColor: AppColors.primary,
                secondary: AppIcon(
                  icon: Icons.water_drop_rounded,
                  color: AppColors.hydration,
                  backgroundColor: AppColors.hydrationSoft,
                ),
                title: Text(
                  'Alarm Pengingat Minum Air',
                  style: AppTextStyles.title,
                ),
                subtitle: Text(
                  'Alarm rutin setiap 2 jam (08.00–20.00)',
                  style: AppTextStyles.caption,
                ),
                onChanged: state.notifications
                    ? (v) => state.setNotificationPrefs(waterReminder: v)
                    : null,
              ),
              const Divider(height: 1),
              SwitchListTile(
                value: state.mealReminder,
                activeThumbColor: AppColors.primary,
                secondary: AppIcon(
                  icon: Icons.restaurant_rounded,
                  color: AppColors.calorie,
                  backgroundColor: AppColors.calorieSoft,
                ),
                title: Text(
                  'Pengingat Makan Sehat',
                  style: AppTextStyles.title,
                ),
                subtitle: Text(
                  'Sarapan 07.30 • Siang 12.30 • Malam 18.30',
                  style: AppTextStyles.caption,
                ),
                onChanged: state.notifications
                    ? (v) => state.setNotificationPrefs(mealReminder: v)
                    : null,
              ),
              const Divider(height: 1),
              SwitchListTile(
                value: state.exerciseReminder,
                activeThumbColor: AppColors.primary,
                secondary: const AppIcon(
                  icon: Icons.directions_run_rounded,
                ),
                title: Text(
                  'Pengingat Olahraga',
                  style: AppTextStyles.title,
                ),
                subtitle: GestureDetector(
                  onTap: !state.notifications
                      ? null
                      : () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay(
                              hour: state.exerciseReminderHour,
                              minute: state.exerciseReminderMinute,
                            ),
                          );
                          if (picked != null) {
                            state.setNotificationPrefs(
                              exerciseReminder: true,
                              exerciseReminderHour: picked.hour,
                              exerciseReminderMinute: picked.minute,
                            );
                          }
                        },
                  child: Text(
                    'Setiap hari pukul ${state.exerciseReminderHour.toString().padLeft(2, '0')}.${state.exerciseReminderMinute.toString().padLeft(2, '0')} (ketuk untuk ubah)',
                    style: AppTextStyles.caption,
                  ),
                ),
                onChanged: state.notifications
                    ? (v) => state.setNotificationPrefs(exerciseReminder: v)
                    : null,
              ),
              const Divider(height: 1),
              SwitchListTile(
                value: state.sleepReminder,
                activeThumbColor: AppColors.primary,
                secondary: AppIcon(
                  icon: Icons.bedtime_rounded,
                  color: AppColors.sleep,
                  backgroundColor: AppColors.sleepSoft,
                ),
                title: Text(
                  'Pengingat Tidur & Alarm Bangun',
                  style: AppTextStyles.title,
                ),
                subtitle: Text(
                  'Tidur ${state.bedtimeHour.toString().padLeft(2, '0')}.${state.bedtimeMinute.toString().padLeft(2, '0')} • Bangun ${state.wakeHour.toString().padLeft(2, '0')}.${state.wakeMinute.toString().padLeft(2, '0')}',
                  style: AppTextStyles.caption,
                ),
                onChanged: state.notifications
                    ? (v) => state.setNotificationPrefs(sleepReminder: v)
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeader(title: 'Akun & Wawasan'),
        AppCard(
          radius: AppTheme.radiusLg,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              ListTile(
                leading: AppIcon(
                  icon: Icons.emoji_events_outlined,
                  color: AppColors.accentGoldDark,
                  backgroundColor: AppColors.accentGoldSoft,
                ),
                title: Text('Pencapaian', style: AppTextStyles.title),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  SmoothPageRoute(builder: (_) => const AchievementScreen()),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const AppIcon(icon: Icons.file_download_rounded),
                title: Text(
                  'Unduh Laporan Kesehatan',
                  style: AppTextStyles.title,
                ),
                subtitle: Text(
                  'Download laporan CSV / JSON atau salin data',
                  style: AppTextStyles.caption,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  final json = state.exportHealthDataJson();
                  final csv = state.exportHealthReportCsv();
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Laporan Kesehatan'),
                      content: SizedBox(
                        width: 480,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pilih format unduhan di bawah atau salin pratinjau data:',
                              style: AppTextStyles.caption,
                            ),
                            const SizedBox(height: 10),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 240),
                              child: SingleChildScrollView(
                                child: SelectableText(
                                  json,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: json));
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Laporan disalin ke clipboard.'),
                              ),
                            );
                          },
                          child: const Text('Salin'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final res =
                                await ReportExportService.downloadCsv(csv);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(res.message)),
                            );
                          },
                          icon: const Icon(Icons.table_chart_rounded, size: 18),
                          label: const Text('Download CSV'),
                        ),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final res =
                                await ReportExportService.downloadJson(json);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(res.message)),
                            );
                          },
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: const Text('Download JSON'),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const AppIcon(icon: Icons.trending_up_rounded),
                title: Text(
                  'Progress & Statistik',
                  style: AppTextStyles.title,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  SmoothPageRoute(builder: (_) => const ProgressScreen()),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const AppIcon(icon: Icons.auto_awesome_outlined),
                title: Text('AI Assistant', style: AppTextStyles.title),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  SmoothPageRoute(builder: (_) => const ChatScreen()),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: AppIcon(
                  icon: Icons.logout_rounded,
                  color: AppColors.error,
                  backgroundColor: AppColors.errorSoft,
                ),
                title: const Text(
                  'Keluar',
                  style: TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () async {
                  final confirmed = await confirmDialog(
                    context,
                    title: 'Keluar dari akun?',
                    message:
                        'Data kesehatanmu tetap tersimpan di perangkat ini.',
                    confirmLabel: 'Keluar',
                    destructive: true,
                  );
                  if (!confirmed || !context.mounted) return;
                  await AuthService.logout();
                  await state.resetProfileForLogout();
                  if (!context.mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    SmoothPageRoute(builder: (_) => const WelcomeScreen()),
                    (_) => false,
                  );
                },
              ),
            ],
          ),
        ),
      ],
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
            child: ListView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: Responsive.pagePadding(context),
              children: [
                MotionReveal(
                  delayMs: 0,
                  offsetY: 12,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('AKUN & TARGET', style: AppTextStyles.overline),
                            const SizedBox(height: 4),
                            Text('Profil', style: AppTextStyles.display),
                          ],
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            SmoothPageRoute(
                              builder: (_) => const EditProfileScreen(),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primarySoft,
                          foregroundColor: AppColors.primaryText,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text(
                          'Edit Profil',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (isDesktop)
                  MotionReveal(
                    delayMs: 70,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: Column(
                            children: [
                              glassProfileHeader,
                              const SizedBox(height: 16),
                              bmiAndCalorieSection,
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(flex: 6, child: settingsColumn),
                      ],
                    ),
                  )
                else ...[
                  MotionReveal(delayMs: 60, child: glassProfileHeader),
                  const SizedBox(height: 16),
                  MotionReveal(delayMs: 120, child: bmiAndCalorieSection),
                  const SizedBox(height: 22),
                  MotionReveal(delayMs: 170, child: settingsColumn),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withValues(alpha: 0.22),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _age;
  late final TextEditingController _height;
  late final TextEditingController _weight;
  late final TextEditingController _targetWeight;
  late String _gender;
  late Set<HealthGoal> _selectedGoals;
  late String _activityLevel;
  late String _goalDuration;
  bool _initialized = false;
  bool _isDirty = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final state = HealthScope.of(context);
    _name = TextEditingController(text: state.name);
    _email = TextEditingController(text: state.email);
    _age = TextEditingController(text: '${state.age}');
    _height = TextEditingController(text: state.height.toStringAsFixed(0));
    _weight = TextEditingController(text: state.weight.toStringAsFixed(1));
    _targetWeight = TextEditingController(
      text: state.targetWeight.toStringAsFixed(1),
    );
    for (final c in [_name, _email, _age, _height, _weight, _targetWeight]) {
      c.addListener(() {
        if (mounted) {
          setState(() => _isDirty = true);
        }
      });
    }
    _gender = state.gender;
    _selectedGoals = state.healthGoals.toSet();
    _activityLevel = state.activityLevel;
    _goalDuration = state.goalDuration;
    _initialized = true;
  }

  Future<void> _handleBack() async {
    if (!_isDirty) {
      Navigator.pop(context);
      return;
    }
    final leave = await confirmDialog(
      context,
      title: 'Perubahan belum disimpan',
      message: 'Apakah kamu yakin ingin keluar tanpa menyimpan?',
      confirmLabel: 'Keluar',
      destructive: true,
    );
    if (leave && mounted) {
      Navigator.pop(context);
    }
  }

  void _toggleGoal(HealthGoal goal) {
    setState(() {
      if (_selectedGoals.contains(goal)) {
        if (_selectedGoals.length > 1) {
          _selectedGoals.remove(goal);
          _isDirty = true;
        }
      } else {
        if (_selectedGoals.length >= 2) {
          showMessage(context, 'Maksimal pilih 2 tujuan kesehatan.');
          return;
        }
        _selectedGoals.add(goal);
        _isDirty = true;
      }
    });
  }

  double get _previewBmi {
    final h = double.tryParse(_height.text.trim()) ?? 0;
    final w = double.tryParse(_weight.text.trim()) ?? 0;
    if (h <= 0 || w <= 0) return 0;
    final m = h / 100;
    return w / (m * m);
  }

  int get _previewCalories {
    final a = int.tryParse(_age.text.trim()) ?? 21;
    final h = double.tryParse(_height.text.trim()) ?? 160;
    final w = double.tryParse(_weight.text.trim()) ?? 60;
    if (a <= 0 || h <= 0 || w <= 0) return 1800;
    return HealthRecommendations.dailyCalorieTarget(
      weightKg: w,
      heightCm: h,
      age: a,
      gender: _gender,
      activityLevel: _activityLevel,
      goals: _selectedGoals.toList(),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _targetWeight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _handleBack();
      },
      child: Scaffold(
        body: WellnessBackground(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  children: [
                    AppBar(
                      leading: AppBackButton(onPressed: _handleBack),
                      title: const Text('Edit Profil & Target'),
                    ),
                    Expanded(
                      child: ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        children: [
                          GlassCard(
                            radius: AppTheme.radiusLg,
                            blur: 14,
                            tint: AppColors.glassWhiteStrong,
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Estimasi BMI',
                                        style: AppTextStyles.label,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _previewBmi > 0
                                            ? _previewBmi.toStringAsFixed(1)
                                            : '-',
                                        style: AppTextStyles.h2.copyWith(
                                          color: AppColors.primaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Estimasi Kalori Harian',
                                        style: AppTextStyles.label,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${AppDateUtils.formatNumber(_previewCalories)} kkal',
                                        style: AppTextStyles.h2.copyWith(
                                          color: AppColors.accentGoldDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _name,
                            decoration: const InputDecoration(
                              labelText: 'Nama lengkap',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration:
                                const InputDecoration(labelText: 'Email'),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _gender,
                            decoration: const InputDecoration(
                              labelText: 'Jenis kelamin',
                            ),
                            items: const [
                              'Perempuan',
                              'Laki-laki',
                              'Tidak ingin menyebutkan',
                            ]
                                .map((e) =>
                                    DropdownMenuItem(value: e, child: Text(e)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() {
                                  _gender = v;
                                  _isDirty = true;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _age,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Umur (th)',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _height,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Tinggi (cm)',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _weight,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Berat badan (kg)',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _targetWeight,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Target berat (kg)',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Target Kesehatan (pilih 1–2 tujuan)',
                            style: AppTextStyles.title,
                          ),
                          const SizedBox(height: 8),
                          ...HealthGoal.values.map((g) {
                            final selected = _selectedGoals.contains(g);
                            return AppCard(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              color: selected
                                  ? AppColors.primarySoft
                                  : AppColors.surface,
                              borderColor: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                              hasShadow: false,
                              onTap: () => _toggleGoal(g),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(g.label,
                                            style: AppTextStyles.title),
                                        Text(g.description,
                                            style: AppTextStyles.caption),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    selected
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_off_rounded,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textMuted,
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _activityLevel,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Aktivitas harian',
                            ),
                            items: const [
                              'Jarang olahraga',
                              'Ringan (1–2x/minggu)',
                              'Sedang (3–5x/minggu)',
                              'Aktif setiap hari',
                            ]
                                .map((e) =>
                                    DropdownMenuItem(value: e, child: Text(e)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() {
                                  _activityLevel = v;
                                  _isDirty = true;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _goalDuration,
                            decoration: const InputDecoration(
                              labelText: 'Target waktu',
                            ),
                            items: const [
                              '1 bulan',
                              '3 bulan',
                              '6 bulan',
                              '12 bulan',
                            ]
                                .map((e) =>
                                    DropdownMenuItem(value: e, child: Text(e)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() {
                                  _goalDuration = v;
                                  _isDirty = true;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 22),
                          AppButton(
                            label: 'Simpan Perubahan',
                            onPressed: () {
                              final parsedAge =
                                  int.tryParse(_age.text.trim()) ?? 0;
                              final parsedHeight =
                                  double.tryParse(_height.text.trim()) ?? 0;
                              final parsedWeight =
                                  double.tryParse(_weight.text.trim()) ?? 0;
                              final parsedTarget =
                                  double.tryParse(_targetWeight.text.trim()) ??
                                      0;

                              if (parsedAge <= 0 ||
                                  parsedHeight <= 0 ||
                                  parsedWeight <= 0 ||
                                  parsedTarget <= 0) {
                                showMessage(
                                  context,
                                  'Masukkan usia, tinggi, berat, dan target berat yang valid (> 0).',
                                );
                                return;
                              }

                              state.updateProfile(
                                name: _name.text.trim().isEmpty
                                    ? state.name
                                    : _name.text.trim(),
                                email: _email.text.trim().isEmpty
                                    ? state.email
                                    : _email.text.trim(),
                                gender: _gender,
                                age: parsedAge,
                                height: parsedHeight,
                                weight: parsedWeight,
                                targetWeight: parsedTarget,
                                healthGoals: _selectedGoals.toList(),
                                activityLevel: _activityLevel,
                                goalDuration: _goalDuration,
                              );
                              _isDirty = false;
                              showMessage(
                                  context, '✓ Profil berhasil diperbarui');
                              Navigator.pop(context);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
