
import 'dart:math';
import 'package:amur/pages/food_search_page.dart';
import 'package:amur/services/streak_services.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'water_intake_card.dart';

// Exercise model
class Exercise {
  final String name;
  final int sets;
  final int reps;
  final double weight;

  Exercise({
    required this.name,
    required this.sets,
    required this.reps,
    required this.weight,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'sets': sets,
      'reps': reps,
      'weight': weight,
    };
  }
}

// Calorie Pie Chart
class CaloriePieChart extends CustomPainter {
  final double totalCalories;
  final double consumedCalories;
  final double burnedCalories;
  final bool isDarkMode;

  CaloriePieChart({
    required this.totalCalories,
    required this.consumedCalories,
    required this.burnedCalories,
    required this.isDarkMode,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.4;
    const startAngle = -pi / 2;

    // Colors for dark and light modes
    final backgroundColor = isDarkMode 
        ? Colors.white.withOpacity(0.1)
        : Colors.grey.shade200;
    
    final consumedColor = isDarkMode
        ? const Color(0xFF8E42E8)  // Brighter purple in dark mode
        : const Color(0xFF7412E3);  // Darker purple in light mode
    
    final burnedColor = isDarkMode
        ? const Color(0xFF4CAF50).withOpacity(0.9)
        : const Color(0xFF2E7D32);

    // Draw background (remaining calories)
    final remainingPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, remainingPaint);

    // Draw consumed calories
    if (consumedCalories > 0) {
      final consumedAngle = (consumedCalories / totalCalories) * 2 * pi;
      final consumedPaint = Paint()
        ..color = consumedColor
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        consumedAngle,
        true,
        consumedPaint,
      );
    }

    // Draw burned calories
    if (burnedCalories > 0) {
      final burnedAngle = (burnedCalories / totalCalories) * 2 * pi;
      final burnedPaint = Paint()
        ..color = burnedColor
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle + ((consumedCalories / totalCalories) * 2 * pi),
        burnedAngle,
        true,
        burnedPaint,
      );
    }

    // Draw center hole with white or dark background
    final centerPaint = Paint()
      ..color = isDarkMode ? const Color(0xFF1A1632) : Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.6, centerPaint);

    // Draw border
    final borderPaint = Paint()
      ..color = isDarkMode ? Colors.white.withOpacity(0.1) : Colors.grey.shade300
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius, borderPaint);
  }

  @override
  bool shouldRepaint(CaloriePieChart oldDelegate) {
    return oldDelegate.totalCalories != totalCalories ||
           oldDelegate.consumedCalories != consumedCalories ||
           oldDelegate.burnedCalories != burnedCalories ||
           oldDelegate.isDarkMode != isDarkMode;
  }
}
// ... continuing fitness_widgets.dart

// Add Meal Form
class AddMealForm extends StatefulWidget {
  final String userId;

  const AddMealForm({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  _AddMealFormState createState() => _AddMealFormState();
}

class _AddMealFormState extends State<AddMealForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  void _submitMeal() async {
    if (_formKey.currentState?.validate() ?? false) {
      try {
        await FirebaseFirestore.instance.collection('meals').add({
          'userId': widget.userId,
          'name': _nameController.text,
          'calories': double.parse(_caloriesController.text),
          'protein': double.parse(_proteinController.text),
          'carbs': double.parse(_carbsController.text),
          'fat': double.parse(_fatController.text),
          'timestamp': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding meal: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Meal Name'),
              validator: (value) =>
                  value?.isEmpty ?? true ? 'Please enter a meal name' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _caloriesController,
                    decoration: const InputDecoration(labelText: 'Calories'),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        value?.isEmpty ?? true ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _proteinController,
                    decoration: const InputDecoration(labelText: 'Protein (g)'),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        value?.isEmpty ?? true ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _carbsController,
                    decoration: const InputDecoration(labelText: 'Carbs (g)'),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        value?.isEmpty ?? true ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _fatController,
                    decoration: const InputDecoration(labelText: 'Fat (g)'),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        value?.isEmpty ?? true ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submitMeal,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              child: const Text('Add Meal'),
            ),
          ],
        ),
      ),
    );
  }
}

// Add Workout Form
class AddWorkoutForm extends StatefulWidget {
  final String userId;

  const AddWorkoutForm({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  _AddWorkoutFormState createState() => _AddWorkoutFormState();
}

class _AddWorkoutFormState extends State<AddWorkoutForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _durationController = TextEditingController();
  final _caloriesController = TextEditingController();
  String _workoutType = 'cardio';
  List<Exercise> _exercises = [];

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }

  Widget _buildExerciseCard(Exercise exercise) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        title: Text(exercise.name),
        subtitle: Text(
          '${exercise.sets} sets × ${exercise.reps} reps @ ${exercise.weight}kg',
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete),
          onPressed: () {
            setState(() {
              _exercises.remove(exercise);
            });
          },
        ),
      ),
    );
  }

  void _showAddExerciseDialog() async {
    final exercise = await showDialog<Exercise>(
      context: context,
      builder: (context) => _AddExerciseDialog(),
    );

    if (exercise != null) {
      setState(() {
        _exercises.add(exercise);
      });
    }
  }

  void _submitWorkout() async {
    if (_formKey.currentState?.validate() ?? false) {
      try {
        await FirebaseFirestore.instance.collection('workouts').add({
          'userId': widget.userId,
          'name': _nameController.text,
          'type': _workoutType,
          'duration': int.parse(_durationController.text),
          'caloriesBurned': double.parse(_caloriesController.text),
          'exercises': _exercises.map((e) => e.toMap()).toList(),
          'timestamp': FieldValue.serverTimestamp(),
        });
        
        await StreakService().updateActivityAndStreak(widget.userId);

        if (mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding workout: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Workout Name'),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Please enter a workout name' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _durationController,
                      decoration: const InputDecoration(labelText: 'Duration (min)'),
                      keyboardType: TextInputType.number,
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _caloriesController,
                      decoration: const InputDecoration(labelText: 'Calories Burned'),
                      keyboardType: TextInputType.number,
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _workoutType,
                decoration: const InputDecoration(labelText: 'Workout Type'),
                items: ['cardio', 'strength', 'flexibility', 'sports']
                    .map((type) => DropdownMenuItem(
                          value: type,
                          child: Text(type[0].toUpperCase() + type.substring(1)),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _workoutType = value!;
                  });
                },
              ),
              if (_workoutType == 'strength') ...[
                const SizedBox(height: 16),
                ..._exercises.map((exercise) => _buildExerciseCard(exercise)),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add Exercise'),
                  onPressed: _showAddExerciseDialog,
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _submitWorkout,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: const Text('Add Workout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// ... continuing fitness_widgets.dart

class _AddExerciseDialog extends StatefulWidget {
  @override
  _AddExerciseDialogState createState() => _AddExerciseDialogState();
}

class _AddExerciseDialogState extends State<_AddExerciseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _setsController = TextEditingController();
  final _repsController = TextEditingController();
  final _weightController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _setsController.dispose();
    _repsController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Exercise'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Exercise Name'),
              validator: (value) =>
                  value?.isEmpty ?? true ? 'Please enter an exercise name' : null,
            ),
            TextFormField(
              controller: _setsController,
              decoration: const InputDecoration(labelText: 'Sets'),
              keyboardType: TextInputType.number,
              validator: (value) =>
                  value?.isEmpty ?? true ? 'Required' : null,
            ),
            TextFormField(
              controller: _repsController,
              decoration: const InputDecoration(labelText: 'Reps'),
              keyboardType: TextInputType.number,
              validator: (value) =>
                  value?.isEmpty ?? true ? 'Required' : null,
            ),
            TextFormField(
              controller: _weightController,
              decoration: const InputDecoration(labelText: 'Weight (kg)'),
              keyboardType: TextInputType.number,
              validator: (value) =>
                  value?.isEmpty ?? true ? 'Required' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.pop(
                context,
                Exercise(
                  name: _nameController.text,
                  sets: int.parse(_setsController.text),
                  reps: int.parse(_repsController.text),
                  weight: double.parse(_weightController.text),
                ),
              );
            }
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class WorkoutsTab extends StatelessWidget {
  final String userId;

  const WorkoutsTab({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('workouts')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        var workouts = snapshot.data!.docs;
        if (workouts.isEmpty) {
          return const Center(child: Text('No workouts logged yet'));
        }

        return ListView.builder(
          itemCount: workouts.length,
          itemBuilder: (context, index) {
            var workout = workouts[index].data() as Map<String, dynamic>;
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                leading: const Icon(Icons.fitness_center),
                title: Text(workout['name'] ?? 'Unnamed workout'),
                subtitle: Text(
                  '${workout['duration']} min • ${workout['caloriesBurned']} cal burned',
                ),
                trailing: Text(
                  DateFormat.yMMMd().add_jm().format(
                    (workout['timestamp'] as Timestamp).toDate(),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class MealsTab extends StatefulWidget {
  final String userId;

  const MealsTab({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  _MealsTabState createState() => _MealsTabState();
}

class _MealsTabState extends State<MealsTab> {
  DateTime selectedDate = DateTime.now();
  bool hasError = false;
  String errorMessage = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Date Selector
        Card(
          margin: const EdgeInsets.all(8),
          child: ListTile(
            leading: const Icon(Icons.calendar_today),
            title: Text(DateFormat.yMMMd().format(selectedDate)),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _selectDate(context),
            ),
          ),
        ),

        // Meals List
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _getMealsForDate(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text('Error: ${snapshot.error}'),
                    ],
                  ),
                );
              }

              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              var meals = snapshot.data!.docs;

              if (meals.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('No meals logged for this date'),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Add Meal'),
                        onPressed: () => _addMeal(context),
                      ),
                    ],
                  ),
                );
              }

              // Group meals by type
              final mealsByType = {
                'Breakfast': <QueryDocumentSnapshot>[],
                'Lunch': <QueryDocumentSnapshot>[],
                'Dinner': <QueryDocumentSnapshot>[],
                'Snack': <QueryDocumentSnapshot>[],
              };

              for (var meal in meals) {
                final data = meal.data() as Map<String, dynamic>;
                final type = data['mealType'] ?? 'Snack';
                mealsByType[type]?.add(meal);
              }

              return ListView(
                children: [
                  _buildMealTypeSection('Breakfast', mealsByType['Breakfast']!),
                  _buildMealTypeSection('Lunch', mealsByType['Lunch']!),
                  _buildMealTypeSection('Dinner', mealsByType['Dinner']!),
                  _buildMealTypeSection('Snack', mealsByType['Snack']!),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMealTypeSection(String mealType, List<QueryDocumentSnapshot> meals) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            mealType,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (meals.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Text('No meals logged'),
          )
        else
          ...meals.map((meal) {
            final data = meal.data() as Map<String, dynamic>;
            return ListTile(
              title: Text(data['name'] ?? 'Unnamed meal'),
              subtitle: Text(
                '${data['calories']} cal • P: ${data['protein']}g • '
                'C: ${data['carbs']}g • F: ${data['fat']}g',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => _deleteMeal(meal.id),
              ),
            );
          }),
        const Divider(),
      ],
    );
  }

  Stream<QuerySnapshot> _getMealsForDate() {
    final startOfDay = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return FirebaseFirestore.instance
        .collection('food_entries')
        .where('userId', isEqualTo: widget.userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('date', isLessThan: Timestamp.fromDate(endOfDay))
        .orderBy('date', descending: true)
        .snapshots();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  void _addMeal(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FoodSearchPage(
          userId: widget.userId,
          initialDate: selectedDate,
          initialMealType: _getDefaultMealType(),
        ),
      ),
    );
  }

  String _getDefaultMealType() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Breakfast';
    if (hour < 15) return 'Lunch';
    if (hour < 18) return 'Snack';
    return 'Dinner';
  }

  Future<void> _deleteMeal(String mealId) async {
    try {
      await FirebaseFirestore.instance
          .collection('food_entries')
          .doc(mealId)
          .delete();
    } catch (e) {
      setState(() {
        hasError = true;
        errorMessage = e.toString();
      });
    }
  }
}
// ... continuing fitness_widgets.dart

class OverviewTab extends StatefulWidget {
  final String userId;

  const OverviewTab({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  _OverviewTabState createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  DateTime selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date Selector
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_today),
              title: Text(DateFormat.yMMMd().format(selectedDate)),
              trailing: IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _selectDate(context),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Nutrition Overview
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(widget.userId)
                .snapshots(),
            builder: (context, userSnapshot) {
              if (!userSnapshot.hasData) {
                return const CircularProgressIndicator();
              }

              final userData = userSnapshot.data!.data() as Map<String, dynamic>;
              final goals = userData['goals'] as Map<String, dynamic>? ?? {
                'calories': 2000,
                'protein': 150,
                'carbs': 200,
                'fat': 67,
                'waterIntake': 2000,
              };

              return StreamBuilder<List<double>>(
                stream: _getDailyTotals(),
                builder: (context, totalsSnapshot) {
                  if (!totalsSnapshot.hasData) {
                    return const CircularProgressIndicator();
                  }

                  final caloriesConsumed = totalsSnapshot.data![0];
                  final caloriesBurned = totalsSnapshot.data![1];
                  final remaining = goals['calories'] - caloriesConsumed + caloriesBurned;

                  return Column(
                    children: [
                      // Calories Overview Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Text(
                                'Daily Goals',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                height: 200,
                                width: 200,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    CustomPaint(
                                      painter: CaloriePieChart(
                                        totalCalories: goals['calories'].toDouble(),
                                        consumedCalories: caloriesConsumed,
                                        burnedCalories: caloriesBurned,
                                        isDarkMode: Theme.of(context).brightness == Brightness.dark,
                                      ),
                                      size: const Size(200, 200),
                                    ),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          remaining.toInt().toString(),
                                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const Text(
                                          'Calories\nRemaining',
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Macronutrients Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Macronutrients',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 16),
                              _buildNutrientProgress(
                                'Protein',
                                totalsSnapshot.data![2],
                                goals['protein'].toDouble(),
                                Colors.green,
                              ),
                              const SizedBox(height: 8),
                              _buildNutrientProgress(
                                'Carbs',
                                totalsSnapshot.data![3],
                                goals['carbs'].toDouble(),
                                Colors.orange,
                              ),
                              const SizedBox(height: 8),
                              _buildNutrientProgress(
                                'Fat',
                                totalsSnapshot.data![4],
                                goals['fat'].toDouble(),
                                Colors.red,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Water Intake Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Water Intake',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 16),
                              WaterIntakeCard(userId: widget.userId),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),

          // Today's Summary
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    "Today's Summary",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                _buildMealsSummary(),
                _buildWorkoutsSummary(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutrientProgress(String label, double current, double goal, Color color, {String unit = 'g'}) {
    final progress = goal > 0 ? (current / goal).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text('${current.toInt()}/${goal.toInt()} $unit'),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.grey[200],
          color: color,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  Stream<List<double>> _getDailyTotals() {
    final startOfDay = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return Stream.periodic(const Duration(seconds: 1)).asyncMap((_) async {
      final mealsSnapshot = await FirebaseFirestore.instance
          .collection('food_entries')
          .where('userId', isEqualTo: widget.userId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      final workoutsSnapshot = await FirebaseFirestore.instance
          .collection('workouts')
          .where('userId', isEqualTo: widget.userId)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      var totals = {
        'calories': 0.0,
        'caloriesBurned': 0.0,
        'protein': 0.0,
        'carbs': 0.0,
        'fat': 0.0,
        'water': 0.0,
      };

      for (var doc in mealsSnapshot.docs) {
        final data = doc.data();
        totals['calories'] = (totals['calories'] ?? 0) + (data['calories'] ?? 0).toDouble();
        totals['protein'] = (totals['protein'] ?? 0) + (data['protein'] ?? 0).toDouble();
        totals['carbs'] = (totals['carbs'] ?? 0) + (data['carbs'] ?? 0).toDouble();
        totals['fat'] = (totals['fat'] ?? 0) + (data['fat'] ?? 0).toDouble();
        totals['water'] = (totals['water'] ?? 0) + (data['water'] ?? 0).toDouble();
      }

      for (var doc in workoutsSnapshot.docs) {
        final data = doc.data();
        totals['caloriesBurned'] = (totals['caloriesBurned'] ?? 0) + (data['caloriesBurned'] ?? 0).toDouble();
      }

      return [
        totals['calories']!,
        totals['caloriesBurned']!,
        totals['protein']!,
        totals['carbs']!,
        totals['fat']!,
        totals['water']!,
      ];
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Widget _buildMealsSummary() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getMealsForDate(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final meals = snapshot.data!.docs;
        if (meals.isEmpty) {
          return const ListTile(
            leading: Icon(Icons.restaurant),
            title: Text('No meals logged today'),
          );
        }

        return Column(
          children: meals.map((meal) {
            final data = meal.data() as Map<String, dynamic>;
            return ListTile(
              leading: const Icon(Icons.restaurant),
              title: Text(data['name'] ?? 'Unnamed meal'),
              subtitle: Text('${data['calories']} calories'),
              trailing: Text(data['mealType'] ?? ''),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildWorkoutsSummary() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getWorkoutsForDate(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final workouts = snapshot.data!.docs;
        if (workouts.isEmpty) {
          return const ListTile(
            leading: Icon(Icons.fitness_center),
            title: Text('No workouts logged today'),
          );
        }

        return Column(
          children: workouts.map((workout) {
            final data = workout.data() as Map<String, dynamic>;
            return ListTile(
              leading: const Icon(Icons.fitness_center),
              title: Text(data['name'] ?? 'Unnamed workout'),
              subtitle: Text('${data['caloriesBurned']} calories burned'),
            );
          }).toList(),
        );
      },
    );
  }

  Stream<QuerySnapshot> _getMealsForDate() {
    final startOfDay = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return FirebaseFirestore.instance
        .collection('food_entries')
        .where('userId', isEqualTo: widget.userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('date', isLessThan: Timestamp.fromDate(endOfDay))
        .orderBy('date', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> _getWorkoutsForDate() {
    final startOfDay = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return FirebaseFirestore.instance
        .collection('workouts')
        .where('userId', isEqualTo: widget.userId)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay))
        .snapshots();
  }
}