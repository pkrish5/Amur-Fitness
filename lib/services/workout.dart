// lib/models/workout.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class WorkoutEntry {
  final String id;
  final String userId;
  final String type; // 'strength', 'cardio', etc.
  final DateTime timestamp;
  final Map<String, dynamic> details;
  final int caloriesBurned;
  final int duration; // in minutes
  
  WorkoutEntry({
    required this.id,
    required this.userId,
    required this.type,
    required this.timestamp,
    required this.details,
    required this.caloriesBurned,
    required this.duration,
  });
  
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type,
      'timestamp': timestamp,
      'details': details,
      'caloriesBurned': caloriesBurned,
      'duration': duration,
    };
  }
  
  static WorkoutEntry fromMap(String id, Map<String, dynamic> map) {
    return WorkoutEntry(
      id: id,
      userId: map['userId'],
      type: map['type'],
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      details: map['details'],
      caloriesBurned: map['caloriesBurned'],
      duration: map['duration'],
    );
  }
}

