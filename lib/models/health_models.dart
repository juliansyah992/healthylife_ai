import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum HealthGoal {
  loseWeight('Menurunkan berat badan', 'Defisit kalori sehat & kardio teratur'),
  maintainWeight('Menjaga berat badan', 'Nutrisi seimbang & kebugaran harian'),
  gainWeight('Menaikkan berat badan', 'Surplus kalori sehat & latihan kekuatan'),
  healthyLifestyle('Pola hidup sehat', 'Kebiasaan bugar, tidur cukup, dan hidrasi');

  final String label;
  final String description;
  const HealthGoal(this.label, this.description);

  static HealthGoal fromLabel(String value) {
    final normalized = value.toLowerCase();
    if (normalized.contains('turun') ||
        normalized.contains('menurunkan') ||
        normalized == 'weight_loss') {
      return HealthGoal.loseWeight;
    }
    if (normalized.contains('naik') ||
        normalized.contains('menaikkan') ||
        normalized == 'weight_gain') {
      return HealthGoal.gainWeight;
    }
    if (normalized.contains('jaga') ||
        normalized.contains('menjaga') ||
        normalized == 'maintain_weight') {
      return HealthGoal.maintainWeight;
    }
    return HealthGoal.healthyLifestyle;
  }
}

enum MealCategory {
  breakfast('Sarapan', Icons.free_breakfast_rounded),
  morningSnack('Camilan Pagi', Icons.bakery_dining_rounded),
  lunch('Makan Siang', Icons.lunch_dining_rounded),
  afternoonSnack('Camilan Sore', Icons.apple_rounded),
  dinner('Makan Malam', Icons.soup_kitchen_rounded);

  final String label;
  final IconData icon;

  const MealCategory(this.label, this.icon);

  Color get bgColor {
    switch (this) {
      case MealCategory.breakfast:
      case MealCategory.afternoonSnack:
        return AppColors.calorieSoft;
      case MealCategory.morningSnack:
        return AppColors.accentSoft;
      case MealCategory.lunch:
        return AppColors.primarySoft;
      case MealCategory.dinner:
        return AppColors.sleepSoft;
    }
  }

  Color get iconColor {
    switch (this) {
      case MealCategory.breakfast:
      case MealCategory.afternoonSnack:
        return AppColors.calorieDark;
      case MealCategory.morningSnack:
        return AppColors.accent;
      case MealCategory.lunch:
        return AppColors.primaryText;
      case MealCategory.dinner:
        return AppColors.sleep;
    }
  }

  bool get isSnack =>
      this == MealCategory.morningSnack || this == MealCategory.afternoonSnack;
}

class RecipeInspiration {
  final String id;
  final String title;
  final String shortDescription;
  final int calories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final int fiberGrams;
  final int prepTimeMinutes;
  final MealCategory category;
  final String imagePath;
  final List<String> ingredients;
  final List<String> steps;

  const RecipeInspiration({
    required this.id,
    required this.title,
    required this.shortDescription,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.fiberGrams,
    required this.prepTimeMinutes,
    required this.category,
    required this.imagePath,
    required this.ingredients,
    required this.steps,
  });

  MealItem toMealItem(String dateKey) => MealItem(
        id: '${dateKey}_recipe_${id}_${DateTime.now().millisecondsSinceEpoch}',
        recommendationId: id,
        category: category,
        name: title,
        calories: calories,
        proteinGrams: proteinGrams,
        carbsGrams: carbsGrams,
        fatGrams: fatGrams,
        notes: shortDescription,
        imagePath: imagePath,
      );
}

class MealRecommendation {
  final String id;
  final MealCategory category;
  final String name;
  final int calories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final String description;
  final List<HealthGoal> suitableGoals;
  final String imagePath;

  const MealRecommendation({
    required this.id,
    required this.category,
    required this.name,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.description,
    required this.suitableGoals,
    required this.imagePath,
  });

  MealItem toMealItem(String dateKey) => MealItem(
        id: '${dateKey}_${category.name}_$id',
        recommendationId: id,
        category: category,
        name: name,
        calories: calories,
        proteinGrams: proteinGrams,
        carbsGrams: carbsGrams,
        fatGrams: fatGrams,
        notes: description,
        imagePath: imagePath,
      );
}

class MealItem {
  final String id;
  final String? recommendationId;
  final MealCategory category;
  final String name;
  final int calories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final String notes;
  final String imagePath;
  final String imageData;
  final bool isConsumed;
  final bool isFavorite;

  const MealItem({
    required this.id,
    this.recommendationId,
    required this.category,
    required this.name,
    required this.calories,
    this.proteinGrams = 0,
    this.carbsGrams = 0,
    this.fatGrams = 0,
    this.notes = '',
    this.imagePath = '',
    this.imageData = '',
    this.isConsumed = false,
    this.isFavorite = false,
  });

  String get favoriteKey =>
      (recommendationId != null && recommendationId!.isNotEmpty)
          ? recommendationId!
          : name.trim().toLowerCase();

  MealItem copyWith({
    String? id,
    String? recommendationId,
    MealCategory? category,
    String? name,
    int? calories,
    int? proteinGrams,
    int? carbsGrams,
    int? fatGrams,
    String? notes,
    String? imagePath,
    String? imageData,
    bool? isConsumed,
    bool? isFavorite,
  }) {
    return MealItem(
      id: id ?? this.id,
      recommendationId: recommendationId ?? this.recommendationId,
      category: category ?? this.category,
      name: name ?? this.name,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      notes: notes ?? this.notes,
      imagePath: imagePath ?? this.imagePath,
      imageData: imageData ?? this.imageData,
      isConsumed: isConsumed ?? this.isConsumed,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'recommendationId': recommendationId,
        'category': category.name,
        'name': name,
        'calories': calories,
        'proteinGrams': proteinGrams,
        'carbsGrams': carbsGrams,
        'fatGrams': fatGrams,
        'notes': notes,
        'imagePath': imagePath,
        'imageData': imageData,
        'isConsumed': isConsumed,
        'isFavorite': isFavorite,
      };

  factory MealItem.fromJson(Map<String, dynamic> json) {
    final categoryName = json['category'] as String? ?? 'breakfast';
    final category = MealCategory.values.firstWhere(
      (c) => c.name == categoryName,
      orElse: () => MealCategory.breakfast,
    );
    return MealItem(
      id: json['id'] as String,
      recommendationId: json['recommendationId'] as String?,
      category: category,
      name: json['name'] as String,
      calories: (json['calories'] as num).toInt(),
      proteinGrams: (json['proteinGrams'] as num?)?.toInt() ?? 0,
      carbsGrams: (json['carbsGrams'] as num?)?.toInt() ?? 0,
      fatGrams: (json['fatGrams'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String? ?? '',
      imagePath: json['imagePath'] as String? ?? '',
      imageData: json['imageData'] as String? ?? '',
      isConsumed: json['isConsumed'] as bool? ?? false,
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}

class ScheduleItem {
  final String id;
  final String title;
  final String subtitle;
  final String timeLabel;
  final bool isCompleted;
  final bool isCustom;
  final bool reminderEnabled;
  final bool isManualOverride;

  const ScheduleItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    this.isCompleted = false,
    this.isCustom = false,
    this.reminderEnabled = false,
    this.isManualOverride = false,
  });

  ScheduleItem copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? timeLabel,
    bool? isCompleted,
    bool? isCustom,
    bool? reminderEnabled,
    bool? isManualOverride,
  }) {
    return ScheduleItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      timeLabel: timeLabel ?? this.timeLabel,
      isCompleted: isCompleted ?? this.isCompleted,
      isCustom: isCustom ?? this.isCustom,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      isManualOverride: isManualOverride ?? this.isManualOverride,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'timeLabel': timeLabel,
        'isCompleted': isCompleted,
        'isCustom': isCustom,
        'reminderEnabled': reminderEnabled,
        'isManualOverride': isManualOverride,
      };

  factory ScheduleItem.fromJson(Map<String, dynamic> json) => ScheduleItem(
        id: json['id'] as String,
        title: json['title'] as String,
        subtitle: json['subtitle'] as String? ?? '',
        timeLabel: json['timeLabel'] as String? ?? '',
        isCompleted: json['isCompleted'] as bool? ?? false,
        isCustom: json['isCustom'] as bool? ?? false,
        reminderEnabled: json['reminderEnabled'] as bool? ?? false,
        isManualOverride: json['isManualOverride'] as bool? ?? false,
      );
}

enum WorkoutCategory {
  all('Semua'),
  running('Lari'),
  yoga('Yoga'),
  gym('Gym'),
  stretching('Stretching');

  final String label;
  const WorkoutCategory(this.label);
}

class WorkoutItem {
  final String id;
  final String title;
  final WorkoutCategory category;
  final int durationMinutes;
  final int estimatedCalories;
  final String difficulty;
  final String description;
  final String imagePath;
  final List<HealthGoal> recommendedFor;
  final List<String> instructions;
  final String? youtubeVideoId;
  final String? youtubeChannelName;

  const WorkoutItem({
    required this.id,
    required this.title,
    required this.category,
    required this.durationMinutes,
    required this.estimatedCalories,
    required this.difficulty,
    required this.description,
    required this.imagePath,
    required this.recommendedFor,
    this.instructions = const [],
    this.youtubeVideoId,
    this.youtubeChannelName,
  });
}

class WorkoutHistoryEntry {
  final String id;
  final String workoutId;
  final String title;
  final WorkoutCategory category;
  final int durationMinutes;
  final int elapsedSeconds;
  final int caloriesBurned;
  final String completedAtIso;
  final String dateKey;

  const WorkoutHistoryEntry({
    required this.id,
    required this.workoutId,
    required this.title,
    required this.category,
    required this.durationMinutes,
    required this.elapsedSeconds,
    required this.caloriesBurned,
    required this.completedAtIso,
    required this.dateKey,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'workoutId': workoutId,
        'title': title,
        'category': category.name,
        'durationMinutes': durationMinutes,
        'elapsedSeconds': elapsedSeconds,
        'caloriesBurned': caloriesBurned,
        'completedAtIso': completedAtIso,
        'dateKey': dateKey,
      };

  factory WorkoutHistoryEntry.fromJson(Map<String, dynamic> json) {
    final categoryName = json['category'] as String? ?? 'running';
    final category = WorkoutCategory.values.firstWhere(
      (c) => c.name == categoryName,
      orElse: () => WorkoutCategory.running,
    );
    return WorkoutHistoryEntry(
      id: json['id'] as String,
      workoutId: json['workoutId'] as String? ?? '',
      title: json['title'] as String? ?? 'Latihan',
      category: category,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      elapsedSeconds: (json['elapsedSeconds'] as num?)?.toInt() ?? 0,
      caloriesBurned: (json['caloriesBurned'] as num?)?.toInt() ?? 0,
      completedAtIso: json['completedAtIso'] as String? ?? '',
      dateKey: json['dateKey'] as String? ?? '',
    );
  }
}

class DailyHealthLog {
  final String dateKey;
  final List<MealItem> meals;
  final List<ScheduleItem> schedules;
  final int waterGlasses;
  final List<String> waterHistory;
  final int steps;
  final int exerciseMinutes;
  final int burnedCalories;
  final List<String> completedWorkoutIds;
  final List<WorkoutHistoryEntry> workoutHistory;
  final double sleepHours;

  const DailyHealthLog({
    required this.dateKey,
    required this.meals,
    required this.schedules,
    this.waterGlasses = 0,
    this.waterHistory = const [],
    this.steps = 0,
    this.exerciseMinutes = 0,
    this.burnedCalories = 0,
    this.completedWorkoutIds = const [],
    this.workoutHistory = const [],
    this.sleepHours = 7.5,
  });

  int get consumedCalories => meals
      .where((m) => m.isConsumed)
      .fold(0, (sum, item) => sum + item.calories);

  int get plannedCalories =>
      meals.fold(0, (sum, item) => sum + item.calories);

  DailyHealthLog copyWith({
    String? dateKey,
    List<MealItem>? meals,
    List<ScheduleItem>? schedules,
    int? waterGlasses,
    List<String>? waterHistory,
    int? steps,
    int? exerciseMinutes,
    int? burnedCalories,
    List<String>? completedWorkoutIds,
    List<WorkoutHistoryEntry>? workoutHistory,
    double? sleepHours,
  }) {
    return DailyHealthLog(
      dateKey: dateKey ?? this.dateKey,
      meals: meals ?? this.meals,
      schedules: schedules ?? this.schedules,
      waterGlasses: waterGlasses ?? this.waterGlasses,
      waterHistory: waterHistory ?? this.waterHistory,
      steps: steps ?? this.steps,
      exerciseMinutes: exerciseMinutes ?? this.exerciseMinutes,
      burnedCalories: burnedCalories ?? this.burnedCalories,
      completedWorkoutIds: completedWorkoutIds ?? this.completedWorkoutIds,
      workoutHistory: workoutHistory ?? this.workoutHistory,
      sleepHours: sleepHours ?? this.sleepHours,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'meals': meals.map((m) => m.toJson()).toList(),
        'schedules': schedules.map((s) => s.toJson()).toList(),
        'waterGlasses': waterGlasses,
        'waterHistory': waterHistory,
        'steps': steps,
        'exerciseMinutes': exerciseMinutes,
        'burnedCalories': burnedCalories,
        'completedWorkoutIds': completedWorkoutIds,
        'workoutHistory': workoutHistory.map((w) => w.toJson()).toList(),
        'sleepHours': sleepHours,
      };

  factory DailyHealthLog.fromJson(Map<String, dynamic> json) => DailyHealthLog(
        dateKey: json['dateKey'] as String,
        meals: (json['meals'] as List<dynamic>? ?? [])
            .map((e) => MealItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        schedules: (json['schedules'] as List<dynamic>? ?? [])
            .map((e) => ScheduleItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        waterGlasses: (json['waterGlasses'] as num?)?.toInt() ?? 0,
        waterHistory: List<String>.from(json['waterHistory'] as List? ?? []),
        steps: (json['steps'] as num?)?.toInt() ?? 0,
        exerciseMinutes: (json['exerciseMinutes'] as num?)?.toInt() ?? 0,
        burnedCalories: (json['burnedCalories'] as num?)?.toInt() ?? 0,
        completedWorkoutIds:
            List<String>.from(json['completedWorkoutIds'] as List? ?? []),
        workoutHistory: (json['workoutHistory'] as List<dynamic>? ?? [])
            .map((e) => WorkoutHistoryEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        sleepHours: (json['sleepHours'] as num?)?.toDouble() ?? 7.5,
      );
}
