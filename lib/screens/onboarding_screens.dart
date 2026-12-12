import 'package:flutter/material.dart';
import '../models/health_models.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../widgets/common_widgets.dart';
import 'main_shell.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _age = TextEditingController(text: '21');
  final _height = TextEditingController(text: '160');
  final _weight = TextEditingController(text: '62');
  final _target = TextEditingController(text: '58');

  String _gender = 'Perempuan';
  String _activity = 'Sedang (3–5x/minggu)';

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _target.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);

    return AuthScaffold(
      title: 'Data Diri',
      subtitle: 'Bantu kami menyesuaikan rekomendasi kesehatanmu.',
      children: [
        AppCard(
          color: AppColors.primarySoft,
          borderColor: AppColors.primary.withValues(alpha: 0.2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          hasShadow: false,
          child: Text(
            'Halo, ${state.name}',
            style: AppTextStyles.title.copyWith(color: AppColors.primaryDark),
          ),
        ),
        const SizedBox(height: 16),
        // Wrapped in MotionReveal
        MotionReveal(
          delayMs: 150,
          child: TextField(
            controller: _age,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Umur (tahun)'),
          ),
        ),
        const SizedBox(height: 12),
        MotionReveal(
          delayMs: 250,
          child: DropdownButtonFormField<String>(
          initialValue: _gender,
          decoration: const InputDecoration(labelText: 'Jenis kelamin'),
          items: const [
              'Perempuan',
              'Laki-laki',
              'Tidak ingin menyebutkan',
            ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) {
              if (v != null) setState(() => _gender = v);
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MotionReveal(
                delayMs: 350,
                child: TextField(
                  controller: _height,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Tinggi (cm)'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MotionReveal(
                delayMs: 450,
                child: TextField(
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Berat (kg)'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        MotionReveal(
          delayMs: 550,
          child: DropdownButtonFormField<String>(
            initialValue: _activity,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Aktivitas harian'),
            items: const [
              'Jarang olahraga',
              'Ringan (1–2x/minggu)',
              'Sedang (3–5x/minggu)',
              'Aktif (6–7x/minggu)',
            ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) {
              if (v != null) setState(() => _activity = v);
            },
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _target,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Target berat badan (kg)',
          ),
        ),
        const SizedBox(height: 22),
        AppButton(
          label: 'Lanjut',
          onPressed: () {
            final parsedAge = int.tryParse(_age.text.trim()) ?? 0;
            final parsedHeight = double.tryParse(_height.text.trim()) ?? 0;
            final parsedWeight = double.tryParse(_weight.text.trim()) ?? 0;
            final parsedTarget = double.tryParse(_target.text.trim()) ?? 0;
            if (parsedAge <= 0 ||
                parsedHeight <= 0 ||
                parsedWeight <= 0 ||
                parsedTarget <= 0) {
              showMessage(
                context,
                'Masukkan umur, tinggi, berat, dan target berat yang valid.',
              );
              return;
            }
            state.updateProfile(
              age: parsedAge,
              gender: _gender,
              height: parsedHeight,
              weight: parsedWeight,
              targetWeight: parsedTarget,
              activityLevel: _activity,
            );
            Navigator.push(
              context,
              SmoothPageRoute(builder: (_) => const GoalScreen()),
            );
          },
        ),
      ],
    );
  }
}

class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key});

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  final Set<HealthGoal> _selectedGoals = {HealthGoal.loseWeight};
  String _duration = '3 bulan';

  void _toggleGoal(HealthGoal goal) {
    setState(() {
      if (_selectedGoals.contains(goal)) {
        if (_selectedGoals.length > 1) {
          _selectedGoals.remove(goal);
        }
      } else {
        if (_selectedGoals.length >= 2) {
          showMessage(context, 'Maksimal pilih 2 tujuan kesehatan.');
          return;
        }
        _selectedGoals.add(goal);
      }
    });
  }

  IconData _iconForGoal(HealthGoal goal) {
    switch (goal) {
      case HealthGoal.loseWeight:
        return Icons.directions_run_rounded;
      case HealthGoal.gainWeight:
        return Icons.fitness_center_rounded;
      case HealthGoal.maintainWeight:
        return Icons.health_and_safety_rounded;
      case HealthGoal.healthyLifestyle:
        return Icons.spa_rounded;
    }
  }

  Color _colorForGoal(HealthGoal goal) {
    switch (goal) {
      case HealthGoal.loseWeight:
        return AppColors.primary;
      case HealthGoal.gainWeight:
        return AppColors.calorieDark;
      case HealthGoal.maintainWeight:
        return AppColors.hydration;
      case HealthGoal.healthyLifestyle:
        return AppColors.sleep;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Tentukan Target'),
      ),
      body: WellnessBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              const Text('Apa tujuan utamamu?', style: AppTextStyles.h1),
              const SizedBox(height: 6),
              const Text(
                'Pilih 1 atau 2 tujuan. Meal Plan, jadwal, dan rekomendasi olahraga akan disesuaikan otomatis.',
                style: AppTextStyles.bodyMuted,
              ),
              const SizedBox(height: 18),
              ...HealthGoal.values.map((g) {
                final selected = _selectedGoals.contains(g);
                final color = _colorForGoal(g);
                return AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  color: selected ? AppColors.primarySoft : AppColors.surface,
                  borderColor: selected ? AppColors.primary : AppColors.border,
                  hasShadow: !selected,
                  onTap: () => _toggleGoal(g),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.14),
                        child: Icon(_iconForGoal(g), color: color),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(g.label, style: AppTextStyles.title),
                            const SizedBox(height: 2),
                            Text(g.description, style: AppTextStyles.caption),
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
                initialValue: _duration,
                decoration: const InputDecoration(labelText: 'Target waktu'),
                items: const [
                  '1 bulan',
                  '3 bulan',
                  '6 bulan',
                  '12 bulan',
                ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _duration = v);
                },
              ),
              const SizedBox(height: 22),
              AppButton(
                label: 'Mulai Hidup Sehat',
                onPressed: () {
                  state.updateProfile(
                    healthGoals: _selectedGoals.toList(),
                    goalDuration: _duration,
                  );
                  Navigator.pushAndRemoveUntil(
                    context,
                    SmoothPageRoute(builder: (_) => const MainShell()),
                    (_) => false,
                  );
                },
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
