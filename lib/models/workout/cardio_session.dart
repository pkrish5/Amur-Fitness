// lib/models/workout/cardio_session.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class CardioSession {
  final String id;
  final String userId;
  final String type; // 'outdoor_run', 'treadmill', 'stationary_bike', etc.
  final DateTime startTime;
  final DateTime? endTime;
  final double? distance; // in kilometers
  final int duration; // in seconds
  final double caloriesBurned;
  final List<Position>? routePoints; // Only for outdoor activities
  final Map<String, dynamic>? stats; // For indoor equipment settings (speed, incline, etc.)
  final double? averageSpeed;
  final double? topSpeed;
  final double? averageHeartRate;
  final double? maxHeartRate;

  CardioSession({
    required this.id,
    required this.userId,
    required this.type,
    required this.startTime,
    this.endTime,
    this.distance,
    required this.duration,
    required this.caloriesBurned,
    this.routePoints,
    this.stats,
    this.averageSpeed,
    this.topSpeed,
    this.averageHeartRate,
    this.maxHeartRate,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'distance': distance,
      'duration': duration,
      'caloriesBurned': caloriesBurned,
      'routePoints': routePoints?.map((point) => {
        'latitude': point.latitude,
        'longitude': point.longitude,
        'timestamp': point.timestamp.millisecondsSinceEpoch,
        'speed': point.speed,
        'altitude': point.altitude,
      }).toList(),
      'stats': stats,
      'averageSpeed': averageSpeed,
      'topSpeed': topSpeed,
      'averageHeartRate': averageHeartRate,
      'maxHeartRate': maxHeartRate,
    };
  }

  factory CardioSession.fromMap(String id, Map<String, dynamic> map) {
    return CardioSession(
      id: id,
      userId: map['userId'],
      type: map['type'],
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime: map['endTime'] != null ? (map['endTime'] as Timestamp).toDate() : null,
      distance: map['distance']?.toDouble(),
      duration: map['duration'],
      caloriesBurned: map['caloriesBurned']?.toDouble() ?? 0,
      routePoints: (map['routePoints'] as List<dynamic>?)?.map((point) => 
        Position(
          latitude: point['latitude'],
          longitude: point['longitude'],
          timestamp: DateTime.fromMillisecondsSinceEpoch(point['timestamp']),
          accuracy: 0,
          altitude: point['altitude'],
          heading: 0,
          speed: point['speed'],
          speedAccuracy: 0, altitudeAccuracy: 0, headingAccuracy: 0,
        )).toList(),
      stats: map['stats'],
      averageSpeed: map['averageSpeed']?.toDouble(),
      topSpeed: map['topSpeed']?.toDouble(),
      averageHeartRate: map['averageHeartRate']?.toDouble(),
      maxHeartRate: map['maxHeartRate']?.toDouble(),
    );
  }
}

// lib/models/workout/strength_exercise.dart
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
      name: map['name'],
      muscleGroup: map['muscleGroup'],
      description: map['description'],
      videoUrl: map['videoUrl'],
      equipment: List<String>.from(map['equipment']),
      recommendedRanges: map['recommendedRanges'],
    );
  }
}

// lib/models/workout/exercise_set.dart
class ExerciseSet {
  final String id;
  final String exerciseId;
  final double weight;
  final int targetReps;
  final int completedReps;
  final DateTime timestamp;
  final int restPeriod; // in seconds
  final bool isWarmup;
  final String? notes;

  ExerciseSet({
    required this.id,
    required this.exerciseId,
    required this.weight,
    required this.targetReps,
    required this.completedReps,
    required this.timestamp,
    required this.restPeriod,
    this.isWarmup = false,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'exerciseId': exerciseId,
      'weight': weight,
      'targetReps': targetReps,
      'completedReps': completedReps,
      'timestamp': Timestamp.fromDate(timestamp),
      'restPeriod': restPeriod,
      'isWarmup': isWarmup,
      'notes': notes,
    };
  }

  factory ExerciseSet.fromMap(String id, Map<String, dynamic> map) {
    return ExerciseSet(
      id: id,
      exerciseId: map['exerciseId'],
      weight: map['weight']?.toDouble() ?? 0,
      targetReps: map['targetReps'] ?? 0,
      completedReps: map['completedReps'] ?? 0,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      restPeriod: map['restPeriod'] ?? 60,
      isWarmup: map['isWarmup'] ?? false,
      notes: map['notes'],
    );
  }
}

// lib/models/workout/workout_split.dart
class WorkoutSplit {
  final String id;
  final String userId;
  final String name;
  final List<WorkoutDay> days;
  final Map<String, dynamic>? preferences; // Time preferences, equipment availability
  final DateTime createdAt;
  final DateTime? lastUpdated;

  WorkoutSplit({
    required this.id,
    required this.userId,
    required this.name,
    required this.days,
    this.preferences,
    required this.createdAt,
    this.lastUpdated,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'days': days.map((day) => day.toMap()).toList(),
      'preferences': preferences,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': lastUpdated != null ? Timestamp.fromDate(lastUpdated!) : null,
    };
  }

  factory WorkoutSplit.fromMap(String id, Map<String, dynamic> map) {
    return WorkoutSplit(
      id: id,
      userId: map['userId'],
      name: map['name'],
      days: (map['days'] as List<dynamic>)
          .map((day) => WorkoutDay.fromMap(day))
          .toList(),
      preferences: map['preferences'],
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      lastUpdated: map['lastUpdated'] != null 
          ? (map['lastUpdated'] as Timestamp).toDate() 
          : null,
    );
  }
}

// lib/models/workout/workout_day.dart
class WorkoutDay {
  final String name;
  final List<String> targetMuscleGroups;
  final List<PlannedExercise> exercises;
  final int estimatedDuration; // in minutes
  final String? notes;

  WorkoutDay({
    required this.name,
    required this.targetMuscleGroups,
    required this.exercises,
    required this.estimatedDuration,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'targetMuscleGroups': targetMuscleGroups,
      'exercises': exercises.map((exercise) => exercise.toMap()).toList(),
      'estimatedDuration': estimatedDuration,
      'notes': notes,
    };
  }

  factory WorkoutDay.fromMap(Map<String, dynamic> map) {
    return WorkoutDay(
      name: map['name'],
      targetMuscleGroups: List<String>.from(map['targetMuscleGroups']),
      exercises: (map['exercises'] as List<dynamic>)
          .map((exercise) => PlannedExercise.fromMap(exercise))
          .toList(),
      estimatedDuration: map['estimatedDuration'],
      notes: map['notes'],
    );
  }
}

// lib/models/workout/planned_exercise.dart
class PlannedExercise {
  final String exerciseId;
  final int sets;
  final int repsPerSet;
  final double? weight;
  final int restPeriod; // in seconds
  final bool isRequired;
  final String? alternativeExerciseId;

  PlannedExercise({
    required this.exerciseId,
    required this.sets,
    required this.repsPerSet,
    this.weight,
    required this.restPeriod,
    this.isRequired = true,
    this.alternativeExerciseId,
  });

  Map<String, dynamic> toMap() {
    return {
      'exerciseId': exerciseId,
      'sets': sets,
      'repsPerSet': repsPerSet,
      'weight': weight,
      'restPeriod': restPeriod,
      'isRequired': isRequired,
      'alternativeExerciseId': alternativeExerciseId,
    };
  }

  factory PlannedExercise.fromMap(Map<String, dynamic> map) {
    return PlannedExercise(
      exerciseId: map['exerciseId'],
      sets: map['sets'],
      repsPerSet: map['repsPerSet'],
      weight: map['weight']?.toDouble(),
      restPeriod: map['restPeriod'],
      isRequired: map['isRequired'] ?? true,
      alternativeExerciseId: map['alternativeExerciseId'],
    );
  }
}

// lib/models/workout/progress_tracking.dart
class ExerciseProgress {
  final String exerciseId;
  final DateTime date;
  final double weight;
  final int totalReps;
  final int totalSets;
  final double oneRepMax;
  final Map<String, dynamic>? metrics; // Additional tracking metrics

  ExerciseProgress({
    required this.exerciseId,
    required this.date,
    required this.weight,
    required this.totalReps,
    required this.totalSets,
    required this.oneRepMax,
    this.metrics,
  });

  Map<String, dynamic> toMap() {
    return {
      'exerciseId': exerciseId,
      'date': Timestamp.fromDate(date),
      'weight': weight,
      'totalReps': totalReps,
      'totalSets': totalSets,
      'oneRepMax': oneRepMax,
      'metrics': metrics,
    };
  }

  factory ExerciseProgress.fromMap(Map<String, dynamic> map) {
    return ExerciseProgress(
      exerciseId: map['exerciseId'],
      date: (map['date'] as Timestamp).toDate(),
      weight: map['weight']?.toDouble() ?? 0,
      totalReps: map['totalReps'] ?? 0,
      totalSets: map['totalSets'] ?? 0,
      oneRepMax: map['oneRepMax']?.toDouble() ?? 0,
      metrics: map['metrics'],
    );
  }

  // Calculate estimated one rep max using Brzycki formula
  static double calculateOneRepMax(double weight, int reps) {
    return weight * (36 / (37 - reps));
  }

  // Determine if weight increase is recommended
  static bool shouldIncreaseWeight(List<ExerciseProgress> history, int targetReps) {
    if (history.length < 3) return false;
    
    // Check if user consistently hits upper rep range
    return history.take(3).every((progress) => 
      progress.totalReps >= targetReps
    );
  }
}