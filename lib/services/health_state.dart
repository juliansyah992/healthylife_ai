import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/health_models.dart';
import '../utils/date_utils.dart';
import 'health_recommendations.dart';
import 'ai_chat_service.dart';
import 'firestore_health_service.dart';
import 'notification_service.dart';

class HealthState extends ChangeNotifier {
  static const String _storageKey = 'healthylife_state_v1';

  StreamSubscription<User?>? _authSub;
  String? _lastSyncedUid;
  Future<void>? _syncFuture;

  String _storageKeyForUid(String? uid) {
    if (uid != null && uid.isNotEmpty) {
      return '${_storageKey}_$uid';
    }
    return _storageKey;
  }

  String get _activeStorageKey {
    if (Firebase.apps.isNotEmpty) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        return '${_storageKey}_$uid';
      }
    }
    return _storageKey;
  }

  void initAuthListener() {
    if (!Firebase.apps.isNotEmpty || _authSub != null) return;
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        _lastSyncedUid = null;
        return;
      }
      if (_lastSyncedUid == user.uid || _isSyncing) {
        return;
      }
      debugPrint('[Auth] authStateChanges memancarkan uid=${user.uid}');
      syncFromFirestore(uid: user.uid, fallbackEmail: user.email);
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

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
  String name = '';
  String email = '';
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
  bool mealReminder = true;
  int exerciseReminderHour = 17;
  int exerciseReminderMinute = 0;
  bool isDarkMode = false;

  void toggleDarkMode(bool value) {
    isDarkMode = value;
    AppColors.isDark = value;
    _syncPreferencesToFirestore();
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

  Future<void> initNotifications() async {
    await NotificationService.initialize();
    await NotificationService.requestPermissions();
  }

  Future<void> showNotification(String title, String body) async {
    if (!notifications) return;
    await NotificationService.showNotification(title: title, body: body);
  }

  void _syncScheduledNotifications() {
    NotificationService.syncAllReminders(
      notificationsEnabled: notifications,
      waterReminder: waterReminder,
      exerciseReminder: exerciseReminder,
      sleepReminder: sleepReminder,
      mealReminder: mealReminder,
      dailyWaterTarget: dailyWaterTarget,
      dailyExerciseTarget: dailyExerciseTarget,
      exerciseHour: exerciseReminderHour,
      exerciseMinute: exerciseReminderMinute,
      bedtimeHour: bedtimeHour,
      bedtimeMinute: bedtimeMinute,
      wakeHour: wakeHour,
      wakeMinute: wakeMinute,
    );

    if (notifications) {
      final today = AppDateUtils.today();
      final todayLog = logForDate(today);
      for (final item in todayLog.schedules) {
        NotificationService.scheduleActivityReminder(
          date: today,
          dateKey: todayLog.dateKey,
          item: item,
        );
      }
    }
  }

  Stream<StepCount>? _stepCountStream;
  Stream<PedestrianStatus>? _pedestrianStatusStream;
  int _lastSensorSteps = -1;
  String _pedestrianStatus = 'unknown';

  String get pedestrianStatus => _pedestrianStatus;

  void initPedometer() {
    if (kIsWeb || !_permissionGranted) return;
    try {
      _stepCountStream = Pedometer.stepCountStream;
      _stepCountStream?.listen(_onStepCount).onError(_onStepCountError);

      _pedestrianStatusStream = Pedometer.pedestrianStatusStream;
      _pedestrianStatusStream
          ?.listen(_onPedestrianStatusChanged)
          .onError(_onPedestrianStatusError);
    } catch (e) {
      debugPrint('[Pedometer] Tidak didukung di perangkat ini: $e');
    }
  }

  void _onStepCount(StepCount event) {
    if (_lastSensorSteps < 0) {
      _lastSensorSteps = event.steps;
      return;
    }

    int delta = event.steps - _lastSensorSteps;
    if (delta < 0) {
      // Sensor reset after device reboot
      delta = event.steps;
    }
    _lastSensorSteps = event.steps;
    if (delta <= 0) return;

    final today = AppDateUtils.today();
    final log = logForDate(today);
    final nextSteps = (log.steps + delta).clamp(0, 100000);
    _logs[log.dateKey] = log.copyWith(steps: nextSteps);
    _syncDailyLogToFirestore(today);
    notifyListeners();
    _save();
  }

  void _onStepCountError(error) {
    debugPrint('[Pedometer] Step count error: $error');
  }

  void _onPedestrianStatusChanged(PedestrianStatus event) {
    _pedestrianStatus = event.status;
    notifyListeners();
  }

  void _onPedestrianStatusError(error) {
    debugPrint('[Pedometer] Status error: $error');
  }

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

    final isToday = AppDateUtils.isSameDay(date, AppDateUtils.today());
    final seeded = DailyHealthLog(
      dateKey: key,
      meals: seededMeals,
      schedules: HealthRecommendations.generateScheduleForDate(
        date,
        healthGoals,
        dailyWaterTarget,
      ),
      waterGlasses: isToday ? 0 : 0,
      waterHistory: isToday ? [] : [],
      steps: isToday ? 0 : 0,
      exerciseMinutes: isToday ? 0 : 0,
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
      final currentUid = Firebase.apps.isNotEmpty
          ? FirebaseAuth.instance.currentUser?.uid
          : null;
      final raw = currentUid != null && currentUid.isNotEmpty
          ? prefs.getString(_storageKeyForUid(currentUid))
          : prefs.getString(_storageKey);
      final savedEmail = prefs.getString('registered_email');
      if (savedEmail != null && savedEmail.isNotEmpty) {
        email = savedEmail;
      }

      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        name = data['name'] as String? ?? name;
        email = data['email'] as String? ?? email;
        avatarPreset = data['avatarPreset'] as String? ?? avatarPreset;
        avatarData = data['photoBase64'] as String? ??
            data['avatarData'] as String? ??
            avatarData;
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
        mealReminder = data['mealReminder'] as bool? ?? mealReminder;
        exerciseReminderHour =
            (data['exerciseReminderHour'] as num?)?.toInt() ??
                exerciseReminderHour;
        exerciseReminderMinute =
            (data['exerciseReminderMinute'] as num?)?.toInt() ??
                exerciseReminderMinute;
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
      _syncScheduledNotifications();
      initAuthListener();
      if (currentUid != null && _lastSyncedUid != currentUid) {
        await syncFromFirestore(uid: currentUid);
      }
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
        'photoBase64': avatarData,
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
        'mealReminder': mealReminder,
        'exerciseReminderHour': exerciseReminderHour,
        'exerciseReminderMinute': exerciseReminderMinute,
        'darkMode': isDarkMode,
        'bedtimeHour': bedtimeHour,
        'bedtimeMinute': bedtimeMinute,
        'wakeHour': wakeHour,
        'wakeMinute': wakeMinute,
        'logs': _logs,
        'favoriteCatalog': _favoriteCatalog,
        'chatMessages': chatMessages,
      };
      await prefs.setString(_activeStorageKey, jsonEncode(payload));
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
          'mealReminder': mealReminder,
          'exerciseReminderHour': exerciseReminderHour,
          'exerciseReminderMinute': exerciseReminderMinute,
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
    return const JsonEncoder.withIndent('  ').convert(exportHealthData());
  }

  String _csvCell(Object? value) {
    final text = (value ?? '').toString().replaceAll('"', '""');
    return '"$text"';
  }

  String exportHealthReportCsv() {
    final buf = StringBuffer();
    buf.writeln('LAPORAN KESEHATAN VYRA');
    buf.writeln('Nama,${_csvCell(name.isEmpty ? "Pengguna VYRA" : name)}');
    buf.writeln('Email,${_csvCell(email)}');
    buf.writeln('Usia,$age tahun');
    buf.writeln('Gender,${_csvCell(gender)}');
    buf.writeln('Tinggi,${height.toStringAsFixed(0)} cm');
    buf.writeln('Berat,${weight.toStringAsFixed(1)} kg');
    buf.writeln('Target Berat,${targetWeight.toStringAsFixed(1)} kg');
    buf.writeln('BMI,${bmi.toStringAsFixed(1)} ($bmiCategory)');
    buf.writeln('Target Harian,"Kalori $dailyCalorieTarget kkal | Air $dailyWaterTarget gelas | Olahraga $dailyExerciseTarget menit"');
    buf.writeln();
    buf.writeln('Tanggal,Kalori Masuk (kkal),Air Minum (gelas),Langkah Kaki,Olahraga (menit),Tidur (jam),Progres (%)');

    final sortedKeys = _logs.keys.toList()..sort();
    for (final key in sortedKeys) {
      final log = _logs[key]!;
      final progressPct =
          (dailyProgress(DateTime.parse(log.dateKey)) * 100).round();
      buf.writeln(
        '${log.dateKey},${log.consumedCalories},${log.waterGlasses},${log.steps},${log.exerciseMinutes},${log.sleepHours.toStringAsFixed(1)},$progressPct',
      );
    }
    return buf.toString();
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

    final profileChanged = (name != null && name != this.name) ||
        (email != null && email != this.email) ||
        (avatarPreset != null && avatarPreset != this.avatarPreset) ||
        (avatarData != null && avatarData != this.avatarData) ||
        (age != null && age != this.age) ||
        (gender != null && gender != this.gender) ||
        (targetWeight != null && targetWeight != this.targetWeight) ||
        (goalDuration != null && goalDuration != this.goalDuration) ||
        goalsChanged ||
        weightChanged ||
        heightChanged ||
        activityChanged;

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

    if (name != null || avatarData != null || avatarPreset != null) {
      debugPrint(
        '[Profile] Update lokal: name="${this.name}", avatarBase64=${this.avatarData.length} chars',
      );
    }

    if (name != null &&
        name.trim().isNotEmpty &&
        Firebase.apps.isNotEmpty &&
        FirebaseAuth.instance.currentUser != null) {
      FirebaseAuth.instance.currentUser!
          .updateDisplayName(name.trim())
          .catchError((_) {});
    }

    if (profileChanged) {
      _syncProfileToFirestore();
    }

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

  bool _isSyncing = false;
  Future<void> syncFromFirestore({String? uid, String? fallbackEmail}) {
    if (_syncFuture != null) return _syncFuture!;
    _syncFuture = _runSyncFromFirestore(
      uid: uid,
      fallbackEmail: fallbackEmail,
    ).whenComplete(() => _syncFuture = null);
    return _syncFuture!;
  }

  Future<void> _runSyncFromFirestore({String? uid, String? fallbackEmail}) async {
    if (_isSyncing) return;
    final targetUid = uid ??
        (Firebase.apps.isNotEmpty
            ? FirebaseAuth.instance.currentUser?.uid
            : null);
    if (targetUid == null || targetUid.isEmpty) return;

    _isSyncing = true;
    var remoteFetchSucceeded = false;

    try {
      // 1. Tampilkan dulu profil lokal per UID + FirebaseAuth displayName agar UI tidak kosong / tidak pakai nama default
      try {
        final prefs = await SharedPreferences.getInstance();
        final localRaw = prefs.getString(_storageKeyForUid(targetUid));
        if (localRaw != null && localRaw.isNotEmpty) {
          final localData = jsonDecode(localRaw) as Map<String, dynamic>;
          final localName = (localData['name'] as String?)?.trim() ?? '';
          if (localName.isNotEmpty && localName != 'Bunga Lestari') {
            name = localName;
          }
          final localEmail = (localData['email'] as String?)?.trim() ?? '';
          if (localEmail.isNotEmpty && localEmail != 'bunga@healthylife.ai') {
            email = localEmail;
          }
          avatarPreset = localData['avatarPreset'] as String? ?? avatarPreset;
          final localPhoto = localData['photoBase64'] as String? ??
              localData['avatarData'] as String? ??
              '';
          if (localPhoto.isNotEmpty) {
            avatarData = localPhoto;
          }
          age = (localData['age'] as num?)?.toInt() ?? age;
          gender = localData['gender'] as String? ?? gender;
          height = (localData['height'] as num?)?.toDouble() ?? height;
          weight = (localData['weight'] as num?)?.toDouble() ?? weight;
          targetWeight =
              (localData['targetWeight'] as num?)?.toDouble() ?? targetWeight;
          activityLevel =
              localData['activityLevel'] as String? ?? activityLevel;
          goalDuration = localData['goalDuration'] as String? ?? goalDuration;
          final localLogs = localData['logs'] as Map<String, dynamic>?;
          if (localLogs != null && localLogs.isNotEmpty) {
            _logs.clear();
            for (final entry in localLogs.entries) {
              if (entry.value is Map<String, dynamic>) {
                _logs[entry.key] = DailyHealthLog.fromJson(
                  entry.value as Map<String, dynamic>,
                );
              }
            }
          }
          final localFavs = localData['favoriteCatalog'] as List<dynamic>?;
          if (localFavs != null) {
            _favoriteCatalog
              ..clear()
              ..addAll(
                localFavs
                    .whereType<Map<String, dynamic>>()
                    .map((m) => MealItem.fromJson(m).copyWith(isFavorite: true)),
              );
          }
          debugPrint(
            '[Profile] Cache lokal dimuat ($targetUid): name="$name", logs=${_logs.length} hari, photoBase64=${avatarData.length} chars',
          );
        }
      } catch (_) {}

      if (Firebase.apps.isNotEmpty) {
        final user = FirebaseAuth.instance.currentUser;
        final authName = user?.displayName?.trim() ?? '';
        final authEmail = user?.email?.trim() ?? '';
        if (name.isEmpty && authName.isNotEmpty) name = authName;
        if (email.isEmpty && authEmail.isNotEmpty) email = authEmail;
      }
      if (email.isEmpty && fallbackEmail != null && fallbackEmail.isNotEmpty) {
        email = fallbackEmail;
      }
      notifyListeners();

      // 2. Ambil data terbaru dari Firestore (dengan retry & snapshot fallback)
      Map<String, dynamic>? data;
      try {
        data = await FirestoreHealthService.getHealthProfile(targetUid);
        remoteFetchSucceeded = true;
      } catch (e) {
        debugPrint(
          '[Profile] Firestore sementara tidak tersedia ($e), mempertahankan profil lokal.',
        );
        return;
      }

      if (data == null) {
        _lastSyncedUid = targetUid;
        notifyListeners();
        await _save();
        return;
      }

      final remoteName = (data['name'] as String?)?.trim() ?? '';
      final remoteEmail = (data['email'] as String?)?.trim() ?? '';
      final authName = Firebase.apps.isNotEmpty
          ? (FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '')
          : '';
      if (remoteName.isNotEmpty && remoteName != 'Bunga Lestari') {
        name = remoteName;
      } else if (authName.isNotEmpty) {
        name = authName;
      }
      if (remoteEmail.isNotEmpty && remoteEmail != 'bunga@healthylife.ai') {
        email = remoteEmail;
      } else if (fallbackEmail != null && fallbackEmail.isNotEmpty) {
        email = fallbackEmail;
      }

      if (data.containsKey('avatarPreset') && data['avatarPreset'] is String) {
        avatarPreset = data['avatarPreset'] as String;
      }
      final remotePhoto = (data['photoBase64'] as String?) ??
          (data['avatarData'] as String?) ??
          '';
      if (remotePhoto.isNotEmpty) {
        avatarData = remotePhoto;
      }
      age = (data['age'] as num?)?.toInt() ?? age;
      gender = data['gender'] as String? ?? gender;
      height = (data['height'] as num?)?.toDouble() ?? height;
      weight = (data['weight'] as num?)?.toDouble() ?? weight;
      targetWeight = (data['targetWeight'] as num?)?.toDouble() ?? targetWeight;
      activityLevel = data['activityLevel'] as String? ?? activityLevel;
      goalDuration = data['goalDuration'] as String? ?? goalDuration;

      final rawGoals = data['healthGoals'] as List<dynamic>?;
      if (rawGoals != null && rawGoals.isNotEmpty) {
        healthGoals = rawGoals
            .map((g) => HealthGoal.fromLabel(g as String))
            .toSet()
            .toList();
      }

      final remotePrefs = data['preferences'] as Map<String, dynamic>?;
      if (remotePrefs != null) {
        notifications = remotePrefs['notifications'] as bool? ?? notifications;
        waterReminder = remotePrefs['waterReminder'] as bool? ?? waterReminder;
        exerciseReminder =
            remotePrefs['exerciseReminder'] as bool? ?? exerciseReminder;
        sleepReminder = remotePrefs['sleepReminder'] as bool? ?? sleepReminder;
        mealReminder = remotePrefs['mealReminder'] as bool? ?? mealReminder;
        exerciseReminderHour =
            (remotePrefs['exerciseReminderHour'] as num?)?.toInt() ??
                exerciseReminderHour;
        exerciseReminderMinute =
            (remotePrefs['exerciseReminderMinute'] as num?)?.toInt() ??
                exerciseReminderMinute;
        isDarkMode = remotePrefs['darkMode'] as bool? ?? isDarkMode;
        AppColors.isDark = isDarkMode;
      }

      final remoteSleep = data['sleepSchedule'] as Map<String, dynamic>?;
      if (remoteSleep != null) {
        bedtimeHour =
            (remoteSleep['bedtimeHour'] as num?)?.toInt() ?? bedtimeHour;
        bedtimeMinute =
            (remoteSleep['bedtimeMinute'] as num?)?.toInt() ?? bedtimeMinute;
        wakeHour = (remoteSleep['wakeHour'] as num?)?.toInt() ?? wakeHour;
        wakeMinute =
            (remoteSleep['wakeMinute'] as num?)?.toInt() ?? wakeMinute;
      }

      final remoteFavs = data['favoriteCatalog'] as List<dynamic>?;
      if (remoteFavs != null) {
        _favoriteCatalog
          ..clear()
          ..addAll(
            remoteFavs
                .whereType<Map<String, dynamic>>()
                .map((m) => MealItem.fromJson(m).copyWith(isFavorite: true)),
          );
      }

      final remoteLogs = await FirestoreHealthService.getAllDailyLogs(targetUid);
      if (remoteLogs.isNotEmpty) {
        for (final entry in remoteLogs.entries) {
          _logs[entry.key] = entry.value;
        }
      }

      _lastSyncedUid = targetUid;
      debugPrint(
        '[Profile] Sync dari Firestore selesai: name="$name", email="$email", logs=${_logs.length} hari, photoBase64=${avatarData.length} chars',
      );
    } finally {
      _isSyncing = false;
      notifyListeners();
      if (remoteFetchSucceeded) {
        await _save();
      }
    }
  }

  Future<void> resetProfileForLogout() async {
    _lastSyncedUid = null;
    name = '';
    email = '';
    avatarPreset = 'initials';
    avatarData = '';
    _logs.clear();
    _favoriteCatalog.clear();
    chatMessages
      ..clear()
      ..add(
        'Hai! Aku VYRA. Ada yang ingin kamu tanyakan tentang pola hidup sehat hari ini?',
      );
    notifyListeners();
  }

  void _syncProfileToFirestore() {
    FirestoreHealthService.syncHealthProfile(
      name: name,
      email: email,
      avatarPreset: avatarPreset,
      avatarData: avatarData,
      age: age,
      gender: gender,
      height: height,
      weight: weight,
      targetWeight: targetWeight,
      activityLevel: activityLevel,
      healthGoals: healthGoals,
      goalDuration: goalDuration,
    ).catchError((e) {
      debugPrint('Error sync profile ke cloud: $e');
    });
  }

  void _syncDailyLogToFirestore(DateTime date) {
    if (!Firebase.apps.isNotEmpty || FirebaseAuth.instance.currentUser == null) {
      return;
    }
    final log = logForDate(date);
    FirestoreHealthService.saveFullDailyLog(log).catchError((e) {
      debugPrint('Error sync daily log: $e');
    });
  }

  void _syncFavoritesToFirestore() {
    if (!Firebase.apps.isNotEmpty || FirebaseAuth.instance.currentUser == null) {
      return;
    }
    FirestoreHealthService.syncUserMeta(favoriteCatalog: _favoriteCatalog)
        .catchError((e) => debugPrint('Error sync favorites: $e'));
  }

  void _syncPreferencesToFirestore() {
    if (!Firebase.apps.isNotEmpty || FirebaseAuth.instance.currentUser == null) {
      return;
    }
    FirestoreHealthService.syncUserMeta(
      preferences: {
        'notifications': notifications,
        'waterReminder': waterReminder,
        'exerciseReminder': exerciseReminder,
        'sleepReminder': sleepReminder,
        'mealReminder': mealReminder,
        'exerciseReminderHour': exerciseReminderHour,
        'exerciseReminderMinute': exerciseReminderMinute,
        'darkMode': isDarkMode,
      },
    ).catchError((e) => debugPrint('Error sync preferences: $e'));
  }

  void _syncSleepScheduleToFirestore() {
    if (!Firebase.apps.isNotEmpty || FirebaseAuth.instance.currentUser == null) {
      return;
    }
    FirestoreHealthService.syncUserMeta(
      sleepSchedule: {
        'bedtimeHour': bedtimeHour,
        'bedtimeMinute': bedtimeMinute,
        'wakeHour': wakeHour,
        'wakeMinute': wakeMinute,
      },
    ).catchError((e) => debugPrint('Error sync sleepSchedule: $e'));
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
    _syncDailyLogToFirestore(date);
    if (normalized.isFavorite) {
      _syncFavoritesToFirestore();
    }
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
    _syncDailyLogToFirestore(date);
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
      _syncFavoritesToFirestore();
    }
    _syncScheduleWithProgress(date);
    _syncDailyLogToFirestore(date);
    notifyListeners();
    _save();
  }

  void deleteMeal(DateTime date, String mealId) {
    final log = logForDate(date);
    final remaining = log.meals.where((m) => m.id != mealId).toList();
    _logs[log.dateKey] = log.copyWith(meals: remaining);
    _syncScheduleWithProgress(date);
    _syncDailyLogToFirestore(date);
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
    _syncDailyLogToFirestore(date);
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

    _syncDailyLogToFirestore(date);
    _syncFavoritesToFirestore();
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
    _syncFavoritesToFirestore();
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
    _syncDailyLogToFirestore(date);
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
    _syncDailyLogToFirestore(date);
    _syncScheduleWithProgress(date);
    notifyListeners();
    _save();
  }

  void addSteps(DateTime date, int delta) {
    final log = logForDate(date);
    final nextSteps = (log.steps + delta).clamp(0, 50000);
    _logs[log.dateKey] = log.copyWith(steps: nextSteps);
    _syncDailyLogToFirestore(date);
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
    _syncDailyLogToFirestore(date);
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
    if (notifications) {
      for (final s in updated) {
        if (s.id == scheduleId) {
          NotificationService.scheduleActivityReminder(
            date: date,
            dateKey: log.dateKey,
            item: s,
          );
          break;
        }
      }
    }
    _syncDailyLogToFirestore(date);
    notifyListeners();
    _save();
  }

  void addScheduleItem(DateTime date, ScheduleItem item) {
    final log = logForDate(date);
    _logs[log.dateKey] = log.copyWith(schedules: [...log.schedules, item]);
    if (notifications) {
      NotificationService.scheduleActivityReminder(
        date: date,
        dateKey: log.dateKey,
        item: item,
      );
    }
    _syncDailyLogToFirestore(date);
    notifyListeners();
    _save();
  }

  void updateScheduleItem(DateTime date, ScheduleItem updated) {
    final log = logForDate(date);
    final next =
        log.schedules.map((s) => s.id == updated.id ? updated : s).toList();
    _logs[log.dateKey] = log.copyWith(schedules: next);
    if (notifications) {
      NotificationService.scheduleActivityReminder(
        date: date,
        dateKey: log.dateKey,
        item: updated,
      );
    }
    _syncDailyLogToFirestore(date);
    notifyListeners();
    _save();
  }

  void toggleScheduleReminder(DateTime date, String scheduleId) {
    final log = logForDate(date);
    ScheduleItem? toggledItem;
    final next = log.schedules.map((s) {
      if (s.id == scheduleId) {
        toggledItem = s.copyWith(reminderEnabled: !s.reminderEnabled);
        return toggledItem!;
      }
      return s;
    }).toList();
    _logs[log.dateKey] = log.copyWith(schedules: next);
    if (toggledItem != null && notifications) {
      NotificationService.scheduleActivityReminder(
        date: date,
        dateKey: log.dateKey,
        item: toggledItem!,
      );
    }
    _syncDailyLogToFirestore(date);
    notifyListeners();
    _save();
  }

  void deleteScheduleItem(DateTime date, String scheduleId) {
    final log = logForDate(date);
    _logs[log.dateKey] = log.copyWith(
      schedules: log.schedules.where((s) => s.id != scheduleId).toList(),
    );
    NotificationService.cancelActivityReminder(log.dateKey, scheduleId);
    _syncDailyLogToFirestore(date);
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
    _syncDailyLogToFirestore(today);
    _syncSleepScheduleToFirestore();
    _syncScheduledNotifications();
    notifyListeners();
    _save();
  }

  void setNotificationPrefs({
    bool? notifications,
    bool? waterReminder,
    bool? exerciseReminder,
    bool? sleepReminder,
    bool? mealReminder,
    int? exerciseReminderHour,
    int? exerciseReminderMinute,
  }) {
    final enablingAny = (notifications == true && !this.notifications) ||
        (waterReminder == true && !this.waterReminder) ||
        (exerciseReminder == true && !this.exerciseReminder) ||
        (sleepReminder == true && !this.sleepReminder) ||
        (mealReminder == true && !this.mealReminder);

    this.notifications = notifications ?? this.notifications;
    this.waterReminder = waterReminder ?? this.waterReminder;
    this.exerciseReminder = exerciseReminder ?? this.exerciseReminder;
    this.sleepReminder = sleepReminder ?? this.sleepReminder;
    this.mealReminder = mealReminder ?? this.mealReminder;
    this.exerciseReminderHour =
        exerciseReminderHour ?? this.exerciseReminderHour;
    this.exerciseReminderMinute =
        exerciseReminderMinute ?? this.exerciseReminderMinute;

    if (enablingAny) {
      NotificationService.requestPermissions()
          .then((_) => _syncScheduledNotifications());
    } else {
      _syncScheduledNotifications();
    }
    _syncPreferencesToFirestore();
    notifyListeners();
    _save();
  }

  Future<void> addChatMessage(String userMessage) async {
    chatMessages.add(userMessage);
    notifyListeners();
    final aiReply = await _fetchAiReplyFromApi(userMessage);
    chatMessages.add(aiReply);
    notifyListeners();
    _save();

    if (Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null) {
      FirestoreHealthService.saveChatMessage(role: 'user', message: userMessage)
          .catchError((_) {});
      FirestoreHealthService.saveChatMessage(
              role: 'assistant', message: aiReply)
          .catchError((_) {});
    }
  }

  Future<String> _fetchAiReplyFromApi(String message) async {
    final reply = await AiChatService.tryGetAiResponse(
      message,
      userName: name.trim().isEmpty ? 'Sahabat' : name.trim(),
      healthGoal: healthGoalsSummary,
      dailyCalorieTarget: dailyCalorieTarget,
      dailyWaterTarget: dailyWaterTarget,
      dailyExerciseTarget: dailyExerciseTarget,
    );
    if (reply != null && reply.isNotEmpty) {
      return reply;
    }
    return _buildAiReply(message);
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
    final firstName =
        name.trim().isEmpty ? 'Sahabat' : name.trim().split(' ').first;

    if (text.contains('makan') ||
        text.contains('kalori') ||
        text.contains('menu') ||
        text.contains('sarapan') ||
        text.contains('siang') ||
        text.contains('malam')) {
      final sisa = (dailyCalorieTarget - log.consumedCalories).clamp(0, 9999);
      return 'Hai $firstName, untuk target "$healthGoalsSummary", kebutuhan kalorimu '
          '${AppDateUtils.formatNumber(dailyCalorieTarget)} kkal/hari. '
          'Hari ini kamu sudah mengonsumsi ${AppDateUtils.formatNumber(log.consumedCalories)} kkal '
          '(sisa $sisa kkal). Kamu bisa cek rekomendasi menu seimbang di tab Meal Plan.';
    }
    if (text.contains('air') || text.contains('minum') || text.contains('hidrasi')) {
      final sisaAir = (dailyWaterTarget - log.waterGlasses).clamp(0, 99);
      return 'Hidrasi hari ini: ${log.waterGlasses}/$dailyWaterTarget gelas'
          '${sisaAir > 0 ? ' (kurang $sisaAir gelas lagi)' : ' — target tercapai!'}. '
          'Minum secara berkala membantu metabolisme dan konsentrasi!';
    }
    if (text.contains('olahraga') ||
        text.contains('latihan') ||
        text.contains('langkah') ||
        text.contains('jalan')) {
      return 'Progres aktivitas hari ini: ${log.exerciseMinutes}/$dailyExerciseTarget menit olahraga '
          'dan ${AppDateUtils.formatNumber(log.steps)}/${AppDateUtils.formatNumber(dailyStepsTarget)} langkah. '
          'Pilih latihan di tab Olahraga yang sesuai dengan target "$healthGoalsSummary"!';
    }
    if (text.contains('tidur') || text.contains('istirahat')) {
      return 'Jadwal tidurmu tercatat ${bedtimeHour.toString().padLeft(2, '0')}.${bedtimeMinute.toString().padLeft(2, '0')} '
          'hingga ${wakeHour.toString().padLeft(2, '0')}.${wakeMinute.toString().padLeft(2, '0')} '
          '(${log.sleepHours.toStringAsFixed(1)} jam). Usahakan konsisten setiap hari ya!';
    }
    if (text.contains('bmi') || text.contains('berat')) {
      return 'Berat badanmu saat ini ${weight.toStringAsFixed(1)} kg (target ${targetWeight.toStringAsFixed(1)} kg) '
          'dengan BMI ${bmi.toStringAsFixed(1)} ($bmiCategory). Tetap konsisten dengan nutrisi dan aktivitas harianmu!';
    }
    return 'Halo $firstName! Hari ini progresmu: ${AppDateUtils.formatNumber(log.consumedCalories)}/$dailyCalorieTarget kkal, '
        '${log.waterGlasses}/$dailyWaterTarget gelas air, dan ${log.exerciseMinutes}/$dailyExerciseTarget menit olahraga. '
        'Tanyakan tentang menu makan, kalori, air minum, olahraga, BMI, atau tidur kapan saja!';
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
