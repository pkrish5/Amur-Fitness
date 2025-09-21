// lib/pages/get_started_survey.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/calorie_calculator.dart';

class GetStartedSurvey extends StatefulWidget {
  final String userId;

  const GetStartedSurvey({
    super.key,
    required this.userId,
  });

  @override
  State<GetStartedSurvey> createState() => _GetStartedSurveyState();
}

class _GetStartedSurveyState extends State<GetStartedSurvey> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;
  bool _isMetric = true;
  
  // User data
  String _gender = 'male';
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  String _activityLevel = 'sedentary';
  String _weightGoal = 'maintain';
  String _dietPreference = 'standard';

  final Map<String, String> activityLevels = {
    'sedentary': 'Sedentary (little or no exercise)',
    'light': 'Lightly active (1-3 days/week)',
    'moderate': 'Moderately active (3-5 days/week)',
    'very': 'Very active (6-7 days/week)',
    'extra': 'Extra active (very active & physical job)',
  };

  final Map<String, String> weightGoals = {
    'lose': 'Lose Weight (-20%)',
    'slow_lose': 'Slowly Lose Weight (-10%)',
    'maintain': 'Maintain Weight (0%)',
    'slow_gain': 'Slowly Gain Weight (+10%)',
    'gain': 'Gain Weight (+20%)',
  };

  final Map<String, String> dietPreferences = {
    'standard': 'Standard balanced diet',
    'keto': 'Ketogenic',
    'paleo': 'Paleo',
    'vegetarian': 'Vegetarian',
    'vegan': 'Vegan',
    'mediterranean': 'Mediterranean',
  };

  @override
  void initState() {
    super.initState();
    _loadExistingData();
  }

  Future<void> _loadExistingData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();

      if (!mounted) return;

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _gender = data['gender'] ?? 'male';
          _ageController.text = (data['age'] ?? '').toString();
          
          // Convert from stored metric to display units
          double height = (data['height'] ?? 0).toDouble();
          double weight = (data['weight'] ?? 0).toDouble();
          
          // Check stored preference
          _isMetric = data['useMetric'] ?? true;
          
          if (!_isMetric) {
            height = height / 2.54;     // cm to inches
            weight = weight * 2.20462;  // kg to lbs
          }
          
          _heightController.text = height.toStringAsFixed(1);
          _weightController.text = weight.toStringAsFixed(1);
          
          _activityLevel = data['activityLevel'] ?? 'sedentary';
          _weightGoal = data['weightGoal'] ?? 'maintain';
          _dietPreference = data['dietPreference'] ?? 'standard';
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading profile: $e')),
      );
    }
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState?.validate() ?? false) {
      try {
        // Convert measurements if needed
        double height = double.parse(_heightController.text);
        double weight = double.parse(_weightController.text);
        
        // If using imperial, convert to metric for storage
        if (!_isMetric) {
          height = height * 2.54;  // inches to cm
          weight = weight * 0.453592;  // lbs to kg
        }

        // Calculate goals using the current unit system
        final goals = CalorieCalculator.calculateGoals(
          gender: _gender,
          age: int.parse(_ageController.text),
          height: height,
          heightUnit: _isMetric ? 'cm' : 'in',
          weight: weight,
          weightUnit: _isMetric ? 'kg' : 'lbs',
          activityLevel: _activityLevel,
          weightGoal: _weightGoal,
          dietPreference: _dietPreference,
        );

        // Update user profile
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .update({
          'gender': _gender,
          'age': int.parse(_ageController.text),
          'height': height,  // Always store in metric
          'weight': weight,  // Always store in metric
          'activityLevel': _activityLevel,
          'weightGoal': _weightGoal,
          'dietPreference': _dietPreference,
          'useMetric': _isMetric,  // Store unit preference
          'goals': goals,
          'lastUpdated': FieldValue.serverTimestamp(),
        });

        // Log weight
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .collection('weight_logs')
            .add({
          'weight': weight,  // Store in metric
          'date': Timestamp.now(),
        });

        if (!mounted) return;
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving profile: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Get Started'),
        actions: [
          TextButton.icon(
            icon: Icon(_isMetric ? Icons.scale : Icons.straighten),
            label: Text(_isMetric ? 'Imperial' : 'Metric'),
            onPressed: () {
              setState(() {
                // Convert values when switching units
                try {
                  double? height = double.tryParse(_heightController.text);
                  double? weight = double.tryParse(_weightController.text);
                  
                  if (height != null && weight != null) {
                    if (_isMetric) {
                      // Converting from metric to imperial
                      height = height / 2.54;  // cm to inches
                      weight = weight * 2.20462;  // kg to lbs
                    } else {
                      // Converting from imperial to metric
                      height = height * 2.54;  // inches to cm
                      weight = weight * 0.453592;  // lbs to kg
                    }
                    
                    _heightController.text = height.toStringAsFixed(1);
                    _weightController.text = weight.toStringAsFixed(1);
                  }
                } catch (e) {
                  // If conversion fails, just clear the fields
                  _heightController.clear();
                  _weightController.clear();
                }
                
                _isMetric = !_isMetric;
              });
            },
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Stepper(
          currentStep: _currentStep,
          onStepContinue: () {
            if (_currentStep < 6) {
              setState(() => _currentStep++);
            } else {
              _submitForm();
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            }
          },
          steps: [
            _buildGenderStep(),
            _buildAgeStep(),
            _buildHeightStep(),
            _buildWeightStep(),
            _buildActivityStep(),
            _buildGoalStep(),
            _buildDietStep(),
          ],
        ),
      ),
    );
  }

  Step _buildGenderStep() {
    return Step(
      title: const Text('Gender'),
      content: Column(
        children: [
          RadioListTile<String>(
            title: const Text('Male'),
            value: 'male',
            groupValue: _gender,
            onChanged: (value) => setState(() => _gender = value!),
          ),
          RadioListTile<String>(
            title: const Text('Female'),
            value: 'female',
            groupValue: _gender,
            onChanged: (value) => setState(() => _gender = value!),
          ),
        ],
      ),
      isActive: _currentStep >= 0,
    );
  }

  Step _buildAgeStep() {
    return Step(
      title: const Text('Age'),
      content: TextFormField(
        controller: _ageController,
        decoration: const InputDecoration(
          labelText: 'Age',
          hintText: 'Enter your age',
          suffixText: 'years',
        ),
        keyboardType: TextInputType.number,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your age';
          }
          final age = int.tryParse(value);
          if (age == null) return 'Please enter a valid number';
          if (age < 15 || age > 120) {
            return 'Please enter a valid age between 15 and 120';
          }
          return null;
        },
      ),
      isActive: _currentStep >= 1,
    );
  }

  Step _buildHeightStep() {
    String label = _isMetric ? 'cm' : 'inches';
    String hint = _isMetric ? 'Enter your height in centimeters' : 'Enter your height in inches';
    
    return Step(
      title: const Text('Height'),
      content: TextFormField(
        controller: _heightController,
        decoration: InputDecoration(
          labelText: 'Height',
          hintText: hint,
          suffixText: label,
        ),
        keyboardType: TextInputType.number,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your height';
          }
          final height = double.tryParse(value);
          if (height == null) return 'Please enter a valid number';
          
          if (_isMetric) {
            if (height < 100 || height > 300) {
              return 'Please enter a valid height between 100 and 300 cm';
            }
          } else {
            if (height < 36 || height > 120) {
              return 'Please enter a valid height between 36 and 120 inches';
            }
          }
          return null;
        },
      ),
      isActive: _currentStep >= 2,
    );
  }

  Step _buildWeightStep() {
    String label = _isMetric ? 'kg' : 'lbs';
    String hint = _isMetric ? 'Enter your weight in kilograms' : 'Enter your weight in pounds';
    
    return Step(
      title: const Text('Weight'),
      content: TextFormField(
        controller: _weightController,
        decoration: InputDecoration(
          labelText: 'Weight',
          hintText: hint,
          suffixText: label,
        ),
        keyboardType: TextInputType.number,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your weight';
          }
          final weight = double.tryParse(value);
          if (weight == null) return 'Please enter a valid number';
          
          if (_isMetric) {
            if (weight < 30 || weight > 300) {
              return 'Please enter a valid weight between 30 and 300 kg';
            }
          } else {
            if (weight < 66 || weight > 660) {
              return 'Please enter a valid weight between 66 and 660 lbs';
            }
          }
          return null;
        },
      ),
      isActive: _currentStep >= 3,
    );
  }

  Step _buildActivityStep() {
    return Step(
      title: const Text('Activity Level'),
      content: Column(
        children: activityLevels.entries.map((entry) {
          return RadioListTile<String>(
            title: Text(entry.value),
            value: entry.key,
            groupValue: _activityLevel,
            onChanged: (value) => setState(() => _activityLevel = value!),
          );
        }).toList(),
      ),
      isActive: _currentStep >= 4,
    );
  }

  Step _buildGoalStep() {
    return Step(
      title: const Text('Goal'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'What is your weight goal?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...weightGoals.entries.map((entry) {
            return RadioListTile<String>(
              title: Text(entry.value),
              subtitle: Text(_calculateWeeklyChange(entry.key)),
              value: entry.key,
              groupValue: _weightGoal,
              onChanged: (value) => setState(() => _weightGoal = value!),
            );
          }),
        ],
      ),
      isActive: _currentStep >= 5,
    );
  }

  Step _buildDietStep() {
    return Step(
      title: const Text('Diet Preference'),
      content: Column(
        children: dietPreferences.entries.map((entry) {
          return RadioListTile<String>(
            title: Text(entry.value),
            value: entry.key,
            groupValue: _dietPreference,
            onChanged: (value) => setState(() => _dietPreference = value!),
          );
        }).toList(),
      ),
      isActive: _currentStep >= 6,
    );
  }

  String _calculateWeeklyChange(String goal) {
    double weeklyChange = switch (goal) {
      'lose' => -0.5,
      'slow_lose' => -0.25,
      'slow_gain' => 0.25,
      'gain' => 0.5,
      _ => 0.0,
    };
    
    if (weeklyChange == 0) return 'Maintain current weight';
    String direction = weeklyChange > 0 ? 'gain' : 'lose';
    
    // Convert the weekly change to pounds if using imperial
    if (!_isMetric) {
      weeklyChange = weeklyChange * 2.20462;
    }
    
    return 'Target: ${weeklyChange.abs().toStringAsFixed(1)} ${_isMetric ? 'kg' : 'lbs'} per week $direction';
  }
}