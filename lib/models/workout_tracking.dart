// lib/models/workout_tracking.dart

class WorkoutPlan {
  final String id;
  final String userId;
  final String name;
  final List<WorkoutDay> days;
  final WorkoutGoals goals;
  final DateTime createdAt;
  final DateTime? lastUpdated;

  WorkoutPlan({
    required this.id,
    required this.userId,
    required this.name,
    required this.days,
    required this.goals,
    required this.createdAt,
    this.lastUpdated,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'days': days.map((day) => day.toMap()).toList(),
      'goals': goals.toMap(),
      'createdAt': createdAt,
      'lastUpdated': lastUpdated ?? createdAt,
    };
  }
}

class WorkoutDay {
  final String name;
  final List<Exercise> exercises;
  final bool isRestDay;

  WorkoutDay({
    required this.name,
    required this.exercises,
    this.isRestDay = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'exercises': exercises.map((exercise) => exercise.toMap()).toList(),
      'isRestDay': isRestDay,
    };
  }
}

class Exercise {
  final String name;
  final String category; // 'strength', 'cardio', etc.
  final List<Set> sets;
  final String? notes;
  final ExerciseHistory history;

  Exercise({
    required this.name,
    required this.category,
    required this.sets,
    this.notes,
    required this.history,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'sets': sets.map((set) => set.toMap()).toList(),
      'notes': notes,
      'history': history.toMap(),
    };
  }
}

class Set {
  final int reps;
  final double weight;
  final Duration? duration; // For timed exercises
  final double? distance; // For cardio
  final bool isComplete;

  Set({
    required this.reps,
    required this.weight,
    this.duration,
    this.distance,
    this.isComplete = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'reps': reps,
      'weight': weight,
      'duration': duration?.inSeconds,
      'distance': distance,
      'isComplete': isComplete,
    };
  }
}

class ExerciseHistory {
  final List<HistoryEntry> entries;
  final double personalBestWeight;
  final int personalBestReps;
  final Duration? personalBestDuration;
  final double? personalBestDistance;

  ExerciseHistory({
    required this.entries,
    required this.personalBestWeight,
    required this.personalBestReps,
    this.personalBestDuration,
    this.personalBestDistance,
  });

  Map<String, dynamic> toMap() {
    return {
      'entries': entries.map((entry) => entry.toMap()).toList(),
      'personalBestWeight': personalBestWeight,
      'personalBestReps': personalBestReps,
      'personalBestDuration': personalBestDuration?.inSeconds,
      'personalBestDistance': personalBestDistance,
    };
  }
}

class HistoryEntry {
  final DateTime date;
  final List<Set> sets;
  final String? notes;

  HistoryEntry({
    required this.date,
    required this.sets,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'sets': sets.map((set) => set.toMap()).toList(),
      'notes': notes,
    };
  }
}

class WorkoutGoals {
  final int weeklyWorkouts;
  final int weeklyStrengthSessions;
  final int weeklyCardioMinutes;
  final int dailySteps;
  final Map<String, ExerciseGoal> exerciseGoals;

  WorkoutGoals({
    required this.weeklyWorkouts,
    required this.weeklyStrengthSessions,
    required this.weeklyCardioMinutes,
    required this.dailySteps,
    required this.exerciseGoals,
  });

  Map<String, dynamic> toMap() {
    return {
      'weeklyWorkouts': weeklyWorkouts,
      'weeklyStrengthSessions': weeklyStrengthSessions,
      'weeklyCardioMinutes': weeklyCardioMinutes,
      'dailySteps': dailySteps,
      'exerciseGoals': exerciseGoals.map(
        (key, value) => MapEntry(key, value.toMap()),
      ),
    };
  }
}

class ExerciseGoal {
  final double targetWeight;
  final int targetReps;
  final Duration? targetDuration;
  final double? targetDistance;
  final DateTime targetDate;

  ExerciseGoal({
    required this.targetWeight,
    required this.targetReps,
    this.targetDuration,
    this.targetDistance,
    required this.targetDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'targetWeight': targetWeight,
      'targetReps': targetReps,
      'targetDuration': targetDuration?.inSeconds,
      'targetDistance': targetDistance,
      'targetDate': targetDate,
    };
  }
}