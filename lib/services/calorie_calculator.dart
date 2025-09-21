class CalorieCalculator {
  // Unit conversion constants
  static const double _LBS_TO_KG = 0.453592;
  static const double _INCHES_TO_CM = 2.54;

  static Map<String, dynamic> calculateGoals({
    required String gender,
    required int age,
    required double height,
    required String heightUnit, // 'cm' or 'in'
    required double weight,
    required String weightUnit, // 'kg' or 'lbs'
    required String activityLevel,
    required String weightGoal,
    required String dietPreference,
  }) {
    // Convert to metric if needed
    double weightInKg = weightUnit == 'lbs' ? weight * _LBS_TO_KG : weight;
    double heightInCm = heightUnit == 'in' ? height * _INCHES_TO_CM : height;

    // Calculate BMR using more accurate Mifflin-St Jeor Equation
    double bmr;
    if (gender == 'male') {
      bmr = 66.47 + (13.75 * weightInKg) + (5.003 * heightInCm) - (6.755 * age);
    } else {
      bmr = 655.1 + (9.563 * weightInKg) + (1.850 * heightInCm) - (4.676 * age);
    }

    // Activity multiplier with precise values
    double activityMultiplier = switch (activityLevel) {
      'sedentary' => 1.2,    // Desk job, little exercise
      'light' => 1.375,      // Light exercise 1-2 days/week
      'moderate' => 1.55,    // Exercise 3-5 days/week
      'very' => 1.725,       // Hard exercise 6-7 days/week
      'extra' => 1.9,        // Physical job + training
      _ => 1.2,
    };

    // Calculate TDEE (Total Daily Energy Expenditure)
    double tdee = bmr * activityMultiplier;

    // Adjust calories based on goal with more precise adjustments
    double targetCalories = switch (weightGoal) {
      'lose' => tdee - 500,        // Fast loss: -500 cal/day
      'slow_lose' => tdee - 250,   // Slow loss: -250 cal/day
      'maintain' => tdee,
      'slow_gain' => tdee + 150,   // Slow gain: +150 cal/day
      'gain' => tdee + 300,        // Fast gain: +300 cal/day
      _ => tdee,
    };

    // Ensure minimum safe calories
    if (gender == 'female' && targetCalories < 1200) {
      targetCalories = 1200;
    } else if (gender == 'male' && targetCalories < 1500) {
      targetCalories = 1500;
    }

    // Calculate macros based on diet preference and activity level
    double proteinRatio;
    double fatRatio;
    double carbRatio;

    switch (dietPreference) {
      case 'keto':
        proteinRatio = 0.30;  // 30% protein
        fatRatio = 0.65;      // 65% fat
        carbRatio = 0.05;     // 5% carbs
        break;
      case 'zone':
        proteinRatio = 0.30;  // 30% protein
        fatRatio = 0.30;      // 30% fat
        carbRatio = 0.40;     // 40% carbs
        break;
      case 'bulking':
        proteinRatio = 0.25;  // 25% protein
        fatRatio = 0.25;      // 25% fat
        carbRatio = 0.50;     // 50% carbs
        break;
      case 'moderate':
        proteinRatio = 0.30;  // 30% protein
        fatRatio = 0.40;      // 40% fat
        carbRatio = 0.30;     // 30% carbs
        break;
      default:
        // Adjust based on activity level
        if (activityLevel == 'very' || activityLevel == 'extra') {
          proteinRatio = 0.30;  // 30% protein
          fatRatio = 0.25;      // 25% fat
          carbRatio = 0.45;     // 45% carbs
        } else {
          proteinRatio = 0.30;  // 30% protein
          fatRatio = 0.30;      // 30% fat
          carbRatio = 0.40;     // 40% carbs
        }
    }

    // Calculate macro goals in grams
    double proteinGrams = (targetCalories * proteinRatio) / 4;
    double carbGrams = (targetCalories * carbRatio) / 4;
    double fatGrams = (targetCalories * fatRatio) / 9;

    // Ensure minimum protein based on body weight (0.5g per pound)
    double minimumProtein = weight * (weightUnit == 'kg' ? 1.1 : 0.5); // 0.5g/lb or 1.1g/kg
    if (proteinGrams < minimumProtein) {
      proteinGrams = minimumProtein;
      // Recalculate remaining macros
      double remainingCalories = targetCalories - (proteinGrams * 4);
      fatGrams = (remainingCalories * 0.45) / 9;
      carbGrams = (remainingCalories * 0.55) / 4;
    }
    
    // Calculate water intake (convert to ml)
    int waterIntake = (weightInKg * 33).round();

    // Return values in requested units
    return {
      'bmr': bmr.round(),
      'tdee': tdee.round(),
      'calories': targetCalories.round(),
      'protein': proteinGrams.round(),
      'carbs': carbGrams.round(),
      'fat': fatGrams.round(),
      'waterIntake': waterIntake,
      'weeklyWeightChange': _calculateWeeklyChange(tdee, targetCalories),
      'lastUpdated': DateTime.now().toIso8601String(),
      // Include unit information
      'units': {
        'weight': weightUnit,
        'height': heightUnit,
      }
    };
  }

  static double _calculateWeeklyChange(double tdee, double targetCalories) {
    // 7700 calories = 1kg of body weight
    double dailyCalorieDifference = targetCalories - tdee;
    return (dailyCalorieDifference * 7) / 7700;
  }

  // Helper method to convert height from feet/inches to a single inches value
  static double feetAndInchesToInches(int feet, double inches) {
    return (feet * 12) + inches;
  }

  // Helper method to format height display
  static String formatHeight(double height, String unit) {
    if (unit == 'cm') {
      return '${height.round()} cm';
    } else {
      int feet = (height / 12).floor();
      double inches = height % 12;
      return '$feet\' ${inches.toStringAsFixed(1)}"';
    }
  }

  // Helper method to format weight display
  static String formatWeight(double weight, String unit) {
    if (unit == 'kg') {
      return '${weight.toStringAsFixed(1)} kg';
    } else {
      return '${weight.toStringAsFixed(1)} lbs';
    }
  }
}