// lib/services/workout_analytics_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/workout/strength_exercise.dart';
import 'dart:math';

class WorkoutFrequency {
  final int totalWorkouts;
  final double workoutsPerWeek;
  final double consistency;
  final List<int> weeklyWorkouts;

  WorkoutFrequency({
    required this.totalWorkouts,
    required this.workoutsPerWeek,
    required this.consistency,
    required this.weeklyWorkouts,
  });
}

class StrengthProgress {
  final DateTime date;
  final double weight;
  final int reps;
  final double oneRepMax;

  StrengthProgress({
    required this.date,
    required this.weight,
    required this.reps,
    required this.oneRepMax,
  });
}

class WorkoutVolume {
  final DateTime date;
  final double totalVolume;
  final Map<String, double> volumeByExercise;

  WorkoutVolume({
    required this.date,
    required this.totalVolume,
    required this.volumeByExercise,
  });
}

enum InsightType {
  progress,
  consistency,
  volume,
  suggestion,
  warning,
}

class WorkoutInsight {
  final String title;
  final String description;
  final InsightType type;
  final String? value;

  WorkoutInsight({
    required this.title,
    required this.description,
    required this.type,
    this.value,
  });
}

class WorkoutAnalyticsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<WorkoutFrequency> getWorkoutFrequency(
    String userId,
    Duration period,
  ) async {
    final startDate = DateTime.now().subtract(period);
    
    final workouts = await _db
        .collection('workouts')
        .where('userId', isEqualTo: userId)
        .where(
          'timestamp',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        )
        .orderBy('timestamp')
        .get();

    // Calculate total workouts
    final totalWorkouts = workouts.docs.length;

    // Calculate workouts per week
    final weeks = period.inDays / 7;
    final workoutsPerWeek = totalWorkouts / weeks;

    // Calculate weekly workouts distribution
    final weeklyWorkouts = List.filled((weeks).ceil(), 0);
    for (var doc in workouts.docs) {
      final timestamp = (doc.data()['timestamp'] as Timestamp).toDate();
      final weekIndex =
          timestamp.difference(startDate).inDays ~/ 7;
      if (weekIndex < weeklyWorkouts.length) {
        weeklyWorkouts[weekIndex]++;
      }
    }

    // Calculate consistency (percentage of weeks with at least 3 workouts)
    final consistentWeeks =
        weeklyWorkouts.where((workouts) => workouts >= 3).length;
    final consistency = (consistentWeeks / weeklyWorkouts.length) * 100;

    return WorkoutFrequency(
      totalWorkouts: totalWorkouts,
      workoutsPerWeek: workoutsPerWeek,
      consistency: consistency,
      weeklyWorkouts: weeklyWorkouts,
    );
  }

  Future<List<StrengthProgress>> getStrengthProgression(
    String userId,
    String exerciseId,
    Duration period,
  ) async {
    final startDate = DateTime.now().subtract(period);
    
    final workouts = await _db
        .collection('workouts')
        .where('userId', isEqualTo: userId)
        .where(
          'timestamp',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        )
        .orderBy('timestamp')
        .get();

    final progress = <StrengthProgress>[];
    
    for (var doc in workouts.docs) {
      final data = doc.data();
      final exercises = List<Map<String, dynamic>>.from(
        data['exercises'] ?? [],
      );
      
      // Find the target exercise
      final exercise = exercises.firstWhere(
        (e) => e['id'] == exerciseId,
        orElse: () => {},
      );
      
      if (exercise.isNotEmpty) {
        final weight = exercise['weight'].toDouble();
        final reps = exercise['reps'] as int;
        final date = (data['timestamp'] as Timestamp).toDate();
        
        // Calculate estimated one rep max using Brzycki formula
        final oneRepMax = weight * (36 / (37 - reps));
        
        progress.add(StrengthProgress(
          date: date,
          weight: weight,
          reps: reps,
          oneRepMax: oneRepMax,
        ));
      }
    }

    return progress;
  }

  Future<List<WorkoutVolume>> getVolumeProgression(
    String userId,
    Duration period,
  ) async {
    final startDate = DateTime.now().subtract(period);
    
    final workouts = await _db
        .collection('workouts')
        .where('userId', isEqualTo: userId)
        .where(
          'timestamp',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        )
        .orderBy('timestamp')
        .get();

    final volumes = <WorkoutVolume>[];
    
    for (var doc in workouts.docs) {
      final data = doc.data();
      final exercises = List<Map<String, dynamic>>.from(
        data['exercises'] ?? [],
      );
      
      // Calculate volume for each exercise
      final volumeByExercise = <String, double>{};
      var totalVolume = 0.0;
      
      for (var exercise in exercises) {
        final volume = exercise['sets'] *
            exercise['reps'] *
            exercise['weight'].toDouble();
            
        volumeByExercise[exercise['name']] = volume;
        totalVolume += volume;
      }
      
      volumes.add(WorkoutVolume(
        date: (data['timestamp'] as Timestamp).toDate(),
        totalVolume: totalVolume,
        volumeByExercise: volumeByExercise,
      ));
    }

    return volumes;
  }

  Future<List<WorkoutInsight>> generateInsights(
    String userId,
    Duration period,
  ) async {
    final insights = <WorkoutInsight>[];
    
    // Get workout frequency data
    final frequency = await getWorkoutFrequency(userId, period);
    
    // Analyze consistency
    if (frequency.consistency >= 80) {
      insights.add(WorkoutInsight(
        title: 'Great Consistency!',
        description: 'You\'re maintaining a consistent workout schedule.',
        type: InsightType.progress,
        value: '${frequency.consistency.round()}%',
      ));
    } else if (frequency.consistency < 50) {
      insights.add(WorkoutInsight(
        title: 'Consistency Needs Work',
        description: 'Try to maintain a more regular workout schedule.',
        type: InsightType.warning,
        value: '${frequency.consistency.round()}%',
      ));
    }

    // Analyze volume trends
    final volumes = await getVolumeProgression(userId, period);
    if (volumes.length >= 2) {
      final recentVolume = volumes.last.totalVolume;
      final previousVolume = volumes[volumes.length - 2].totalVolume;
      
      final volumeChange = ((recentVolume - previousVolume) / previousVolume) * 100;
      
      if (volumeChange > 10) {
        insights.add(WorkoutInsight(
          title: 'Volume Increasing',
          description: 'Your workout volume is trending upward.',
          type: InsightType.progress,
          value: '${volumeChange.round()}%',
        ));
      } else if (volumeChange < -10) {
        insights.add(WorkoutInsight(
          title: 'Volume Decreasing',
          description: 'Your workout volume has decreased recently.',
          type: InsightType.warning,
          value: '${volumeChange.round()}%',
        ));
      }
    }

    // Add workout frequency suggestions
    if (frequency.workoutsPerWeek < 3) {
      insights.add(WorkoutInsight(
        title: 'Increase Workout Frequency',
        description: 'Try to get at least 3 workouts per week.',
        type: InsightType.suggestion,
        value: '${frequency.workoutsPerWeek.toStringAsFixed(1)}/week',
      ));
    }

    return insights;
  }
}