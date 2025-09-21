// lib/models/workout/strength_exercise.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class StrengthExercise {
  final String id;
  final String name;
  final String muscleGroup;
  final String description;
  final String? videoUrl;
  final List<String> equipment;
  final Map<String, dynamic>? recommendedRanges; // For rep ranges, rest periods, etc.

  StrengthExercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.description,
    this.videoUrl,
    required this.equipment,
    this.recommendedRanges,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'muscleGroup': muscleGroup,
      'description': description,
      'videoUrl': videoUrl,
      'equipment': equipment,
      'recommendedRanges': recommendedRanges,
    };
  }

  factory StrengthExercise.fromMap(String id, Map<String, dynamic> map) {
    return StrengthExercise(
      id: id,
      name: map['name'] ?? '',
      muscleGroup: map['muscleGroup'] ?? '',
      description: map['description'] ?? '',
      videoUrl: map['videoUrl'],
      equipment: List<String>.from(map['equipment'] ?? []),
      recommendedRanges: map['recommendedRanges'],
    );
  }
}