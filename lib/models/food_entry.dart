import 'package:cloud_firestore/cloud_firestore.dart';

class FoodEntry {
  final String id;
  final String userId;
  final String foodId;
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double servings;
  final String mealType;
  final DateTime date;
  final DateTime timestamp;

  FoodEntry({
    required this.id,
    required this.userId,
    required this.foodId,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.servings,
    required this.mealType,
    required this.date,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'foodId': foodId,
      'name': name,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'servings': servings,
      'mealType': mealType,
      'date': Timestamp.fromDate(date),
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory FoodEntry.fromMap(Map<String, dynamic> map) {
    return FoodEntry(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      foodId: map['foodId'] ?? '',
      name: map['name'] ?? '',
      calories: (map['calories'] ?? 0).toDouble(),
      protein: (map['protein'] ?? 0).toDouble(),
      carbs: (map['carbs'] ?? 0).toDouble(),
      fat: (map['fat'] ?? 0).toDouble(),
      servings: (map['servings'] ?? 0).toDouble(),
      mealType: map['mealType'] ?? '',
      date: (map['date'] as Timestamp).toDate(),
      timestamp: (map['timestamp'] as Timestamp).toDate(),
    );
  }
}