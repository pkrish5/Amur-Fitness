// Merged version of EditableWorkoutSplitPage and WorkoutSplitSetupPage
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class WorkoutSplitManagerPage extends StatefulWidget {
  final String userId;

  const WorkoutSplitManagerPage({Key? key, required this.userId}) : super(key: key);

  @override
  State<WorkoutSplitManagerPage> createState() => _WorkoutSplitManagerPageState();
}

class _WorkoutSplitManagerPageState extends State<WorkoutSplitManagerPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final Map<String, String> _dayWorkouts = {
    'monday': 'rest',
    'tuesday': 'rest',
    'wednesday': 'rest',
    'thursday': 'rest',
    'friday': 'rest',
    'saturday': 'rest',
    'sunday': 'rest',
  };
  final List<String> _availableWorkouts = ['rest', 'Push', 'Pull', 'Legs', 'Upper', 'Lower', 'Full Body'];
  String? _selectedSplit;
  bool _isLoading = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentSplit();
  }

  Future<void> _loadCurrentSplit() async {
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('workout_splits')
          .doc('current')
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _isEditing = true;
          _nameController.text = data['name'] ?? '';
          final schedule = data['schedule'] as Map<String, dynamic>?;
          if (schedule != null) {
            schedule.forEach((key, value) {
              if (_dayWorkouts.containsKey(key)) {
                _dayWorkouts[key] = value['name'] ?? 'rest';
              }
            });
          }
        });
      }
    } catch (e) {
      _showError('Error loading workout split: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSplit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final schedule = _dayWorkouts.map((key, value) => MapEntry(key, {
        'name': value,
        'exercises': _getExercisesForWorkout(value),
      }));

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('workout_splits')
          .doc('current')
          .set({
        'name': _nameController.text,
        'schedule': schedule,
        'type': _selectedSplit,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workout split saved successfully')),
      );
      Navigator.pop(context);
    } catch (e) {
      _showError('Error saving workout split: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<String> _getExercisesForWorkout(String workout) {
    switch (workout.toLowerCase()) {
      case 'push':
        return ['bench_press', 'overhead_press', 'tricep_extension'];
      case 'pull':
        return ['pullup', 'row', 'bicep_curl'];
      case 'legs':
        return ['squat', 'deadlift', 'leg_press'];
      case 'upper':
        return ['bench_press', 'row', 'shoulder_press'];
      case 'lower':
        return ['squat', 'romanian_deadlift', 'calf_raise'];
      case 'full_body':
        return ['squat', 'bench_press', 'row', 'shoulder_press'];
      default:
        return [];
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _applySplitTemplate(String template) {
    setState(() {
      switch (template) {
        case 'ppl':
          _selectedSplit = 'PPL';
          _dayWorkouts['monday'] = 'Push';
          _dayWorkouts['tuesday'] = 'Pull';
          _dayWorkouts['wednesday'] = 'Legs';
          _dayWorkouts['thursday'] = 'Push';
          _dayWorkouts['friday'] = 'Pull';
          _dayWorkouts['saturday'] = 'Legs';
          _dayWorkouts['sunday'] = 'rest';
          break;

        case 'upper_lower':
          _selectedSplit = 'Upper/Lower';
          _dayWorkouts['monday'] = 'Upper';
          _dayWorkouts['tuesday'] = 'Lower';
          _dayWorkouts['wednesday'] = 'rest';
          _dayWorkouts['thursday'] = 'Upper';
          _dayWorkouts['friday'] = 'Lower';
          _dayWorkouts['saturday'] = 'rest';
          _dayWorkouts['sunday'] = 'rest';
          break;

        case 'full_body':
          _selectedSplit = 'Full Body';
          _dayWorkouts['monday'] = 'Full Body';
          _dayWorkouts['tuesday'] = 'rest';
          _dayWorkouts['wednesday'] = 'Full Body';
          _dayWorkouts['thursday'] = 'rest';
          _dayWorkouts['friday'] = 'Full Body';
          _dayWorkouts['saturday'] = 'rest';
          _dayWorkouts['sunday'] = 'rest';
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Workout Split' : 'Setup Workout Split'),
        actions: [
          TextButton(
            onPressed: _saveSplit,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Split Name',
                hintText: 'e.g., My PPL Split',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value?.isEmpty ?? true ? 'Please enter a name' : null,
            ),
            const SizedBox(height: 24),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Templates',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      children: [
                        ActionChip(
                          label: const Text('PPL'),
                          onPressed: () => _applySplitTemplate('ppl'),
                        ),
                        ActionChip(
                          label: const Text('Upper/Lower'),
                          onPressed: () => _applySplitTemplate('upper_lower'),
                        ),
                        ActionChip(
                          label: const Text('Full Body'),
                          onPressed: () => _applySplitTemplate('full_body'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weekly Schedule',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    ..._dayWorkouts.entries.map((entry) {
                      final day = entry.key;
                      final workout = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 100,
                              child: Text(
                                day.substring(0, 1).toUpperCase() +
                                    day.substring(1),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: workout,
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                                items: _availableWorkouts
                                    .map((w) => DropdownMenuItem(
                                          value: w.toLowerCase(),
                                          child: Text(w),
                                        ))
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() {
                                      _dayWorkouts[day] = value;
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
