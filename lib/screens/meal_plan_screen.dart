import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/health_models.dart';
import '../services/health_recommendations.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../utils/date_utils.dart';
import '../widgets/common_widgets.dart';
import '../widgets/food_image_preview.dart';

enum _MealFilter {
  all('Semua'),
  breakfast('Sarapan'),
  lunch('Makan Siang'),
  dinner('Makan Malam'),
  snack('Camilan');

  final String label;
  const _MealFilter(this.label);

  bool matches(MealCategory category) {
    switch (this) {
      case _MealFilter.all:
        return true;
      case _MealFilter.breakfast:
        return category == MealCategory.breakfast;
      case _MealFilter.lunch:
        return category == MealCategory.lunch;
      case _MealFilter.dinner:
        return category == MealCategory.dinner;
      case _MealFilter.snack:
        return category.isSnack;
    }
  }
}

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  DateTime _selectedDate = AppDateUtils.today();
  bool _onlyFavorites = false;
  _MealFilter _categoryFilter = _MealFilter.all;

  Future<void> _openFoodPicker(
    BuildContext context,
    HealthState state,
    MealItem currentMeal,
  ) async {
    final options = HealthRecommendations.optionsForCategory(
      category: currentMeal.category,
      goals: state.healthGoals,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          expand: false,
          builder: (ctx, scrollCtrl) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pilih ${currentMeal.category.label}',
                              style: AppTextStyles.h2,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Rekomendasi: ${state.healthGoalsSummary}',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openMealDetail(context, state, currentMeal);
                        },
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: const Text('Kelola'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: options.length,
                    itemBuilder: (ctx, index) {
                      final rec = options[index];
                      final isSelected =
                          currentMeal.recommendationId == rec.id ||
                              currentMeal.name == rec.name;

                      return AppCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        color: isSelected
                            ? AppColors.primarySoft
                            : AppColors.surface,
                        borderColor:
                            isSelected ? AppColors.primary : AppColors.border,
                        hasShadow: !isSelected,
                        onTap: () {
                          state.replaceMealWithRecommendation(
                            _selectedDate,
                            currentMeal,
                            rec,
                          );
                          Navigator.pop(ctx);
                          showMessage(
                            context,
                            '${currentMeal.category.label} diubah ke ${rec.name}.',
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FoodImagePreview(
                              foodName: rec.name,
                              imagePath: rec.imagePath,
                              category: rec.category,
                              height: 128,
                              borderRadius: 16,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(rec.name, style: AppTextStyles.title),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${rec.calories} kkal',
                                        style: AppTextStyles.caption.copyWith(
                                          color: AppColors.accentGoldDark,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _MacroPill('Protein ${rec.proteinGrams}g'),
                                _MacroPill('Karbo ${rec.carbsGrams}g'),
                                _MacroPill('Lemak ${rec.fatGrams}g'),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openMealForm(
    BuildContext context,
    HealthState state, {
    MealItem? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final calCtrl = TextEditingController(
      text: existing != null ? '${existing.calories}' : '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    MealCategory category = existing?.category ??
        (_categoryFilter == _MealFilter.lunch
            ? MealCategory.lunch
            : _categoryFilter == _MealFilter.dinner
                ? MealCategory.dinner
                : _categoryFilter == _MealFilter.snack
                    ? MealCategory.afternoonSnack
                    : MealCategory.breakfast);
    String uploadedImageData = existing?.imageData ?? '';
    String existingImagePath = existing?.imagePath ?? '';
    final picker = ImagePicker();

    Future<void> pickImage(
      ImageSource source,
      void Function(VoidCallback) setModalState,
    ) async {
      try {
        final file = await picker.pickImage(
          source: source,
          maxWidth: 900,
          imageQuality: 82,
        );
        if (file == null) return;
        final bytes = await file.readAsBytes();
        setModalState(() {
          uploadedImageData = base64Encode(bytes);
          existingImagePath = '';
        });
      } catch (_) {
        if (context.mounted) {
          showMessage(
            context,
            'Tidak dapat membuka kamera atau galeri pada perangkat ini.',
          );
        }
      }
    }

    Future<void> showPhotoSourcePicker(
      BuildContext sheetContext,
      void Function(VoidCallback) setModalState,
    ) async {
      await showModalBottomSheet<void>(
        context: sheetContext,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (srcCtx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pilih Foto Makanan', style: AppTextStyles.h2),
                const SizedBox(height: 12),
                ListTile(
                  leading: const AppIcon(icon: Icons.photo_camera_outlined),
                  title: const Text('Ambil Foto', style: AppTextStyles.title),
                  subtitle: const Text(
                    'Gunakan kamera perangkat',
                    style: AppTextStyles.caption,
                  ),
                  onTap: () {
                    Navigator.pop(srcCtx);
                    pickImage(ImageSource.camera, setModalState);
                  },
                ),
                ListTile(
                  leading: const AppIcon(icon: Icons.photo_library_outlined),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: AppTextStyles.title,
                  ),
                  subtitle: const Text(
                    'Pilih foto makanan dari galeri',
                    style: AppTextStyles.caption,
                  ),
                  onTap: () {
                    Navigator.pop(srcCtx);
                    pickImage(ImageSource.gallery, setModalState);
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final hasPhoto =
                uploadedImageData.isNotEmpty || existingImagePath.isNotEmpty;

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null ? 'Tambah Makanan' : 'Edit Makanan',
                      style: AppTextStyles.h2,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<MealCategory>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: MealCategory.values
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => category = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama makanan',
                        hintText: 'Contoh: Oatmeal + Berry',
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Foto Makanan', style: AppTextStyles.caption),
                    const SizedBox(height: 6),
                    AnimatedSwitcher(
                      duration: AppMotion.duration(context, 200),
                      child: hasPhoto
                          ? Column(
                              key: const ValueKey('preview'),
                              children: [
                                Stack(
                                  children: [
                                    FoodImagePreview(
                                      foodName: nameCtrl.text,
                                      imagePath: existingImagePath,
                                      imageData: uploadedImageData,
                                      category: category,
                                      height: 150,
                                      borderRadius: 18,
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: GlassPill(
                                        tint: Colors.black
                                            .withValues(alpha: 0.55),
                                        padding: const EdgeInsets.all(6),
                                        onTap: () => setModalState(() {
                                          uploadedImageData = '';
                                          existingImagePath = '';
                                        }),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => showPhotoSourcePicker(
                                          ctx,
                                          setModalState,
                                        ),
                                        icon: const Icon(
                                          Icons.photo_camera_outlined,
                                          size: 17,
                                        ),
                                        label: const Text('Ganti Foto'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton.icon(
                                      onPressed: () => setModalState(() {
                                        uploadedImageData = '';
                                        existingImagePath = '';
                                      }),
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.error,
                                      ),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 17,
                                      ),
                                      label: const Text('Hapus'),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : InkWell(
                              key: const ValueKey('empty'),
                              onTap: () =>
                                  showPhotoSourcePicker(ctx, setModalState),
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                width: double.infinity,
                                height: 118,
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_a_photo_outlined,
                                      size: 28,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Tambah Foto',
                                      style: AppTextStyles.title,
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Ambil dari kamera atau galeri',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: calCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Kalori (kkal)',
                        hintText: 'Contoh: 300',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                      ),
                    ),
                    const SizedBox(height: 18),
                    AppButton(
                      label: existing == null ? 'Simpan Makanan' : 'Perbarui',
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        final calories = int.tryParse(calCtrl.text.trim()) ?? 0;
                        if (name.isEmpty || calories <= 0) {
                          showMessage(
                            context,
                            'Masukkan nama makanan dan kalori yang valid.',
                          );
                          return;
                        }
                        if (existing == null) {
                          state.addMeal(
                            _selectedDate,
                            MealItem(
                              id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                              category: category,
                              name: name,
                              calories: calories,
                              notes: notesCtrl.text.trim(),
                              imageData: uploadedImageData,
                            ),
                          );
                          showMessage(context, '✓ Makanan berhasil ditambahkan');
                        } else {
                          state.updateMeal(
                            _selectedDate,
                            existing.copyWith(
                              category: category,
                              name: name,
                              calories: calories,
                              notes: notesCtrl.text.trim(),
                              imagePath: existingImagePath,
                              imageData: uploadedImageData,
                            ),
                          );
                          showMessage(context, '✓ Menu berhasil diperbarui');
                        }
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openMealDetail(
    BuildContext context,
    HealthState state,
    MealItem meal,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FoodImagePreview(
                  foodName: meal.name,
                  imagePath: meal.imagePath,
                  imageData: meal.imageData,
                  category: meal.category,
                  height: 165,
                  borderRadius: 20,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            meal.category.label.toUpperCase(),
                            style: AppTextStyles.overline,
                          ),
                          const SizedBox(height: 2),
                          Text(meal.name, style: AppTextStyles.h2),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentGoldSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${meal.calories} kkal',
                        style: const TextStyle(
                          color: AppColors.accentGoldDark,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                if (meal.proteinGrams > 0 ||
                    meal.carbsGrams > 0 ||
                    meal.fatGrams > 0) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _MacroPill('Protein ${meal.proteinGrams}g'),
                      _MacroPill('Karbo ${meal.carbsGrams}g'),
                      _MacroPill('Lemak ${meal.fatGrams}g'),
                    ],
                  ),
                ],
                if (meal.notes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(meal.notes, style: AppTextStyles.bodyMuted),
                ],
                const SizedBox(height: 18),
                AppButton(
                  label: meal.isConsumed
                      ? 'Tandai Belum Dikonsumsi'
                      : 'Tandai Sudah Dikonsumsi',
                  icon: meal.isConsumed
                      ? Icons.undo_rounded
                      : Icons.check_circle_outline_rounded,
                  onPressed: () {
                    state.toggleMealConsumed(_selectedDate, meal.id);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Ganti Menu',
                        icon: Icons.swap_horiz_rounded,
                        variant: AppButtonVariant.soft,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openFoodPicker(context, state, meal);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppButton(
                        label: 'Edit',
                        icon: Icons.edit_outlined,
                        variant: AppButtonVariant.outlined,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openMealForm(context, state, existing: meal);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: 'Hapus makanan',
                      onPressed: () async {
                        final confirmed = await confirmDialog(
                          context,
                          title: 'Hapus makanan ini?',
                          message:
                              'Data yang dihapus tidak dapat dikembalikan.',
                          confirmLabel: 'Hapus',
                          destructive: true,
                        );
                        if (!confirmed || !context.mounted) return;
                        state.deleteMeal(_selectedDate, meal.id);
                        Navigator.pop(ctx);
                        showUndoMessage(
                          context,
                          '✓ Makanan berhasil dihapus',
                          () => state.addMeal(_selectedDate, meal),
                        );
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final log = state.logForDate(_selectedDate);
    final targetCal = state.dailyCalorieTarget;
    final consumedCal = log.consumedCalories;
    final calRatio =
        targetCal > 0 ? (consumedCal / targetCal).clamp(0.0, 1.0) : 0.0;

    final totalProtein = log.meals
        .where((m) => m.isConsumed)
        .fold(0, (s, m) => s + m.proteinGrams);
    final totalCarbs = log.meals
        .where((m) => m.isConsumed)
        .fold(0, (s, m) => s + m.carbsGrams);
    final totalFat =
        log.meals.where((m) => m.isConsumed).fold(0, (s, m) => s + m.fatGrams);

    final filteredMeals =
        log.meals.where((m) => _categoryFilter.matches(m.category)).toList();
    final favoriteList = state.favoriteMeals
        .where((m) => _categoryFilter.matches(m.category))
        .toList();

    final isDesktop = Responsive.isDesktop(context);

    final calorieGlassCard = GlassCard(
      radius: AppTheme.radiusXl,
      blur: 18,
      tint: AppColors.glassWhiteStrong,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          WellnessRing(
            progress: calRatio,
            size: 86,
            strokeWidth: 8,
            color: AppColors.accentGold,
            trackColor: AppColors.accentGoldSoft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${(calRatio * 100).round()}%',
                  style: AppTextStyles.title.copyWith(
                    color: AppColors.accentGoldDark,
                    fontSize: 17,
                  ),
                ),
                const Text('KALORI', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.healthGoalsSummary.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.overline,
                ),
                const SizedBox(height: 4),
                Text(
                  '${AppDateUtils.formatNumber(consumedCal)} / ${AppDateUtils.formatNumber(targetCal)} kkal',
                  style: AppTextStyles.h1.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rencana menu: ${AppDateUtils.formatNumber(log.plannedCalories)} kkal',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MacroPill('Protein ${totalProtein}g'),
                    _MacroPill('Karbo ${totalCarbs}g'),
                    _MacroPill('Lemak ${totalFat}g'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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
                // Minimalist Editorial Header
                MotionReveal(
                  delayMs: 0,
                  offsetY: 12,
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'NUTRISI HARIAN',
                              style: AppTextStyles.overline,
                            ),
                            SizedBox(height: 4),
                            Text('Meal Plan', style: AppTextStyles.display),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _openMealForm(context, state),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text(
                          'Tambah',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Top Calendar + Glass Calorie Card
                MotionReveal(
                  delayMs: 60,
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: DateStrip(
                                selectedDate: _selectedDate,
                                onDateSelected: (d) =>
                                    setState(() => _selectedDate = d),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(flex: 6, child: calorieGlassCard),
                          ],
                        )
                      : Column(
                          children: [
                            DateStrip(
                              selectedDate: _selectedDate,
                              onDateSelected: (d) =>
                                  setState(() => _selectedDate = d),
                            ),
                            const SizedBox(height: 14),
                            calorieGlassCard,
                          ],
                        ),
                ),

                const SizedBox(height: 20),

                // Segmented Toggle + Category Filter Pills
                MotionReveal(
                  delayMs: 110,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassCard(
                        radius: 18,
                        blur: 12,
                        padding: const EdgeInsets.all(5),
                        hasShadow: false,
                        child: Row(
                          children: [
                            Expanded(
                              child: _SegmentPill(
                                label: 'Menu Harian',
                                selected: !_onlyFavorites,
                                onTap: () =>
                                    setState(() => _onlyFavorites = false),
                              ),
                            ),
                            Expanded(
                              child: _SegmentPill(
                                label: 'Favorit (${state.favoriteMeals.length})',
                                selected: _onlyFavorites,
                                onTap: () =>
                                    setState(() => _onlyFavorites = true),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: _MealFilter.values.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final filter = _MealFilter.values[index];
                            final selected = _categoryFilter == filter;
                            return ChoiceChip(
                              label: Text(filter.label),
                              selected: selected,
                              showCheckmark: false,
                              onSelected: (_) =>
                                  setState(() => _categoryFilter = filter),
                              selectedColor: AppColors.primary,
                              backgroundColor: AppColors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                AnimatedSwitcher(
                  duration: AppMotion.duration(context, 260),
                  switchInCurve: Curves.easeOutQuart,
                  switchOutCurve: Curves.easeInCubic,
                  child: _onlyFavorites
                      ? _buildFavoritesGrid(context, state, favoriteList)
                      : _buildDailyMealsGrid(context, state, filteredMeals),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDailyMealsGrid(
    BuildContext context,
    HealthState state,
    List<MealItem> meals,
  ) {
    if (meals.isEmpty) {
      return EmptyStateView(
        key: ValueKey('empty_daily_${_categoryFilter.name}'),
        icon: Icons.restaurant_menu_rounded,
        title: 'Belum ada menu di kategori ${_categoryFilter.label}',
        subtitle: 'Tambahkan makanan sehat baru untuk kategori ini.',
        actionLabel: 'Tambah Makanan',
        onAction: () => _openMealForm(context, state),
      );
    }

    return LayoutBuilder(
      key: ValueKey(
        'daily_${_categoryFilter.name}_${AppDateUtils.toKey(_selectedDate)}',
      ),
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 980
            ? 3
            : (constraints.maxWidth >= 600 ? 2 : 1);
        if (cols == 1) {
          return Column(
            children: meals.map((meal) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _EditorialMealCard(
                  meal: meal,
                  onTap: () => _openMealDetail(context, state, meal),
                  onToggleFavorite: () {
                    final adding = !meal.isFavorite;
                    state.toggleMealFavorite(_selectedDate, meal.id);
                    showMessage(
                      context,
                      adding
                          ? '✓ Ditambahkan ke favorit'
                          : 'Dihapus dari favorit',
                    );
                  },
                  onToggleConsumed: () {
                    final completing = !meal.isConsumed;
                    state.toggleMealConsumed(_selectedDate, meal.id);
                    if (completing) {
                      showMessage(context, '✓ Menu selesai dikonsumsi');
                    }
                  },
                ),
              );
            }).toList(),
          );
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.94,
          ),
          itemCount: meals.length,
          itemBuilder: (context, index) {
            final meal = meals[index];
            return _EditorialMealCard(
              meal: meal,
              onTap: () => _openMealDetail(context, state, meal),
              onToggleFavorite: () {
                final adding = !meal.isFavorite;
                state.toggleMealFavorite(_selectedDate, meal.id);
                showMessage(
                  context,
                  adding ? '✓ Ditambahkan ke favorit' : 'Dihapus dari favorit',
                );
              },
              onToggleConsumed: () {
                final completing = !meal.isConsumed;
                state.toggleMealConsumed(_selectedDate, meal.id);
                if (completing) {
                  showMessage(context, '✓ Menu selesai dikonsumsi');
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _buildFavoritesGrid(
    BuildContext context,
    HealthState state,
    List<MealItem> favorites,
  ) {
    if (favorites.isEmpty) {
      return EmptyStateView(
        key: ValueKey('empty_fav_${_categoryFilter.name}'),
        icon: Icons.favorite_border_rounded,
        title: 'Belum ada makanan favorit',
        subtitle:
            'Ketuk ikon hati pada menu favoritmu agar mudah ditambahkan ke jadwal kapan saja.',
        actionLabel: 'Lihat Menu Harian',
        onAction: () => setState(() => _onlyFavorites = false),
      );
    }

    return LayoutBuilder(
      key: ValueKey('fav_${_categoryFilter.name}'),
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 980
            ? 3
            : (constraints.maxWidth >= 600 ? 2 : 1);
        final cards = favorites.map((meal) {
          return _EditorialMealCard(
            meal: meal.copyWith(isFavorite: true),
            favoriteMode: true,
            onTap: () {
              final key = AppDateUtils.toKey(_selectedDate);
              state.addMeal(
                _selectedDate,
                meal.copyWith(
                  id: '${key}_fav_${DateTime.now().millisecondsSinceEpoch}',
                  isConsumed: false,
                  isFavorite: true,
                ),
              );
              showMessage(
                context,
                '✓ "${meal.name}" ditambahkan ke ${AppDateUtils.formatDayMonth(_selectedDate)}',
              );
            },
            onToggleFavorite: () {
              state.removeFavoriteFromCatalog(meal);
              showMessage(context, 'Dihapus dari favorit');
            },
            onToggleConsumed: () {
              final key = AppDateUtils.toKey(_selectedDate);
              state.addMeal(
                _selectedDate,
                meal.copyWith(
                  id: '${key}_fav_${DateTime.now().millisecondsSinceEpoch}',
                  isConsumed: false,
                  isFavorite: true,
                ),
              );
              showMessage(
                context,
                '✓ "${meal.name}" ditambahkan ke jadwal makan',
              );
            },
          );
        }).toList();

        if (cols == 1) {
          return Column(
            children: cards
                .map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: c,
                  ),
                )
                .toList(),
          );
        }

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: cols,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.94,
          children: cards,
        );
      },
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, 220),
        curve: Curves.easeOutQuart,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _EditorialMealCard extends StatelessWidget {
  final MealItem meal;
  final bool favoriteMode;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback onToggleConsumed;

  const _EditorialMealCard({
    required this.meal,
    this.favoriteMode = false,
    required this.onTap,
    required this.onToggleFavorite,
    required this.onToggleConsumed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: (!favoriteMode && meal.isConsumed) ? 0.82 : 1.0,
      duration: AppMotion.duration(context, 220),
      child: AppCard(
        radius: AppTheme.radiusXl,
        padding: EdgeInsets.zero,
        borderColor: (!favoriteMode && meal.isConsumed)
            ? AppColors.primary.withValues(alpha: 0.4)
            : AppColors.border,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 166,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTheme.radiusXl - 1),
                    ),
                    child: FoodImagePreview(
                      foodName: meal.name,
                      imagePath: meal.imagePath,
                      imageData: meal.imageData,
                      category: meal.category,
                      height: 166,
                      borderRadius: 0,
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppTheme.radiusXl - 1),
                        ),
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.32),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.25),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: GlassPill(
                      tint: Colors.black.withValues(alpha: 0.36),
                      child: Text(
                        meal.category.label.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: GlassPill(
                      tint: AppColors.accentGold.withValues(alpha: 0.92),
                      borderColor: Colors.white.withValues(alpha: 0.45),
                      child: Text(
                        '${meal.calories} kkal',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    right: 12,
                    child: GlassPill(
                      tint: Colors.white.withValues(alpha: 0.84),
                      padding: const EdgeInsets.all(8),
                      onTap: onToggleFavorite,
                      child: AnimatedScale(
                        scale: meal.isFavorite ? 1.15 : 1.0,
                        duration: AppMotion.duration(context, 180),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          meal.isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 18,
                          color: meal.isFavorite
                              ? AppColors.accent
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meal.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 16,
                      decoration: (!favoriteMode && meal.isConsumed)
                          ? TextDecoration.lineThrough
                          : null,
                      color: (!favoriteMode && meal.isConsumed)
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (meal.notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      meal.notes,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (meal.proteinGrams > 0)
                        _MacroPill('P ${meal.proteinGrams}g'),
                      if (meal.carbsGrams > 0) ...[
                        const SizedBox(width: 6),
                        _MacroPill('K ${meal.carbsGrams}g'),
                      ],
                      const Spacer(),
                      InkWell(
                        onTap: onToggleConsumed,
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: AppMotion.duration(context, 220),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: favoriteMode
                                ? AppColors.primarySoft
                                : (meal.isConsumed
                                    ? AppColors.primary
                                    : AppColors.primarySoft),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                favoriteMode
                                    ? Icons.add_rounded
                                    : (meal.isConsumed
                                        ? Icons.check_rounded
                                        : Icons.radio_button_unchecked_rounded),
                                size: 15,
                                color: favoriteMode
                                    ? AppColors.primaryDark
                                    : (meal.isConsumed
                                        ? Colors.white
                                        : AppColors.primaryDark),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                favoriteMode
                                    ? 'Tambahkan'
                                    : (meal.isConsumed ? 'Selesai' : 'Tandai'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: favoriteMode
                                      ? AppColors.primaryDark
                                      : (meal.isConsumed
                                          ? Colors.white
                                          : AppColors.primaryDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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

class _MacroPill extends StatelessWidget {
  final String text;

  const _MacroPill(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
