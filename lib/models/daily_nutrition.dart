class DailyNutrition {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  DailyNutrition({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory DailyNutrition.zero() {
    return DailyNutrition(
      calories: 0,
      protein: 0,
      carbs: 0,
      fat: 0,
    );
  }

  DailyNutrition add(DailyNutrition other) {
    return DailyNutrition(
      calories: calories + other.calories,
      protein: protein + other.protein,
      carbs: carbs + other.carbs,
      fat: fat + other.fat,
    );
  }

  Map<String, double> toMap() {
    return {
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    };
  }

  @override
  String toString() {
    return 'DailyNutrition(calories: $calories, protein: ${protein}g, carbs: ${carbs}g, fat: ${fat}g)';
  }
}