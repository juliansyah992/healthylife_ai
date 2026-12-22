import '../config/image_assets.dart';
import '../models/health_models.dart';
import '../utils/date_utils.dart';

class HealthRecommendations {
  HealthRecommendations._();

  static int dailyCalorieTarget({
    required double weightKg,
    required double heightCm,
    required int age,
    required String gender,
    required String activityLevel,
    required List<HealthGoal> goals,
  }) {
    final genderOffset = gender == 'Laki-laki' ? 5 : -161;
    final bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age) + genderOffset;

    double multiplier = 1.375;
    if (activityLevel.contains('Jarang')) {
      multiplier = 1.2;
    } else if (activityLevel.contains('Ringan')) {
      multiplier = 1.35;
    } else if (activityLevel.contains('Sedang')) {
      multiplier = 1.5;
    } else if (activityLevel.contains('Aktif')) {
      multiplier = 1.65;
    }

    final tdee = bmr * multiplier;
    final hasLose = goals.contains(HealthGoal.loseWeight);
    final hasGain = goals.contains(HealthGoal.gainWeight);
    final hasHealthy = goals.contains(HealthGoal.healthyLifestyle);

    if (hasLose && !hasGain) {
      final deficit = hasHealthy ? 300 : 400;
      return (tdee - deficit).round().clamp(1300, 3000);
    }
    if (hasGain && !hasLose) {
      final surplus = hasHealthy ? 300 : 400;
      return (tdee + surplus).round().clamp(1800, 3600);
    }
    return tdee.round().clamp(1500, 3200);
  }

  static int dailyWaterTarget(double weightKg, List<HealthGoal> goals) {
    final base = (weightKg / 8).round().clamp(7, 10);
    if (goals.contains(HealthGoal.loseWeight) ||
        goals.contains(HealthGoal.healthyLifestyle)) {
      return (base + 1).clamp(8, 11);
    }
    return base;
  }

  static int dailyExerciseTarget(List<HealthGoal> goals) {
    if (goals.contains(HealthGoal.gainWeight)) return 40;
    if (goals.contains(HealthGoal.loseWeight)) return 35;
    if (goals.contains(HealthGoal.maintainWeight)) return 30;
    return 25;
  }

  static int dailyStepsTarget(List<HealthGoal> goals) {
    if (goals.contains(HealthGoal.loseWeight)) return 9000;
    if (goals.contains(HealthGoal.gainWeight)) return 6500;
    return 8000;
  }

  static const List<MealRecommendation> mealCatalog = [
    MealRecommendation(
      id: 'b_oat_berry',
      category: MealCategory.breakfast,
      name: 'Oatmeal + Berry + Chia',
      calories: 280,
      proteinGrams: 11,
      carbsGrams: 42,
      fatGrams: 7,
      description: 'Tinggi serat larut dan antioksidan, rendah gula tambahan.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.oatmealBerry,
    ),
    MealRecommendation(
      id: 'b_egg_toast_wl',
      category: MealCategory.breakfast,
      name: 'Telur Rebus + Roti Gandum',
      calories: 290,
      proteinGrams: 16,
      carbsGrams: 30,
      fatGrams: 10,
      description: 'Protein tinggi untuk kenyang lebih lama dengan kalori terkontrol.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.eggToast,
    ),
    MealRecommendation(
      id: 'b_smoothie_berry',
      category: MealCategory.breakfast,
      name: 'Smoothie Berry + Oat',
      calories: 270,
      proteinGrams: 12,
      carbsGrams: 40,
      fatGrams: 5,
      description: 'Ringan, segar, dan kaya vitamin tanpa tambahan gula.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.smoothieBerry,
    ),
    MealRecommendation(
      id: 'b_yogurt_fruit',
      category: MealCategory.breakfast,
      name: 'Greek Yogurt + Buah Segar',
      calories: 260,
      proteinGrams: 18,
      carbsGrams: 28,
      fatGrams: 6,
      description: 'Probiotik dan protein tinggi dengan kalori ringan.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.yogurtFruit,
    ),
    MealRecommendation(
      id: 'b_omelet_spinach',
      category: MealCategory.breakfast,
      name: 'Omelet Putih Telur + Bayam',
      calories: 250,
      proteinGrams: 20,
      carbsGrams: 12,
      fatGrams: 11,
      description: 'Rendah karbohidrat, tinggi protein, dan kaya zat besi.',
      suitableGoals: [HealthGoal.loseWeight],
      imagePath: FoodImageAssets.omeletSpinach,
    ),
    MealRecommendation(
      id: 'b_oat_banana_egg',
      category: MealCategory.breakfast,
      name: 'Oatmeal + Pisang + Telur Rebus',
      calories: 380,
      proteinGrams: 16,
      carbsGrams: 52,
      fatGrams: 10,
      description: 'Energi seimbang dari karbohidrat kompleks dan protein.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.oatmealBanana,
    ),
    MealRecommendation(
      id: 'b_toast_egg_fruit',
      category: MealCategory.breakfast,
      name: 'Roti Gandum + Telur + Buah',
      calories: 370,
      proteinGrams: 15,
      carbsGrams: 46,
      fatGrams: 12,
      description: 'Kombinasi praktis untuk menjaga stamina sepanjang pagi.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.eggToast,
    ),
    MealRecommendation(
      id: 'b_smoothie_yogurt',
      category: MealCategory.breakfast,
      name: 'Smoothie Buah + Yogurt + Chia',
      calories: 350,
      proteinGrams: 14,
      carbsGrams: 50,
      fatGrams: 9,
      description: 'Segar, bernutrisi lengkap, dan ramah pencernaan.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.smoothieBerry,
    ),
    MealRecommendation(
      id: 'b_oat_pb_banana',
      category: MealCategory.breakfast,
      name: 'Oatmeal + Pisang + Selai Kacang',
      calories: 500,
      proteinGrams: 18,
      carbsGrams: 68,
      fatGrams: 16,
      description: 'Padat kalori sehat dan lemak baik untuk surplus energi.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.oatmealBanana,
    ),
    MealRecommendation(
      id: 'b_toast_egg_avocado',
      category: MealCategory.breakfast,
      name: 'Roti Gandum + 2 Telur + Alpukat',
      calories: 520,
      proteinGrams: 22,
      carbsGrams: 44,
      fatGrams: 26,
      description: 'Tinggi protein dan lemak sehat alpukat untuk massa tubuh.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.avocadoToast,
    ),
    MealRecommendation(
      id: 'b_banana_milk_oat',
      category: MealCategory.breakfast,
      name: 'Smoothie Pisang + Susu + Oat',
      calories: 490,
      proteinGrams: 20,
      carbsGrams: 72,
      fatGrams: 12,
      description: 'Minuman sarapan padat kalori dan mudah dicerna.',
      suitableGoals: [HealthGoal.gainWeight],
      imagePath: FoodImageAssets.bananaSmoothie,
    ),
    MealRecommendation(
      id: 'b_pancake_oat',
      category: MealCategory.breakfast,
      name: 'Pancake Oat + Madu + Yogurt',
      calories: 480,
      proteinGrams: 18,
      carbsGrams: 66,
      fatGrams: 14,
      description: 'Sarapan tinggi energi dengan karbohidrat kompleks.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.maintainWeight],
      imagePath: FoodImageAssets.pancakeOat,
    ),
    MealRecommendation(
      id: 'ms_greek_yogurt',
      category: MealCategory.morningSnack,
      name: 'Greek Yogurt Polos',
      calories: 120,
      proteinGrams: 14,
      carbsGrams: 8,
      fatGrams: 3,
      description: 'Camilan tinggi protein rendah kalori.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.greekYogurtAlmond,
    ),
    MealRecommendation(
      id: 'ms_apple_cinnamon',
      category: MealCategory.morningSnack,
      name: 'Apel Potong + Kayu Manis',
      calories: 95,
      proteinGrams: 1,
      carbsGrams: 24,
      fatGrams: 0,
      description: 'Serat alami untuk menahan lapar sebelum makan siang.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.appleSnack,
    ),
    MealRecommendation(
      id: 'ms_edamame',
      category: MealCategory.morningSnack,
      name: 'Edamame Rebus (100g)',
      calories: 120,
      proteinGrams: 11,
      carbsGrams: 10,
      fatGrams: 5,
      description: 'Protein nabati rendah kalori dan kaya serat.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.edamame,
    ),
    MealRecommendation(
      id: 'ms_yogurt_almond',
      category: MealCategory.morningSnack,
      name: 'Greek Yogurt + Almond',
      calories: 180,
      proteinGrams: 12,
      carbsGrams: 14,
      fatGrams: 8,
      description: 'Perpaduan probiotik dan lemak sehat seimbang.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.greekYogurtAlmond,
    ),
    MealRecommendation(
      id: 'ms_fruit_nuts',
      category: MealCategory.morningSnack,
      name: 'Buah Potong + Kacang Almond',
      calories: 190,
      proteinGrams: 6,
      carbsGrams: 22,
      fatGrams: 9,
      description: 'Camilan segar dengan vitamin dan lemak tak jenuh.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.buahAlmond,
    ),
    MealRecommendation(
      id: 'ms_banana_smoothie',
      category: MealCategory.morningSnack,
      name: 'Smoothie Pisang + Susu + Oat',
      calories: 340,
      proteinGrams: 13,
      carbsGrams: 52,
      fatGrams: 8,
      description: 'Tambahan kalori sehat di antara waktu makan.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.bananaSmoothie,
    ),
    MealRecommendation(
      id: 'ms_granola_yogurt',
      category: MealCategory.morningSnack,
      name: 'Yogurt + Granola + Buah',
      calories: 310,
      proteinGrams: 12,
      carbsGrams: 44,
      fatGrams: 9,
      description: 'Snack padat nutrisi dan energi untuk surplus kalori.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.maintainWeight],
      imagePath: FoodImageAssets.yogurtFruit,
    ),
    MealRecommendation(
      id: 'ms_pb_banana',
      category: MealCategory.morningSnack,
      name: 'Pisang + Selai Kacang',
      calories: 280,
      proteinGrams: 8,
      carbsGrams: 34,
      fatGrams: 14,
      description: 'Kalium, energi cepat, dan lemak sehat.',
      suitableGoals: [HealthGoal.gainWeight],
      imagePath: FoodImageAssets.oatmealBanana,
    ),
    MealRecommendation(
      id: 'l_grilled_chicken_wl',
      category: MealCategory.lunch,
      name: 'Ayam Panggang + Sayur + Nasi Merah',
      calories: 400,
      proteinGrams: 34,
      carbsGrams: 42,
      fatGrams: 9,
      description: 'Porsi nasi terkontrol dengan dada ayam panggang rendah minyak.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.nasiAyamSayur,
    ),
    MealRecommendation(
      id: 'l_fish_brown_rice',
      category: MealCategory.lunch,
      name: 'Ikan Bakar + Tumis Sayur + Nasi Merah',
      calories: 410,
      proteinGrams: 30,
      carbsGrams: 44,
      fatGrams: 10,
      description: 'Kaya omega-3 dan serat untuk metabolisme optimal.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.ikanBakar,
    ),
    MealRecommendation(
      id: 'l_quinoa_salad',
      category: MealCategory.lunch,
      name: 'Bowl Sayur + Dada Ayam + Quinoa',
      calories: 380,
      proteinGrams: 32,
      carbsGrams: 36,
      fatGrams: 10,
      description: 'Padat nutrisi, tinggi serat, dan mengenyangkan.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.bowlSayurAyam,
    ),
    MealRecommendation(
      id: 'l_balanced_chicken',
      category: MealCategory.lunch,
      name: 'Nasi + Ayam + Sayur',
      calories: 480,
      proteinGrams: 30,
      carbsGrams: 56,
      fatGrams: 13,
      description: 'Komposisi karbohidrat, protein, dan serat yang seimbang.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.nasiAyamSayur,
    ),
    MealRecommendation(
      id: 'l_balanced_fish',
      category: MealCategory.lunch,
      name: 'Nasi + Ikan + Tumis Sayur',
      calories: 490,
      proteinGrams: 28,
      carbsGrams: 58,
      fatGrams: 14,
      description: 'Menu harian seimbang kaya protein dan mikronutrien.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.ikanBakar,
    ),
    MealRecommendation(
      id: 'l_balanced_egg',
      category: MealCategory.lunch,
      name: 'Nasi + Telur Balado + Sayuran',
      calories: 470,
      proteinGrams: 20,
      carbsGrams: 60,
      fatGrams: 15,
      description: 'Praktis, lezat, dan menjaga energi tetap stabil.',
      suitableGoals: [HealthGoal.maintainWeight],
      imagePath: FoodImageAssets.bowlSayurAyam,
    ),
    MealRecommendation(
      id: 'l_gain_chicken_egg',
      category: MealCategory.lunch,
      name: 'Nasi + Ayam + Telur + Sayur',
      calories: 650,
      proteinGrams: 42,
      carbsGrams: 74,
      fatGrams: 18,
      description: 'Double protein dan porsi karbohidrat penuh untuk massa otot.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.nasiAyamSayur,
    ),
    MealRecommendation(
      id: 'l_gain_fish_tofu',
      category: MealCategory.lunch,
      name: 'Nasi + Ikan + Tahu + Sayur',
      calories: 630,
      proteinGrams: 38,
      carbsGrams: 72,
      fatGrams: 19,
      description: 'Kombinasi protein hewani dan nabati padat kalori.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.ikanBakar,
    ),
    MealRecommendation(
      id: 'l_gain_beef',
      category: MealCategory.lunch,
      name: 'Nasi + Daging Sapi + Sayuran',
      calories: 680,
      proteinGrams: 40,
      carbsGrams: 75,
      fatGrams: 22,
      description: 'Tinggi zat besi, protein, dan kalori sehat.',
      suitableGoals: [HealthGoal.gainWeight],
      imagePath: FoodImageAssets.beefRice,
    ),
    MealRecommendation(
      id: 'as_apple',
      category: MealCategory.afternoonSnack,
      name: 'Apel Segar + Teh Hijau',
      calories: 85,
      proteinGrams: 1,
      carbsGrams: 21,
      fatGrams: 0,
      description: 'Ringan, menyegarkan, dan membantu metabolisme.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.appleSnack,
    ),
    MealRecommendation(
      id: 'as_small_nuts',
      category: MealCategory.afternoonSnack,
      name: 'Kacang Almond Porsi Kecil (15g)',
      calories: 100,
      proteinGrams: 4,
      carbsGrams: 3,
      fatGrams: 8,
      description: 'Lemak sehat terkontrol untuk menghindari makan berlebih.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.buahAlmond,
    ),
    MealRecommendation(
      id: 'as_berry_yogurt',
      category: MealCategory.afternoonSnack,
      name: 'Yogurt + Berry',
      calories: 130,
      proteinGrams: 10,
      carbsGrams: 16,
      fatGrams: 3,
      description: 'Manis alami dari buah berry tanpa gula tambahan.',
      suitableGoals: [
        HealthGoal.loseWeight,
        HealthGoal.maintainWeight,
        HealthGoal.healthyLifestyle
      ],
      imagePath: FoodImageAssets.yogurtFruit,
    ),
    MealRecommendation(
      id: 'as_fruit_almond',
      category: MealCategory.afternoonSnack,
      name: 'Buah + Kacang Almond',
      calories: 170,
      proteinGrams: 5,
      carbsGrams: 20,
      fatGrams: 8,
      description: 'Camilan sore seimbang untuk energi hingga makan malam.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.buahAlmond,
    ),
    MealRecommendation(
      id: 'as_smoothie_green',
      category: MealCategory.afternoonSnack,
      name: 'Smoothie Mangga + Bayam',
      calories: 180,
      proteinGrams: 4,
      carbsGrams: 38,
      fatGrams: 2,
      description: 'Kaya vitamin C, folat, dan serat alami.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.smoothieBerry,
    ),
    MealRecommendation(
      id: 'as_bread_pb',
      category: MealCategory.afternoonSnack,
      name: 'Roti Gandum + Selai Kacang',
      calories: 300,
      proteinGrams: 11,
      carbsGrams: 34,
      fatGrams: 14,
      description: 'Camilan sore padat kalori dan protein nabati.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.avocadoToast,
    ),
    MealRecommendation(
      id: 'as_granola_milk',
      category: MealCategory.afternoonSnack,
      name: 'Granola + Susu + Pisang',
      calories: 320,
      proteinGrams: 12,
      carbsGrams: 48,
      fatGrams: 9,
      description: 'Energi ekstra sebelum atau sesudah latihan sore.',
      suitableGoals: [HealthGoal.gainWeight],
      imagePath: FoodImageAssets.oatmealBanana,
    ),
    MealRecommendation(
      id: 'd_chicken_soup',
      category: MealCategory.dinner,
      name: 'Sup Ayam + Sayur Bening',
      calories: 300,
      proteinGrams: 26,
      carbsGrams: 24,
      fatGrams: 8,
      description: 'Hangat, rendah kalori, dan nyaman di lambung malam hari.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.supAyamSayur,
    ),
    MealRecommendation(
      id: 'd_grilled_fish_veg',
      category: MealCategory.dinner,
      name: 'Ikan Panggang + Sayuran Kukus',
      calories: 320,
      proteinGrams: 28,
      carbsGrams: 18,
      fatGrams: 13,
      description: 'Protein berkualitas tinggi dengan karbohidrat ringan.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.salmonKentang,
    ),
    MealRecommendation(
      id: 'd_protein_salad',
      category: MealCategory.dinner,
      name: 'Salad Sayur + Dada Ayam',
      calories: 290,
      proteinGrams: 27,
      carbsGrams: 16,
      fatGrams: 11,
      description: 'Ringan, kaya serat, dan mendukung defisit kalori.',
      suitableGoals: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.saladSayur,
    ),
    MealRecommendation(
      id: 'd_fish_rice_veg',
      category: MealCategory.dinner,
      name: 'Nasi + Ikan + Sayur',
      calories: 430,
      proteinGrams: 26,
      carbsGrams: 52,
      fatGrams: 12,
      description: 'Porsi malam seimbang untuk menjaga berat badan ideal.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.ikanBakar,
    ),
    MealRecommendation(
      id: 'd_chicken_potato',
      category: MealCategory.dinner,
      name: 'Ayam Panggang + Kentang + Sayuran',
      calories: 450,
      proteinGrams: 30,
      carbsGrams: 48,
      fatGrams: 13,
      description: 'Karbohidrat kompleks dari kentang dan protein tanpa lemak.',
      suitableGoals: [HealthGoal.maintainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.nasiAyamSayur,
    ),
    MealRecommendation(
      id: 'd_pasta_chicken',
      category: MealCategory.dinner,
      name: 'Pasta Ayam + Keju + Brokoli',
      calories: 610,
      proteinGrams: 35,
      carbsGrams: 68,
      fatGrams: 20,
      description: 'Tinggi kalori dan karbohidrat untuk pemulihan otot malam.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.pastaAyam,
    ),
    MealRecommendation(
      id: 'd_gain_fish_egg',
      category: MealCategory.dinner,
      name: 'Nasi + Ikan + Telur + Sayur',
      calories: 600,
      proteinGrams: 36,
      carbsGrams: 66,
      fatGrams: 19,
      description: 'Menu makan malam padat nutrisi untuk menaikkan berat badan.',
      suitableGoals: [HealthGoal.gainWeight],
      imagePath: FoodImageAssets.ikanBakar,
    ),
    MealRecommendation(
      id: 'd_gain_salmon_potato',
      category: MealCategory.dinner,
      name: 'Salmon Panggang + Kentang + Buncis',
      calories: 570,
      proteinGrams: 34,
      carbsGrams: 52,
      fatGrams: 24,
      description: 'Kaya omega-3, kalori sehat, dan protein tinggi.',
      suitableGoals: [HealthGoal.gainWeight, HealthGoal.healthyLifestyle],
      imagePath: FoodImageAssets.salmonKentang,
    ),
  ];

  static List<MealRecommendation> optionsForCategory({
    required MealCategory category,
    required List<HealthGoal> goals,
  }) {
    final activeGoals = goals.isEmpty ? [HealthGoal.healthyLifestyle] : goals;
    final categoryItems =
        mealCatalog.where((m) => m.category == category).toList();

    final hasLose = activeGoals.contains(HealthGoal.loseWeight);
    final hasGain = activeGoals.contains(HealthGoal.gainWeight);

    int scoreItem(MealRecommendation item) {
      int score = 0;
      for (final g in activeGoals) {
        if (item.suitableGoals.contains(g)) {
          score += 10;
        }
      }
      if (hasLose &&
          !hasGain &&
          item.suitableGoals.contains(HealthGoal.gainWeight) &&
          !item.suitableGoals.contains(HealthGoal.loseWeight)) {
        score -= 20;
      }
      if (hasGain &&
          !hasLose &&
          item.suitableGoals.contains(HealthGoal.loseWeight) &&
          !item.suitableGoals.contains(HealthGoal.gainWeight)) {
        score -= 20;
      }
      return score;
    }

    categoryItems.sort((a, b) {
      final diff = scoreItem(b).compareTo(scoreItem(a));
      if (diff != 0) return diff;
      if (hasLose && !hasGain) return a.calories.compareTo(b.calories);
      if (hasGain && !hasLose) return b.calories.compareTo(a.calories);
      return a.name.compareTo(b.name);
    });

    return categoryItems.take(5).toList();
  }

  static List<MealItem> generateMealsForDate(
    DateTime date,
    List<HealthGoal> goals,
  ) {
    final key = AppDateUtils.toKey(date);
    final daySeed = date.day + date.month;

    return MealCategory.values.map((category) {
      final options = optionsForCategory(category: category, goals: goals);
      final chosen = options[daySeed % options.length];
      return chosen.toMealItem(key);
    }).toList();
  }

  static List<ScheduleItem> generateScheduleForDate(
    DateTime date,
    List<HealthGoal> goals,
    int waterTarget,
  ) {
    final key = AppDateUtils.toKey(date);
    final goalSummary = goals.map((g) => g.label.toLowerCase()).join(' + ');
    final hasLose = goals.contains(HealthGoal.loseWeight);
    final hasGain = goals.contains(HealthGoal.gainWeight);

    final exerciseLabel = switch (date.weekday) {
      DateTime.monday =>
        hasLose ? 'Kardio Bakar Lemak 20 menit' : 'Olahraga ringan 30 menit',
      DateTime.tuesday => 'Yoga 20 menit',
      DateTime.wednesday =>
        hasGain ? 'Latihan Kekuatan 35 menit' : 'Workout 30 menit',
      DateTime.thursday => 'Jalan kaki 30 menit',
      DateTime.friday => 'Stretching 15 menit',
      DateTime.saturday => 'Aktivitas favorit 30 menit',
      _ => 'Istirahat aktif & evaluasi',
    };

    return [
      ScheduleItem(
        id: '${key}_meal',
        title: 'Makan 3x + Camilan sehat',
        subtitle: 'Sesuai target $goalSummary',
        timeLabel: '07.00 - 19.00',
        reminderEnabled: true,
      ),
      ScheduleItem(
        id: '${key}_workout',
        title: exerciseLabel,
        subtitle: 'Jaga konsistensi kebugaran harian',
        timeLabel: '17.00',
        reminderEnabled: true,
      ),
      ScheduleItem(
        id: '${key}_water',
        title: 'Minum air $waterTarget gelas',
        subtitle: 'Penuhi hidrasi tubuh sepanjang hari',
        timeLabel: '09.00 - 20.00',
        reminderEnabled: true,
      ),
      ScheduleItem(
        id: '${key}_sleep',
        title: 'Tidur 7–8 jam',
        subtitle: 'Istirahat berkualitas untuk pemulihan',
        timeLabel: '22.00',
        reminderEnabled: true,
      ),
    ];
  }

  static const List<WorkoutItem> catalog = [
    WorkoutItem(
      id: 'cardio_burn',
      title: 'Kardio Bakar Lemak',
      category: WorkoutCategory.running,
      durationMinutes: 15,
      estimatedCalories: 180,
      difficulty: 'Pemula',
      description:
          'Kombinasi jumping jack, high knees, dan lari di tempat untuk meningkatkan detak jantung dan membakar kalori.',
      imagePath: AppImages.exerciseCardio,
      recommendedFor: [HealthGoal.loseWeight, HealthGoal.healthyLifestyle],
      youtubeVideoId: 'vSThNlE1snE',
      youtubeChannelName: 'BodyFit By Bagus',
      instructions: [
        'Pemanasan jalan di tempat & putar bahu selama 2 menit.',
        'Lakukan Jumping Jack ritme stabil selama 45 detik, istirahat 15 detik.',
        'Lanjutkan High Knees mengangkat lutut setinggi pinggul selama 45 detik.',
        'Lari di tempat tempo sedang 2 menit dan ulangi siklus 3 kali.',
        'Pendinginan dengan peregangan betis dan tarik napas dalam 2 menit.',
      ],
    ),
    WorkoutItem(
      id: 'morning_yoga',
      title: 'Yoga Pagi Menenangkan',
      category: WorkoutCategory.yoga,
      durationMinutes: 20,
      estimatedCalories: 95,
      difficulty: 'Pemula',
      description:
          'Rangkaian pose sun salutation dan pernapasan dalam untuk melenturkan tubuh serta meredakan stres.',
      imagePath: AppImages.exerciseYoga,
      recommendedFor: [
        HealthGoal.healthyLifestyle,
        HealthGoal.maintainWeight,
        HealthGoal.loseWeight,
      ],
      youtubeVideoId: 'BFgxzDkoO1Q',
      youtubeChannelName: 'Leona Leonora',
      instructions: [
        'Duduk bersila nyaman, atur napas diafragma 4 detik tarik – 6 detik hembuskan.',
        'Lakukan gerakan Cat-Cow secara perlahan 8 repetisi untuk melemaskan tulang belakang.',
        'Masuk ke pose Downward Dog dan tahan selama 5 napas dalam.',
        'Lakukan rangkaian Sun Salutation A sebanyak 4 putaran dengan ritme tenang.',
        'Akhiri dengan Child’s Pose dan relaksasi bahu selama 3 menit.',
      ],
    ),
    WorkoutItem(
      id: 'jogging_interval',
      title: 'Lari Interval Ringan',
      category: WorkoutCategory.running,
      durationMinutes: 25,
      estimatedCalories: 240,
      difficulty: 'Menengah',
      description:
          'Jogging santai diselingi sprint ringan 30 detik untuk daya tahan jantung dan pembakaran lemak.',
      imagePath: AppImages.exerciseRunning,
      recommendedFor: [HealthGoal.loseWeight, HealthGoal.maintainWeight],
      youtubeVideoId: 'Oa2u894iLK8',
      youtubeChannelName: 'müüv',
      instructions: [
        'Jalan cepat 3 menit untuk menaikkan suhu tubuh dan melenturkan sendi.',
        'Jogging ritme nyaman selama 3 menit, lanjut lari lebih cepat 30 detik.',
        'Pulihkan napas dengan jalan santai atau jogging pelan 90 detik.',
        'Ulangi interval lari & pemulihan sebanyak 5 putaran secara konsisten.',
        'Pendinginan jalan pelan 3 menit lalu regangkan paha dan pergelangan kaki.',
      ],
    ),
    WorkoutItem(
      id: 'strength_upper',
      title: 'Latihan Kekuatan Tubuh',
      category: WorkoutCategory.gym,
      durationMinutes: 30,
      estimatedCalories: 210,
      difficulty: 'Menengah',
      description:
          'Squat, push-up, lunges, dan plank terstruktur untuk membangun massa otot dan kekuatan inti.',
      imagePath: AppImages.exerciseStrength,
      recommendedFor: [HealthGoal.gainWeight, HealthGoal.maintainWeight],
      youtubeVideoId: 'g29CLulF52w',
      youtubeChannelName: 'Eh Olahraga Yuk',
      instructions: [
        'Pemanasan dinamis: arm circles dan bodyweight squat ringan selama 3 menit.',
        'Bodyweight Squat 3 set x 12 repetisi dengan punggung tetap tegak.',
        'Push-up (atau knee push-up) 3 set x 10 repetisi, kontrol saat turun.',
        'Alternating Lunges 3 set x 10 repetisi tiap sisi kaki.',
        'Tahan Forearm Plank selama 40 detik x 3 set, istirahat 30 detik antar set.',
      ],
    ),
    WorkoutItem(
      id: 'full_stretch',
      title: 'Stretching Leher & Punggung',
      category: WorkoutCategory.stretching,
      durationMinutes: 12,
      estimatedCalories: 45,
      difficulty: 'Pemula',
      description:
          'Peregangan ringan untuk mengurangi pegal setelah bekerja atau belajar di depan layar.',
      imagePath: AppImages.exerciseStretching,
      recommendedFor: [
        HealthGoal.healthyLifestyle,
        HealthGoal.maintainWeight,
        HealthGoal.gainWeight,
      ],
      youtubeVideoId: 'HwBbosGj73M',
      youtubeChannelName: 'Eh Olahraga Yuk',
      instructions: [
        'Miringkan kepala ke kanan dan kiri perlahan, tahan 20 detik per sisi.',
        'Tautkan jari di belakang punggung dan tarik dada terbuka selama 30 detik.',
        'Lakukan Seated Spinal Twist ke kanan dan kiri masing-masing 30 detik.',
        'Regangkan hamstring dengan menjangkau ujung kaki sambil duduk lurus.',
        'Tarik napas dalam dan lepaskan ketegangan bahu selama 2 menit terakhir.',
      ],
    ),
    WorkoutItem(
      id: 'core_hiit',
      title: 'HIIT Core & Perut',
      category: WorkoutCategory.gym,
      durationMinutes: 20,
      estimatedCalories: 220,
      difficulty: 'Lanjut',
      description:
          'Latihan intensitas tinggi fokus pada otot perut, pinggul, dan stabilitas tubuh.',
      imagePath: AppImages.exerciseWalking,
      recommendedFor: [HealthGoal.loseWeight, HealthGoal.gainWeight],
      youtubeVideoId: '_TUzOF8Nexk',
      youtubeChannelName: 'Juice & Toya',
      instructions: [
        'Aktivasi inti dengan Dead Bug selama 45 detik.',
        'Mountain Climber ritme cepat 40 detik, istirahat 20 detik.',
        'Bicycle Crunch teratur 40 detik dengan otot perut terkunci.',
        'Plank Shoulder Taps 40 detik jaga pinggul tetap stabil.',
        'Ulangi sirkuit 3–4 putaran dan tutup dengan Cobra Stretch 2 menit.',
      ],
    ),
  ];

  static List<WorkoutItem> recommendedWorkouts(
    List<HealthGoal> goals,
    WorkoutCategory filter,
  ) {
    final items = catalog.where((w) {
      if (filter != WorkoutCategory.all && w.category != filter) return false;
      return true;
    }).toList();

    items.sort((a, b) {
      final aMatches = a.recommendedFor.where((g) => goals.contains(g)).length;
      final bMatches = b.recommendedFor.where((g) => goals.contains(g)).length;
      return bMatches.compareTo(aMatches);
    });
    return items;
  }
}
