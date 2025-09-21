// lib/widgets/editable_stats.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/calorie_calculator.dart';

class EditableStats extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;
  final Function onUpdate;

  const EditableStats({
    Key? key,
    required this.userId,
    required this.userData,
    required this.onUpdate,
  }) : super(key: key);

  @override
  State<EditableStats> createState() => _EditableStatsState();
}

class _EditableStatsState extends State<EditableStats> {
  bool _isEditing = false;
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _weightController;
  late TextEditingController _feetController;
  late TextEditingController _inchesController;
  late TextEditingController _ageController;
  String? _activityLevel;
  String? _weightGoal;
  String? _diet;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    // Convert stored metric values to imperial
    double weightKg = widget.userData['weight']?.toDouble() ?? 0;
    double heightCm = widget.userData['height']?.toDouble() ?? 0;
    
    // Convert to imperial
    double weightLbs = weightKg * 2.20462;
    double totalInches = heightCm / 2.54;
    int feet = (totalInches / 12).floor();
    double inches = totalInches % 12;

    _weightController = TextEditingController(text: weightLbs.toStringAsFixed(1));
    _feetController = TextEditingController(text: feet.toString());
    _inchesController = TextEditingController(text: inches.toStringAsFixed(1));
    _ageController = TextEditingController(text: widget.userData['age']?.toString() ?? '0');
    
    // Initialize dropdown values with null safety
    _activityLevel = widget.userData['activityLevel'] as String? ?? 'sedentary';
    _weightGoal = widget.userData['weightGoal'] as String? ?? 'maintain';
    _diet = widget.userData['dietPreference'] as String? ?? 'standard';
  }

  @override
  void dispose() {
    _weightController.dispose();
    _feetController.dispose();
    _inchesController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      // Convert imperial to metric for storage
      double weightLbs = double.parse(_weightController.text);
      double weightKg = weightLbs * 0.453592;
      
      int feet = int.parse(_feetController.text);
      double inches = double.parse(_inchesController.text);
      double totalInches = (feet * 12) + inches;
      double heightCm = totalInches * 2.54;

      // Calculate new goals
      final goals = CalorieCalculator.calculateGoals(
        gender: widget.userData['gender'] ?? 'male',
        age: int.parse(_ageController.text),
        height: heightCm,
        heightUnit: 'cm',
        weight: weightKg,
        weightUnit: 'kg',
        activityLevel: _activityLevel ?? 'sedentary',
        weightGoal: _weightGoal ?? 'maintain',
        dietPreference: _diet ?? 'standard',
      );

      final batch = FirebaseFirestore.instance.batch();
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId);

      // Update user profile
      batch.update(userRef, {
        'weight': weightKg,
        'height': heightCm,
        'age': int.parse(_ageController.text),
        'activityLevel': _activityLevel,
        'weightGoal': _weightGoal,
        'dietPreference': _diet,
        'goals': goals,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Add weight log entry
      final weightLogRef = userRef
          .collection('weight_logs')
          .doc();
      batch.set(weightLogRef, {
        'weight': weightKg,
        'date': Timestamp.now(),
      });

      await batch.commit();

      if (mounted) {
        setState(() => _isEditing = false);
        widget.onUpdate();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating profile: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Current Stats',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(
                  icon: Icon(_isEditing ? Icons.save : Icons.edit),
                  onPressed: () {
                    setState(() {
                      if (_isEditing) {
                        _saveChanges();
                      } else {
                        _isEditing = true;
                      }
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isEditing) _buildEditForm() else _buildViewMode(),
          ],
        ),
      ),
    );
  }

  Widget _buildViewMode() {
    double weightKg = widget.userData['weight']?.toDouble() ?? 0;
    double heightCm = widget.userData['height']?.toDouble() ?? 0;
    
    // Convert to imperial
    double weightLbs = weightKg * 2.20462;
    double totalInches = heightCm / 2.54;
    int feet = (totalInches / 12).floor();
    double inches = totalInches % 12;

    return Column(
      children: [
        _buildStatRow('Weight', '${weightLbs.toStringAsFixed(1)} lbs'),
        _buildStatRow('Height', '$feet\' ${inches.toStringAsFixed(1)}"'),
        _buildStatRow('Age', '${widget.userData['age'] ?? 0} years'),
        _buildStatRow('Activity Level', _formatActivityLevel(_activityLevel ?? 'sedentary')),
        _buildStatRow('Goal', _formatGoal(_weightGoal ?? 'maintain')),
        _buildStatRow('Diet', _formatDiet(_diet ?? 'standard')),
      ],
    );
  }

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _weightController,
            decoration: const InputDecoration(
              labelText: 'Weight (lbs)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.isEmpty) return 'Required';
              final weight = double.tryParse(value);
              if (weight == null) return 'Enter a valid number';
              if (weight < 66 || weight > 660) {
                return 'Enter a valid weight between 66 and 660 lbs';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _feetController,
                  decoration: const InputDecoration(
                    labelText: 'Height (feet)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Required';
                    final feet = int.tryParse(value);
                    if (feet == null) return 'Enter a valid number';
                    if (feet < 3 || feet > 8) {
                      return 'Enter a valid height';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: _inchesController,
                  decoration: const InputDecoration(
                    labelText: 'Inches',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Required';
                    final inches = double.tryParse(value);
                    if (inches == null) return 'Enter a valid number';
                    if (inches < 0 || inches >= 12) {
                      return 'Enter valid inches (0-11.9)';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _ageController,
            decoration: const InputDecoration(
              labelText: 'Age',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.isEmpty) return 'Required';
              final age = int.tryParse(value);
              if (age == null) return 'Enter a valid number';
              if (age < 15 || age > 120) {
                return 'Enter a valid age between 15 and 120';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _activityLevel,
            decoration: const InputDecoration(
              labelText: 'Activity Level',
              border: OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(value: 'sedentary', child: Text(_formatActivityLevel('sedentary'))),
              DropdownMenuItem(value: 'light', child: Text(_formatActivityLevel('light'))),
              DropdownMenuItem(value: 'moderate', child: Text(_formatActivityLevel('moderate'))),
              DropdownMenuItem(value: 'very', child: Text(_formatActivityLevel('very'))),
              DropdownMenuItem(value: 'extra', child: Text(_formatActivityLevel('extra'))),
            ],
            onChanged: (String? value) {
              setState(() => _activityLevel = value ?? 'sedentary');
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _weightGoal,
            decoration: const InputDecoration(
              labelText: 'Goal',
              border: OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(value: 'lose', child: Text(_formatGoal('lose'))),
              DropdownMenuItem(value: 'slow_lose', child: Text(_formatGoal('slow_lose'))),
              DropdownMenuItem(value: 'maintain', child: Text(_formatGoal('maintain'))),
              DropdownMenuItem(value: 'slow_gain', child: Text(_formatGoal('slow_gain'))),
              DropdownMenuItem(value: 'gain', child: Text(_formatGoal('gain'))),
            ],
            onChanged: (String? value) {
              setState(() => _weightGoal = value ?? 'maintain');
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _diet,
            decoration: const InputDecoration(
              labelText: 'Diet',
              border: OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(value: 'standard', child: Text(_formatDiet('standard'))),
              DropdownMenuItem(value: 'keto', child: Text(_formatDiet('keto'))),
              DropdownMenuItem(value: 'zone', child: Text(_formatDiet('zone'))),
              DropdownMenuItem(value: 'paleo', child: Text(_formatDiet('paleo'))),
              DropdownMenuItem(value: 'vegetarian', child: Text(_formatDiet('vegetarian'))),
              DropdownMenuItem(value: 'vegan', child: Text(_formatDiet('vegan'))),
            ],
            onChanged: (String? value) {
              setState(() => _diet = value ?? 'standard');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  String _formatActivityLevel(String level) => switch (level) {
    'sedentary' => 'Sedentary',
    'light' => 'Lightly Active',
    'moderate' => 'Moderately Active',
    'very' => 'Very Active',
    'extra' => 'Extra Active',
    _ => level,
  };

  String _formatGoal(String goal) => switch (goal) {
    'lose' => 'Lose Weight',
    'slow_lose' => 'Slowly Lose Weight',
    'maintain' => 'Maintain Weight',
    'slow_gain' => 'Slowly Gain Weight',
    'gain' => 'Gain Weight',
    _ => goal,
  };

  String _formatDiet(String diet) => switch (diet) {
    'standard' => 'Standard',
    'keto' => 'Ketogenic',
    'zone' => 'Zone Diet',
    'paleo' => 'Paleo',
    'vegetarian' => 'Vegetarian',
    'vegan' => 'Vegan',
    _ => diet,
  };
}