// lib/pages/workout/custom_workout_page.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/workout/exercise_set.dart';
import '../../models/workout/strength_exercise.dart' as strength;

class CustomWorkoutPage extends StatefulWidget {
  final String userId;

  const CustomWorkoutPage({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  State<CustomWorkoutPage> createState() => _CustomWorkoutPageState();
}

class _CustomWorkoutPageState extends State<CustomWorkoutPage> {
  final _nameController = TextEditingController();
  List<strength.StrengthExercise> selectedExercises = [];
  bool _isSaving = false;
  DateTime workoutStartTime = DateTime.now();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addExercise() async {
    final exercise = await showDialog<strength.StrengthExercise>(
      context: context,
      builder: (context) => _ExerciseSelectionDialog(userId: widget.userId),
    );
    
    if (exercise != null) {
      setState(() {
        selectedExercises.add(exercise);
      });
    }
  }

  Future<void> _startWorkout() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a workout name')),
      );
      return;
    }

    if (selectedExercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one exercise')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Create active workout document
      final workoutRef = await FirebaseFirestore.instance
          .collection('active_workouts')
          .add({
        'userId': widget.userId,
        'name': _nameController.text,
        'exercises': selectedExercises.map((e) => e.id).toList(),
        'startTime': Timestamp.now(),
        'isCustom': true,
      });

      if (mounted) {
        Navigator.pop(context, workoutRef.id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating workout: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Custom Workout'),
        actions: [
          if (!_isSaving)
            TextButton(
              onPressed: _startWorkout,
              child: const Text('Start'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Workout Name',
              hintText: 'e.g., Full Body Workout',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Exercises',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          ...selectedExercises.asMap().entries.map((entry) {
            final index = entry.key;
            final exercise = entry.value;
            return Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text(exercise.name),
                subtitle: Text(exercise.muscleGroup),
                trailing: IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    setState(() {
                      selectedExercises.removeAt(index);
                    });
                  },
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add Exercise'),
            onPressed: _addExercise,
          ),
        ],
      ),
    );
  }
}

class _ExerciseSelectionDialog extends StatelessWidget {
  final String userId;

  const _ExerciseSelectionDialog({
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Exercise',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 400,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('exercises')
                    .orderBy('name')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Error: ${snapshot.error}'),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final exercises = snapshot.data!.docs.map((doc) {
                    return strength.StrengthExercise.fromMap(
                      doc.id,
                      doc.data() as Map<String, dynamic>,
                    );
                  }).toList();

                  return ListView.builder(
                    itemCount: exercises.length,
                    itemBuilder: (context, index) {
                      final exercise = exercises[index];
                      return ListTile(
                        title: Text(exercise.name),
                        subtitle: Text(exercise.muscleGroup),
                        onTap: () => Navigator.pop(context, exercise),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class WorkoutSummaryCard extends StatelessWidget {
  final String userId;
  final DateTime selectedDate;

  const WorkoutSummaryCard({
    Key? key,
    required this.userId,
    required this.selectedDate,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.all(8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Workout Summary',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('User ID: $userId'),
            Text('Date: ${selectedDate.toLocal()}'),
            const SizedBox(height: 16),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  // Implement navigation or additional functionality here
                },
                child: const Text('View Details'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}