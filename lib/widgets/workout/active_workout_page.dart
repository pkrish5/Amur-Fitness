// lib/pages/workout/active_workout_page.dart

import 'package:amur/models/workout/cardio_session.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../../models/workout/exercise_set.dart';
import '../../models/workout/strength_exercise.dart' as strength;
import '../../widgets/workout/exercise_timer.dart';
import '../../widgets/workout/weight_selector.dart';

class ActiveWorkoutPage extends StatefulWidget {
  final String userId;
  final String workoutId;
  final String splitDay;

  const ActiveWorkoutPage({
    Key? key,
    required this.userId,
    required this.workoutId,
    required this.splitDay,
  }) : super(key: key);

  @override
  State<ActiveWorkoutPage> createState() => _ActiveWorkoutPageState();
}

class _ActiveWorkoutPageState extends State<ActiveWorkoutPage> {
  List<strength.StrengthExercise> exercises = [];
  Map<String, List<ExerciseSet>> exerciseSets = {};
  int currentExerciseIndex = 0;
  bool isRestPeriod = false;
  Timer? restTimer;
  int restTimeRemaining = 0;
  bool isWorkoutComplete = false;
  double totalCaloriesBurned = 0;
  late DateTime workoutStartTime;

  @override
  void initState() {
    super.initState();
    workoutStartTime = DateTime.now();
    _loadWorkoutExercises();
  }

  @override
  void dispose() {
    restTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadWorkoutExercises() async {
    try {
      final workoutDoc = await FirebaseFirestore.instance
          .collection('workout_splits')
          .doc(widget.workoutId)
          .get();

      if (!workoutDoc.exists) return;

      final workoutData = workoutDoc.data()!;
      final dayData = (workoutData['days'] as List)
          .firstWhere((day) => day['name'] == widget.splitDay);

      for (var exerciseId in dayData['exercises']) {
        final exerciseDoc = await FirebaseFirestore.instance
            .collection('exercises')
            .doc(exerciseId)
            .get();

        if (exerciseDoc.exists) {
          exercises.add(strength.StrengthExercise.fromMap(
            exerciseDoc.id,
            exerciseDoc.data()!,
          ));
          exerciseSets[exerciseId] = [];
        }
      }

      setState(() {});
    } catch (e) {
      _showError('Error loading workout: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _completeSet(ExerciseSet set) async {
    setState(() {
      final currentExercise = exercises[currentExerciseIndex];
      exerciseSets[currentExercise.id]!.add(set);
      isRestPeriod = true;
      // Estimate calories burned (very rough estimation)
      totalCaloriesBurned += (set.weight * set.completedReps * 0.001);
    });

    restTimeRemaining = set.restPeriod;
  }

  Future<void> _completeWorkout() async {
    try {
      setState(() => isWorkoutComplete = true);
      final workoutDuration = DateTime.now().difference(workoutStartTime);

      // Save workout summary
      await FirebaseFirestore.instance.collection('workouts').add({
        'userId': widget.userId,
        'splitDay': widget.splitDay,
        'startTime': workoutStartTime,
        'duration': workoutDuration.inSeconds,
        'caloriesBurned': totalCaloriesBurned.round(),
        'exercises': exercises.map((e) => e.id).toList(),
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Save individual sets
      for (var exercise in exercises) {
        for (var set in exerciseSets[exercise.id] ?? []) {
          await FirebaseFirestore.instance
              .collection('exercise_sets')
              .add(set.toMap());
        }
      }

      // Update user's fitness stats
      await FirebaseFirestore.instance.collection('users').doc(widget.userId).set({
        'lastWorkout': FieldValue.serverTimestamp(),
        'totalWorkouts': FieldValue.increment(1),
        'totalCaloriesBurned': FieldValue.increment(totalCaloriesBurned.round()),
      }, SetOptions(merge: true));

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showError('Error saving workout: $e');
    }
  }

  Widget _buildExerciseProgress() {
    return Card(
      child: Column(
        children: [
          LinearProgressIndicator(
            value: (currentExerciseIndex + 1) / exercises.length,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).primaryColor,
            ),
            minHeight: 8,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Exercise ${currentExerciseIndex + 1}/${exercises.length}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${totalCaloriesBurned.round()} cal',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(strength.StrengthExercise exercise) {
    final sets = exerciseSets[exercise.id] ?? [];
    
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: Text(exercise.name),
            subtitle: Text(exercise.muscleGroup),
            trailing: IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: () => _showExerciseInfo(exercise),
            ),
          ),
          if (sets.isNotEmpty) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Previous Sets',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...sets.asMap().entries.map((entry) {
                    final index = entry.key;
                    final set = entry.value;
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text('${index + 1}'),
                      ),
                      title: Text(
                        '${set.weight}kg × ${set.completedReps} reps',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        set.isWarmup ? 'Warm-up Set' : 'Working Set',
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showExerciseInfo(strength.StrengthExercise exercise) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(exercise.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (exercise.description.isNotEmpty) ...[
                Text(exercise.description),
                const SizedBox(height: 16),
              ],
              const Text(
                'Equipment needed:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...exercise.equipment.map((e) => Text('• $e')),
              if (exercise.videoUrl != null) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Watch Tutorial'),
                  onPressed: () {
                    // Launch video URL
                  },
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (exercises.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.splitDay)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final currentExercise = exercises[currentExerciseIndex];
    final currentSets = exerciseSets[currentExercise.id] ?? [];

    return WillPopScope(
      onWillPop: () async {
        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('End Workout?'),
            content: const Text('Do you want to end this workout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('End Workout'),
              ),
            ],
          ),
        );
        return shouldExit ?? false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.splitDay),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.check),
              label: const Text('Complete'),
              onPressed: _completeWorkout,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildExerciseProgress(),
            const SizedBox(height: 16),
            _buildExerciseCard(currentExercise),
            const SizedBox(height: 16),
            if (isRestPeriod)
              ExerciseTimer(
                duration: restTimeRemaining,
                onComplete: () {
                  setState(() => isRestPeriod = false);
                },
              )
            else
              WeightSelector(
                exercise: currentExercise,
                previousSets: currentSets,
                onSetComplete: _completeSet,
              ),
          ],
        ),
        bottomNavigationBar: BottomAppBar(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (currentExerciseIndex > 0)
                  TextButton.icon(
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Previous'),
                    onPressed: () {
                      setState(() {
                        currentExerciseIndex--;
                        isRestPeriod = false;
                      });
                    },
                  )
                else
                  const SizedBox.shrink(),
                if (currentExerciseIndex < exercises.length - 1)
                  TextButton.icon(
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Next'),
                    onPressed: () {
                      setState(() {
                        currentExerciseIndex++;
                        isRestPeriod = false;
                      });
                    },
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}