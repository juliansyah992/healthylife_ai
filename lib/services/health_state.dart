import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pedometer/pedometer.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/health_models.dart';
import '../utils/date_utils.dart';
import 'health_recommendations.dart';

class HealthState extends ChangeNotifier {
  static const String _storageKey = 'healthylife_state_v1';

  bool _isLoading = true;
  String? _errorMessage;

  // Permission handling
  bool _permissionGranted = false;
  Future<void> checkPermission() async {
    if (kIsWeb) return;
    try {
      final status = await Permission.activityRecognition.status;
      _permissionGranted = status.isGranted;
      if (!_permissionGranted) {
        final result = await Permission.activityRecognition.request();
        _permissionGranted = result.isGranted;
      }
    } catch (_) {
      // Platform not supported (e.g. web/desktop)
    }
  }

  // Profile
  String name = 'Bunga Lestari';
  String email = 'bunga@healthylife.ai';
  String avatarPreset = 'initials';
  String avatarData = '';
  int age = 21;
  String gender = 'Perempuan';
  double height = 160;
  double weight = 62;
  double targetWeight = 58;
  String activityLevel = 'Sedang (3–5x/minggu)';
  List<HealthGoal> healthGoals = [HealthGoal.loseWeight];
  String goalDuration = '3 bulan';

  // Preferences
  bool notifications = true;
  bool waterReminder = true;
  bool exerciseReminder = true;
  bool sleepReminder = true;
  bool isDarkMode = false;

  void toggleDarkMode(bool value) {
    isDarkMode = value;
    AppColors.isDark = value;
    notifyListeners();
    _save();
  }

  // Sleep schedule
  int bedtimeHour = 22;
  int bedtimeMinute = 30;
  int wakeHour = 5;
  int wakeMinute = 30;

  // Daily logs keyed by YYYY-MM-DD
  final Map<String, DailyHealthLog> _logs = {};

  // Persisted global favorite meals
  final List<MealItem> _favoriteCatalog = [];

  // Chat messages (persisted)
  final List<String> chatMessages = [
    'Hai! Aku VYRA. Ada yang ingin kamu tanyakan tentang pola hidup sehat hari ini?'
  ];

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  Future<void> showNotification(String title, String body) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'vyra_health_channel',
      'VYRA Health Reminders',
      channelDescription: 'Notification reminders for water, workout, and sleep',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);
    await flutterLocalNotificationsPlugin.show(
      0,
      title,
      body,
      platformChannelSpecifics,
    );
  }

  Stream<StepCount>? _stepCountStream;
  Stream<PedestrianStatus>? _pedestrianStatusStream;
  int _initialStepCount = -1;
  int _currentStepCount = 0;

  void initPedometer() {
    if (_permissionGranted) {
      try {
        _stepCountStream = Pedometer.stepCountStream;
        _stepCountStream?.listen(_onStepCount).onError(_onStepCountError);

        _pedestrianStatusStream = Pedometer.pedestrianStatusStream;
        _pedestrianStatusStream?.listen(_onPedestrianStatusChanged).onError(_onPedestrianStatusError);
      } catch (e) {
        // Pedometer not supported on some emulators/platforms
      }
    }
  }

  void _onStepCount(StepCount event) {
    if (_initialStepCount < 0) {
      _initialStepCount = event.steps;
    }
    _currentStepCount = event.steps - _initialStepCount;
    if (_currentStepCount < 0) _currentStepCount = event.steps;
    
    final today = AppDateUtils.today();
    final log = logForDate(today);
    _logs[log.dateKey] = log.copyWith(steps: 4520 + _currentStepCount);
    notifyListeners();
    _save();
  }

  void _onStepCountError(error) {}

  void _onPedestrianStatusChanged(PedestrianStatus event) {}

  void _onPedestrianStatusError(error) {}

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  HealthGoal get healthGoal =>
      healthGoals.isNotEmpty ? healthGoals.first : HealthGoal.healthyLifestyle;

  String get healthGoalsSummary =>
      healthGoals.map((g) => g.label).join(' + ');

  List<MealItem> get favoriteMeals => List.unmodifiable(_favoriteCatalog);

  bool isFavoriteKey(String key) =>
      _favoriteCatalog.any((m) => m.favoriteKey == key);

  double get bmi {
    if (height <= 0) return 0;
    final meters = height / 100;
    return weight / (meters * meters);
  }

  String get bmiCategory {
    final value = bmi;
    if (value < 18.5) return 'Berat kurang';
    if (value < 25.0) return 'Normal';
    if (value < 30.0) return 'Berat berlebih';
    return 'Obesitas';
  }

  int get dailyCalorieTarget => HealthRecommendations.dailyCalorieTarget(
        weightKg: weight,
        heightCm: height,
        age: age,
        gender: gender,
        activityLevel: activityLevel,
        goals: healthGoals,
      );

  int get dailyWaterTarget =>
      HealthRecommendations.dailyWaterTarget(weight, healthGoals);

  int get dailyExerciseTarget =>
      HealthRecommendations.dailyExerciseTarget(healthGoals);

  int get dailyStepsTarget =>
      HealthRecommendations.dailyStepsTarget(healthGoals);

  DailyHealthLog get todayLog => logForDate(AppDateUtils.today());

  DailyHealthLog logForDate(DateTime date) {
    final key = AppDateUtils.toKey(date);
    final existing = _logs[key];
    if (existing != null) return existing;

    final seededMeals = HealthRecommendations.generateMealsForDate(
      date,
      healthGoals,
    ).map((m) {
      if (isFavoriteKey(m.favoriteKey)) {
        return m.copyWith(isFavorite: true);
      }
      return m;
    }).toList();

    final seeded = DailyHealthLog(
      dateKey: key,
      meals: seededMeals,
      schedules: HealthRecommendations.generateScheduleForDate(
        date,
        healthGoals,
        dailyWaterTarget,
      ),
      waterGlasses: AppDateUtils.isSameDay(date, AppDateUtils.today()) ? 5 : 0,
      waterHistory: AppDateUtils.isSameDay(date, AppDateUtils.today())
          ? ['08.00', '10.30', '12.00', '15.00', '17.30']
          : [],
      steps: AppDateUtils.isSameDay(date, AppDateUtils.today()) ? 4520 : 0,
      exerciseMinutes:
          AppDateUtils.isSameDay(date, AppDateUtils.today()) ? 15 : 0,
      sleepHours: 7.5,
    );
    _logs[key] = seeded;
    return seeded;
  }

  double dailyProgress(DateTime date) {
    final log = logForDate(date);
    final calRatio = dailyCalorieTarget > 0
        ? (log.consumedCalories / dailyCalorieTarget).clamp(0.0, 1.0)
        : 0.0;
    final waterRatio = dailyWaterTarget > 0
        ? (log.waterGlasses / dailyWaterTarget).clamp(0.0, 1.0)
        : 0.0;
    final exRatio = dailyExerciseTarget > 0
        ? (log.exerciseMinutes / dailyExerciseTarget).clamp(0.0, 1.0)
        : 0.0;
    final stepRatio = dailyStepsTarget > 0
        ? (log.steps / dailyStepsTarget).clamp(0.0, 1.0)
        : 0.0;
    return ((calRatio + waterRatio + exRatio + stepRatio) / 4).clamp(0.0, 1.0);
  }

  List<WorkoutHistoryEntry> get allWorkoutHistory {
    final all = <WorkoutHistoryEntry>[];
    for (final log in _logs.values) {
      all.addAll(log.workoutHistory);
    }
    all.sort((a, b) => b.completedAtIso.compareTo(a.completedAtIso));
    return all;
  }

  List<({String label, double hours})> get recentSleepSummary {
    final today = AppDateUtils.today();
    return List.generate(4, (i) {
      final date = today.subtract(Duration(days: i));
      final key = AppDateUtils.toKey(date);
      final log = _logs[key];
      final hours = log?.sleepHours ?? 7.5;
      final label = switch (i) {
        0 => 'Hari ini',
        1 => 'Kemarin',
        _ => AppDateUtils.formatDayMonth(date),
      };
      return (label: label, hours: hours);
    });
  }

  List<({String label, double value})> get weeklyProgressPoints {
    final today = AppDateUtils.today();
    return List.generate(7, (i) {
      final date = today.subtract(Duration(days: 6 - i));
      return (
        label: AppDateUtils.shortDayName(date),
        value: dailyProgress(date),
      );
    });
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      final savedEmail = prefs.getString('registered_email');
      if (savedEmail != null && savedEmail.isNotEmpty) {
        email = savedEmail;
      }

      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        name = data['name'] as String? ?? name;
        email = data['email'] as String? ?? email;
        avatarPreset = data['avatarPreset'] as String? ?? avatarPreset;
        avatarData = data['avatarData'] as String? ?? avatarData;
        age = (data['age'] as num?)?.toInt() ?? age;
        gender = data['gender'] as String? ?? gender;
        height = (data['height'] as num?)?.toDouble() ?? height;
        weight = (data['weight'] as num?)?.toDouble() ?? weight;
        targetWeight =
            (data['targetWeight'] as num?)?.toDouble() ?? targetWeight;
        activityLevel = data['activityLevel'] as String? ?? activityLevel;

        final rawGoals = data['healthGoals'] as List<dynamic>?;
        if (rawGoals != null && rawGoals.isNotEmpty) {
          healthGoals = rawGoals
              .map((g) => HealthGoal.fromLabel(g as String))
              .toSet()
              .toList();
        } else if (data['healthGoal'] is String) {
          healthGoals = [HealthGoal.fromLabel(data['healthGoal'] as String)];
        }

        goalDuration = data['goalDuration'] as String? ?? goalDuration;
        notifications = data['notifications'] as bool? ?? notifications;
        waterReminder = data['waterReminder'] as bool? ?? waterReminder;
        exerciseReminder =
            data['exerciseReminder'] as bool? ?? exerciseReminder;
        sleepReminder = data['sleepReminder'] as bool? ?? sleepReminder;
        isDarkMode = data['darkMode'] as bool? ?? isDarkMode;
        AppColors.isDark = isDarkMode;

        bedtimeHour = (data['bedtimeHour'] as num?)?.toInt() ?? bedtimeHour;
        bedtimeMinute =
            (data['bedtimeMinute'] as num?)?.toInt() ?? bedtimeMinute;
        wakeHour = (data['wakeHour'] as num?)?.toInt() ?? wakeHour;
        wakeMinute = (data['wakeMinute'] as num?)?.toInt() ?? wakeMinute;

        final logsJson = data['logs'] as Map<String, dynamic>? ?? {};
        _logs.clear();
        for (final entry in logsJson.entries) {
          _logs[entry.key] = DailyHealthLog.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }

        final favJson = data['favoriteCatalog'] as List<dynamic>?;
        _favoriteCatalog.clear();
        if (favJson != null) {
          for (final item in favJson) {
            _favoriteCatalog.add(
              MealItem.fromJson(item as Map<String, dynamic>).copyWith(
                isFavorite: true,
              ),
            );
          }
        } else {
          // Backwards compatibility: backfill favoriteCatalog from saved logs
          for (final log in _logs.values) {
            for (final meal in log.meals) {
              if (meal.isFavorite && !isFavoriteKey(meal.favoriteKey)) {
                _favoriteCatalog.add(meal.copyWith(isFavorite: true));
              }
            }
          }
        }

        final savedChat = data['chatMessages'] as List<dynamic>?;
        if (savedChat != null && savedChat.isNotEmpty) {
          chatMessages
            ..clear()
            ..addAll(savedChat.map((e) => e.toString()));
        }
      }

_syncScheduleWithProgress(AppDateUtils.today());
       if (_permissionGranted) {
         initPedometer();
       } else {
         // Check permission asynchronously
         checkPermission().then((_) {
           if (_permissionGranted) {
             initPedometer();
           }
         });
       }
    } catch (_) {
      _errorMessage = 'Gagal memuat data tersimpan.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = {
        'name': name,
        'email': email,
        'avatarPreset': avatarPreset,
        'avatarData': avatarData,
        'age': age,
        'gender': gender,
        'height': height,
        'weight': weight,
        'targetWeight': targetWeight,
        'activityLevel': activityLevel,
        'healthGoals': healthGoals.map((g) => g.label).toList(),
        'goalDuration': goalDuration,
        'notifications': notifications,
        'waterReminder': waterReminder,
        'exerciseReminder': exerciseReminder,
        'sleepReminder': sleepReminder,
        'darkMode': isDarkMode,
        'bedtimeHour': bedtimeHour,
        'bedtimeMinute': bedtimeMinute,
        'wakeHour': wakeHour,
        'wakeMinute': wakeMinute,
        'logs': _logs,
        'favoriteCatalog': _favoriteCatalog,
        'chatMessages': chatMessages,
      };
      await prefs.setString(_storageKey, jsonEncode(payload));
    } catch (e) {
      _errorMessage = 'Gagal menyimpan data.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Macros breakdown for total consumed
  ({int protein, int carbs, int fat}) get consumedMacros {
    final today = todayLog;
    int p = 0, c = 0, f = 0;
    for (final m in today.meals.where((m) => m.isConsumed)) {
      final matches = HealthRecommendations.mealCatalog.where((r) => r.name == m.name);
      if (matches.isNotEmpty) {
        final rec = matches.first;
        p += rec.proteinGrams;
        c += rec.carbsGrams;
        f += rec.fatGrams;
      } else {
        // Fallback estimate based on calories (20% P, 50% C, 30% F)
        p += (m.calories * 0.20 / 4).round();
        c += (m.calories * 0.50 / 4).round();
        f += (m.calories * 0.30 / 9).round();
      }
    }
    return (protein: p, carbs: c, fat: f);
  }

  Map<String, dynamic> exportHealthData() {
    return {
      'profile': {
        'name': name,
        'email': email,
        'avatarData': avatarData,
        'avatarPreset': avatarPreset,
        'age': age,
        'gender': gender,
        'height': height,
        'weight': weight,
        'targetWeight': targetWeight,
        'activityLevel': activityLevel,
        'healthGoals': healthGoals.map((g) => g.label).toList(),
        'goalDuration': goalDuration,
        'preferences': {
          'notifications': notifications,
          'waterReminder': waterReminder,
          'exerciseReminder': exerciseReminder,
          'sleepReminder': sleepReminder,
          'darkMode': isDarkMode,
        },
        'sleepSchedule': {
          'bedtimeHour': bedtimeHour,
          'bedtimeMinute': bedtimeMinute,
          'wakeHour': wakeHour,
          'wakeMinute': wakeMinute,
        },
      },
      'dailyLogs': _logs.values.map((log) {
        return {
          'date': log.dateKey,
          'meals': log.meals.map((meal) => {
            'favoriteKey': meal.favoriteKey,
            'isFavorite': meal.isFavorite,
            'name': meal.name,
            'calories': meal.calories,
            'isConsumed': meal.isConsumed,
          }).toList(),
          'schedules': log.schedules.map((schedule) {
            return {
              'id': schedule.id,
              'title': schedule.title,
              'isCompleted': schedule.isCompleted,
              'isManualOverride': schedule.isManualOverride,
              'reminderEnabled': schedule.reminderEnabled,
            };
          }).toList(),
          'progress': {
            'calories': log.consumedCalories,
            'water': log.waterGlasses,
            'steps': log.steps,
            'exerciseMinutes': log.exerciseMinutes,
            'sleepHours': log.sleepHours,
            'overallProgress': dailyProgress(DateTime.parse(log.dateKey)),
          },
        };
      }).toList(),
      'weeklyStats': {
        'totalSteps': _logs.values.fold(0, (sum, log) => sum + log.steps),
        'totalMinutesExercise': _logs.values.fold(0, (sum, log) => sum + log.exerciseMinutes),
        'totalSleepHours': _logs.values.fold(0.0, (sum, log) => sum + log.sleepHours),
        'totalWaterGlasses': _logs.values.fold(0, (sum, log) => sum + log.waterGlasses),
      },
    };
  }

  String exportHealthDataJson() {
    return jsonEncode(exportHealthData());
  }

  bool _sameGoals(List<HealthGoal> a, List<HealthGoal> b) {
    if (a.length != b.length) return false;
    return a.toSet().containsAll(b);
  }

  void updateProfile({
    String? name,
    String? email,
    String? avatarPreset,
    String? avatarData,
    int? age,
    String? gender,
    double? height,
    double? weight,
    double? targetWeight,
    String? activityLevel,
    HealthGoal? healthGoal,
    List<HealthGoal>? healthGoals,
    String? goalDuration,
  }) {
    final nextGoals = healthGoals != null && healthGoals.isNotEmpty
        ? healthGoals.toSet().toList()
        : (healthGoal != null ? [healthGoal] : this.healthGoals);

    final goalsChanged = !_sameGoals(this.healthGoals, nextGoals);
    final weightChanged = weight != null && weight != this.weight;
    final heightChanged = height != null && height != this.height;
    final activityChanged = activityLevel != null && activityLevel != this.activityLevel;

    this.name = name ?? this.name;
    this.email = email ?? this.email;
    this.avatarPreset = avatarPreset ?? this.avatarPreset;
    this.avatarData = avatarData ?? this.avatarData;
    this.age = age ?? this.age;
    this.gender = gender ?? this.gender;
    this.height = height ?? this.height;
    this.weight = weight ?? this.weight;
    this.targetWeight = targetWeight ?? this.targetWeight;
    this.activityLevel = activityLevel ?? this.activityLevel;
    this.healthGoals = nextGoals;
    this.goalDuration = goalDuration ?? this.goalDuration;

    if (goalsChanged || weightChanged || heightChanged || activityChanged) {
      for (final entry in _logs.entries.toList()) {
        final parts = entry.key.split('-');
        if (parts.length != 3) continue;
        final d = DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
        final existing = entry.value;
        final freshMeals = HealthRecommendations.generateMealsForDate(
          d,
          this.healthGoals,
        ).map((m) {
          if (isFavoriteKey(m.favoriteKey)) {
            return m.copyWith(isFavorite: true);
          }
          return m;
        }).toList();
        final customSchedules =
            existing.schedules.where((s) => s.isCustom).toList();
        final freshSchedules = HealthRecommendations.generateScheduleForDate(
          d,
          this.healthGoals,
          dailyWaterTarget,
        );
        _logs[entry.key] = existing.copyWith(
          meals: freshMeals,
          schedules: [...freshSchedules, ...customSchedules],
        );
        _syncScheduleWithProgress(d);
      }
    }

    notifyListeners();
    _save();
  }

  // --- Meal actions ---
  void addMeal(DateTime date, MealItem meal) {
    final log = logForDate(date);
    final normalized = isFavoriteKey(meal.favoriteKey)
        ? meal.copyWith(isFavorite: true)
        : meal;
    _logs[log.dateKey] = log.copyWith(meals: [...log.meals, normalized]);
    if (normalized.isFavorite && !isFavoriteKey(normalized.favoriteKey)) {
      _favoriteCatalog.add(normalized);
    }
    _syncScheduleWithProgress(date);
    notifyListeners();
    _save();
  }

  void replaceMealWithRecommendation(
    DateTime date,
    MealItem existingMeal,
    MealRecommendation recommendation,
  ) {
    final log = logForDate(date);
    final base = recommendation.toMealItem(log.dateKey);
    final replacement = base.copyWith(
      id: existingMeal.id,
      isConsumed: existingMeal.isConsumed,
      isFavorite: isFavoriteKey(base.favoriteKey),
    );
    final updatedMeals = log.meals
        .map((m) => m.id == existingMeal.id ? replacement : m)
        .toList();
    _logs[log.dateKey] = log.copyWith(meals: updatedMeals);
    _syncScheduleWithProgress(date);
    notifyListeners();
    _save();
  }

  void updateMeal(DateTime date, MealItem updated) {
    final log = logForDate(date);
    final updatedMeals =
        log.meals.map((m) => m.id == updated.id ? updated : m).toList();
    _logs[log.dateKey] = log.copyWith(meals: updatedMeals);
    if (updated.isFavorite) {
      _upsertFavoriteCatalog(updated);
    }
    _syncScheduleWithProgress(date);
    notifyListeners();
    _save();
  }

  void deleteMeal(DateTime date, String mealId) {
    final log = logForDate(date);
    final remaining = log.meals.where((m) => m.id != mealId).toList();
    _logs[log.dateKey] = log.copyWith(meals: remaining);
    _syncScheduleWithProgress(date);
    notifyListeners();
    _save();
  }

  void toggleMealConsumed(DateTime date, String mealId) {
    final log = logForDate(date);
    final updatedMeals = log.meals.map((m) {
      if (m.id == mealId) return m.copyWith(isConsumed: !m.isConsumed);
      return m;
    }).toList();
    _logs[log.dateKey] = log.copyWith(meals: updatedMeals);
    _syncScheduleWithProgress(date);
    notifyListeners();
    _save();
  }

  void toggleMealFavorite(DateTime date, String mealId) {
    final log = logForDate(date);
    MealItem? target;
    for (final m in log.meals) {
      if (m.id == mealId) {
        target = m;
        break;
      }
    }
    if (target == null) return;
    final nextFav = !target.isFavorite;
    final favKey = target.favoriteKey;

    if (nextFav) {
      _upsertFavoriteCatalog(target.copyWith(isFavorite: true));
    } else {
      _favoriteCatalog.removeWhere((m) => m.favoriteKey == favKey);
    }

    for (final entry in _logs.entries.toList()) {
      final updatedMeals = entry.value.meals.map((m) {
        if (m.favoriteKey == favKey || m.id == mealId) {
          return m.copyWith(isFavorite: nextFav);
        }
        return m;
      }).toList();
      _logs[entry.key] = entry.value.copyWith(meals: updatedMeals);
    }

    notifyListeners();
    _save();
  }

  void removeFavoriteFromCatalog(MealItem meal) {
    final favKey = meal.favoriteKey;
    _favoriteCatalog.removeWhere((m) => m.favoriteKey == favKey);
    for (final entry in _logs.entries.toList()) {
      final updatedMeals = entry.value.meals.map((m) {
        if (m.favoriteKey == favKey) {
          return m.copyWith(isFavorite: false);
        }
        return m;
      }).toList();
      _logs[entry.key] = entry.value.copyWith(meals: updatedMeals);
    }
    notifyListeners();
    _save();
  }

  void _upsertFavoriteCatalog(MealItem meal) {
    final idx =
        _favoriteCatalog.indexWhere((m) => m.favoriteKey == meal.favoriteKey);
    final clean = meal.copyWith(isFavorite: true, isConsumed: false);
    if (idx >= 0) {
      _favoriteCatalog[idx] = clean;
    } else {
      _favoriteCatalog.add(clean);
    }
  }

  // --- Water & Steps actions ---
  void addWaterGlass(DateTime date) {
    final log = logForDate(date);
    if (log.waterGlasses >= dailyWaterTarget + 4) return;
    final now = TimeOfDay.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}';
    _logs[log.dateKey] = log.copyWith(
      waterGlasses: log.waterGlasses + 1,
      waterHistory: [...log.waterHistory, timeStr],
    );
    showNotification('Hidrasi!', 'Satu gelas air tercatat. Semangat!');
    _syncScheduleWithProgress(date);
    notifyListeners();
    _save();
  }

  void removeWaterGlass(DateTime date) {
    final log = logForDate(date);
    if (log.waterGlasses <= 0) return;
    final nextHistory = [...log.waterHistory];
    if (nextHistory.isNotEmpty) nextHistory.removeLast();
    _logs[log.dateKey] = log.copyWith(
      waterGlasses: log.waterGlasses - 1,
      waterHistory: nextHistory,
    );
    _syncScheduleWithProgress(date);
    notifyListeners();
    _save();
  }

  void addSteps(DateTime date, int delta) {
    final log = logForDate(date);
    final nextSteps = (log.steps + delta).clamp(0, 50000);
    _logs[log.dateKey] = log.copyWith(steps: nextSteps);
    notifyListeners();
    _save();
  }

  // --- Workout actions ---
  void completeWorkout(
    DateTime date,
    WorkoutItem workout, {
    int? elapsedSeconds,
  }) {
    final log = logForDate(date);
    final ids = {...log.completedWorkoutIds, workout.id}.toList();
    final recordedElapsed = elapsedSeconds ?? (workout.durationMinutes * 60);
    final entry = WorkoutHistoryEntry(
      id: 'wh_${DateTime.now().millisecondsSinceEpoch}',
      workoutId: workout.id,
      title: workout.title,
      category: workout.category,
      durationMinutes: workout.durationMinutes,
      elapsedSeconds: recordedElapsed,
      caloriesBurned: workout.estimatedCalories,
      completedAtIso: DateTime.now().toIso8601String(),
      dateKey: log.dateKey,
    );
    _logs[log.dateKey] = log.copyWith(
      exerciseMinutes: log.exerciseMinutes + workout.durationMinutes,
      burnedCalories: log.burnedCalories + workout.estimatedCalories,
      steps:
          log.steps + (workout.category == WorkoutCategory.running ? 1800 : 400),
      completedWorkoutIds: ids,
      workoutHistory: [entry, ...log.workoutHistory],
    );
    _syncScheduleWithProgress(date);
    notifyListeners();
    _save();
  }

  // --- Schedule actions ---
  void toggleScheduleItem(DateTime date, String scheduleId) {
    final log = logForDate(date);
    final updated = log.schedules.map((s) {
      if (s.id == scheduleId) {
        return s.copyWith(
          isCompleted: !s.isCompleted,
          isManualOverride: true,
        );
      }
      return s;
    }).toList();
    _logs[log.dateKey] = log.copyWith(schedules: updated);
    notifyListeners();
    _save();
  }

  void addScheduleItem(DateTime date, ScheduleItem item) {
    final log = logForDate(date);
    _logs[log.dateKey] = log.copyWith(schedules: [...log.schedules, item]);
    notifyListeners();
    _save();
  }

  void updateScheduleItem(DateTime date, ScheduleItem updated) {
    final log = logForDate(date);
    final next =
        log.schedules.map((s) => s.id == updated.id ? updated : s).toList();
    _logs[log.dateKey] = log.copyWith(schedules: next);
    notifyListeners();
    _save();
  }

  void toggleScheduleReminder(DateTime date, String scheduleId) {
    final log = logForDate(date);
    final next = log.schedules.map((s) {
      if (s.id == scheduleId) {
        return s.copyWith(reminderEnabled: !s.reminderEnabled);
      }
      return s;
    }).toList();
    _logs[log.dateKey] = log.copyWith(schedules: next);
    notifyListeners();
    _save();
  }

  void deleteScheduleItem(DateTime date, String scheduleId) {
    final log = logForDate(date);
    _logs[log.dateKey] = log.copyWith(
      schedules: log.schedules.where((s) => s.id != scheduleId).toList(),
    );
    notifyListeners();
    _save();
  }

  void _syncScheduleWithProgress(DateTime date) {
    final key = AppDateUtils.toKey(date);
    final log = _logs[key];
    if (log == null) return;

    final updated = log.schedules.map((s) {
      if (s.isManualOverride) return s;
      if (s.id.endsWith('_meal')) {
        final consumedCount = log.meals.where((m) => m.isConsumed).length;
        return s.copyWith(isCompleted: consumedCount >= 3);
      }
      if (s.id.endsWith('_water')) {
        return s.copyWith(isCompleted: log.waterGlasses >= dailyWaterTarget);
      }
      if (s.id.endsWith('_workout')) {
        return s.copyWith(
          isCompleted: log.exerciseMinutes >= dailyExerciseTarget,
        );
      }
      if (s.id.endsWith('_sleep')) {
        return s.copyWith(isCompleted: log.sleepHours >= 7.0);
      }
      return s;
    }).toList();

    _logs[key] = log.copyWith(schedules: updated);
  }

  // --- Sleep & Preferences ---
  void updateSleepSchedule({
    required TimeOfDay bedtime,
    required TimeOfDay wake,
  }) {
    bedtimeHour = bedtime.hour;
    bedtimeMinute = bedtime.minute;
    wakeHour = wake.hour;
    wakeMinute = wake.minute;

    int diffMinutes =
        (wakeHour * 60 + wakeMinute) - (bedtimeHour * 60 + bedtimeMinute);
    if (diffMinutes <= 0) diffMinutes += 24 * 60;
    final hours = double.parse((diffMinutes / 60).toStringAsFixed(1));

    final today = AppDateUtils.today();
    final log = logForDate(today);
    _logs[log.dateKey] = log.copyWith(sleepHours: hours);
    _syncScheduleWithProgress(today);
    notifyListeners();
    _save();
  }

  void setNotificationPrefs({
    bool? notifications,
    bool? waterReminder,
    bool? exerciseReminder,
    bool? sleepReminder,
  }) {
    this.notifications = notifications ?? this.notifications;
    this.waterReminder = waterReminder ?? this.waterReminder;
    this.exerciseReminder = exerciseReminder ?? this.exerciseReminder;
    this.sleepReminder = sleepReminder ?? this.sleepReminder;
    notifyListeners();
    _save();
  }

  Future<void> addChatMessage(String userMessage) async {
    chatMessages.add(userMessage);
    notifyListeners();

    // AI simulation or external API call integration
    String aiReply = await _fetchAiReplyFromApi(userMessage);
    chatMessages.add(aiReply);
    notifyListeners();
    _save();
  }

  Future<String> _fetchAiReplyFromApi(String message) async {
    try {
      // Endpoint fallback to smart local rules if no network/key
      return _buildAiReply(message);
    } catch (_) {
      return _buildAiReply(message);
    }
  }

  void clearChat() {
    chatMessages
      ..clear()
      ..add(
        'Hai! Aku VYRA. Ada yang ingin kamu tanyakan tentang pola hidup sehat hari ini?',
      );
    notifyListeners();
    _save();
  }

  String _buildAiReply(String message) {
    final text = message.toLowerCase();
    final log = todayLog;
    final firstName = name.split(' ').first;

    if (text.contains('makan') ||
        text.contains('kalori') ||
        text.contains('menu')) {
      return 'Hai $firstName, untuk target "$healthGoalsSummary", kebutuhan kalorimu sekitar '
          '${AppDateUtils.formatNumber(dailyCalorieTarget)} kkal/hari. '
          'Hari ini kamu sudah mengonsumsi ${AppDateUtils.formatNumber(log.consumedCalories)} kkal.';
    }
    if (text.contains('air') || text.contains('minum')) {
      return 'Hidrasi hari ini: ${log.waterGlasses}/$dailyWaterTarget gelas. '
          'Minum secara berkala membantu metabolisme dan konsentrasi!';
    }
    if (text.contains('olahraga') || text.contains('latihan')) {
      return 'Target olahragamu hari ini $dailyExerciseTarget menit (tercapai ${log.exerciseMinutes} menit). '
          'Kamu bisa pilih latihan sesuai kategori di tab Olahraga.';
    }
    if (text.contains('tidur')) {
      return 'Jadwal tidurmu tercatat ${bedtimeHour.toString().padLeft(2, '0')}.${bedtimeMinute.toString().padLeft(2, '0')} '
          'hingga ${wakeHour.toString().padLeft(2, '0')}.${wakeMinute.toString().padLeft(2, '0')} '
          '(${log.sleepHours.toStringAsFixed(1)} jam). Usahakan konsisten setiap hari ya!';
    }
    return 'Halo $firstName! Aku memantau progresmu untuk target "$healthGoalsSummary". '
        'Tanyakan tentang menu makan, kalori, air minum, olahraga, atau tidur kapan saja.';
  }
}

class HealthScope extends InheritedNotifier<HealthState> {
  const HealthScope({
    super.key,
    required HealthState state,
    required super.child,
  }) : super(notifier: state);

  static HealthState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<HealthScope>();
    assert(scope != null, 'HealthScope not found in widget tree');
    return scope!.notifier!;
  }
}
