// lib/widgets/workout/weight_selector.dart

import 'package:amur/models/workout/cardio_session.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import '../../models/workout/exercise_set.dart';
import '../../models/workout/strength_exercise.dart' as strength;

class WeightSelector extends StatefulWidget {
  final strength.StrengthExercise exercise;
  final List<ExerciseSet> previousSets;
  final Function(ExerciseSet) onSetComplete;

  const WeightSelector({
    Key? key,
    required this.exercise,
    required this.previousSets,
    required this.onSetComplete,
  }) : super(key: key);

  @override
  State<WeightSelector> createState() => _WeightSelectorState();
}

class _WeightSelectorState extends State<WeightSelector> {
  late TextEditingController _weightController;
  late TextEditingController _repsController;
  bool isWarmup = false;
  bool _isCountingReps = false;
  int _currentRep = 0;
  Timer? _repTimer;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    // Start with previous weight if available
    double startWeight = widget.previousSets.isEmpty
        ? 0
        : widget.previousSets.last.weight;
    
    // Get recommended reps from exercise or use default
    int startReps = widget.exercise.recommendedRanges?['reps']?[0] ?? 12;

    _weightController = TextEditingController(
      text: startWeight > 0 ? startWeight.toString() : '',
    );
    _repsController = TextEditingController(
      text: startReps.toString(),
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    _repTimer?.cancel();
    super.dispose();
  }

  void _startRepCounter() {
    if (_isCountingReps) return;

    final targetReps = int.tryParse(_repsController.text) ?? 12;
    setState(() {
      _isCountingReps = true;
      _currentRep = 0;
    });

    // Get rep timing from exercise recommendations or use default
    int repTiming = widget.exercise.recommendedRanges?['repTiming'] ?? 3;

    _repTimer?.cancel();
    _repTimer = Timer.periodic(Duration(seconds: repTiming), (timer) {
      setState(() {
        _currentRep++;
        if (_currentRep >= targetReps) {
          _stopRepCounter();
        }
      });
    });
  }

  void _stopRepCounter() {
    _repTimer?.cancel();
    setState(() {
      _isCountingReps = false;
    });
  }

  void _completeSet() {
    if (!_formKey.currentState!.validate()) return;

    final weight = double.parse(_weightController.text);
    final targetReps = int.parse(_repsController.text);

    final set = ExerciseSet(
      id: DateTime.now().toString(), // You might want to generate this differently
      exerciseId: widget.exercise.id,
      weight: weight,
      targetReps: targetReps,
      completedReps: _currentRep > 0 ? _currentRep : targetReps,
      timestamp: DateTime.now(),
      restPeriod: widget.exercise.recommendedRanges?['rest']?[0] ?? 60,
      isWarmup: isWarmup,
    );

    widget.onSetComplete(set);
    
    // Reset rep counter
    setState(() {
      _currentRep = 0;
      _isCountingReps = false;
    });
  }

  String? _validateWeight(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter the weight';
    }
    final weight = double.tryParse(value);
    if (weight == null || weight <= 0) {
      return 'Please enter a valid weight';
    }
    return null;
  }

  String? _validateReps(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter the target reps';
    }
    final reps = int.tryParse(value);
    if (reps == null || reps <= 0) {
      return 'Please enter a valid number of reps';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'New Set',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              // Weight and Reps Input
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _weightController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Weight (kg)',
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateWeight,
                      enabled: !_isCountingReps,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _repsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Target Reps',
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateReps,
                      enabled: !_isCountingReps,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Warm-up Toggle
              SwitchListTile(
                title: const Text('Warm-up Set'),
                value: isWarmup,
                onChanged: _isCountingReps ? null : (value) {
                  setState(() => isWarmup = value);
                },
              ),
              const SizedBox(height: 24),
              // Rep Counter/Timer
              if (_isCountingReps)
                Column(
                  children: [
                    Text(
                      'Rep $_currentRep',
                      style: Theme.of(context).textTheme.displayMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () {
                            setState(() {
                              if (_currentRep > 0) _currentRep--;
                            });
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.stop_circle_outlined),
                          onPressed: _stopRepCounter,
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () {
                            setState(() => _currentRep++);
                          },
                        ),
                      ],
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.timer),
                        label: const Text('Start Rep Counter'),
                        onPressed: _startRepCounter,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              // Complete Set Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _completeSet,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Complete Set'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}