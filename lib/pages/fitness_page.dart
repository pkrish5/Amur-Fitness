// lib/pages/fitness_page.dart
import 'package:amur/pages/food_search_page.dart';
import 'package:amur/pages/workout/custom_workout_page.dart';
import 'package:amur/widgets/water_tracking_dialog.dart';
import 'package:amur/widgets/workout/active_workout_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../widgets/daily_overview_card.dart';
import '../widgets/workout/workout_schedule.dart';
import '../widgets/workout/workout_summary_card.dart';
import '../widgets/workout/strength_progress.dart';
import '../widgets/workout/volume_progress_card.dart';
import '../widgets/workout/consistency_card.dart';
import '../services/daily_tracking.dart';
import '../widgets/workout/workout_summary_card.dart';



class FitnessPage extends StatefulWidget {
  final String? userId;  // Make it optional by adding ?

  const FitnessPage({
    Key? key,
    this.userId,  // Remove 'required'
  }) : super(key: key);

  @override
  State<FitnessPage> createState() => _FitnessPageState();
}

class _FitnessPageState extends State<FitnessPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final user = FirebaseAuth.instance.currentUser;
  DateTime selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initializeUserProfile();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initializeUserProfile() async {
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .get();

      if (!userDoc.exists) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .set({
          'dailyCalorieGoal': 2000,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }
  }

Widget _buildOverviewTab() {
  final userId = FirebaseAuth.instance.currentUser?.uid;
  if (userId == null) return const Center(child: Text('Please sign in'));

  return RefreshIndicator(
    onRefresh: () async {
      setState(() {});
    },
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [SizedBox(
  height: 200,
  child: PageView(
    children: [
      CalorieSummaryWidget(),
      MacroBreakdownWidget(),
    ],
  ),
),
const SizedBox(height: 16),
          const SizedBox(height: 16),
          DailyOverviewCard(
            userId: userId,
            selectedDate: selectedDate,
            onDateSelect: () async {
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
            },
          ),
          const SizedBox(height: 16),
          WorkoutScheduleCard(
            userId: userId,
            onEdit: () {
              Navigator.pushNamed(context, '/setup-split');
            },
          ),
          const SizedBox(height: 16),
          WorkoutSummaryCard(
            userId: userId,
            selectedDate: selectedDate,
          ),
        ],
      ),
    ),
  );
}


Widget _buildProgressTab() {
  return SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StrengthProgressCard(
          userId: widget.userId ?? FirebaseAuth.instance.currentUser?.uid ?? '',
        ),
        const SizedBox(height: 16),
        VolumeProgressCard(
          userId: widget.userId ?? FirebaseAuth.instance.currentUser?.uid ?? '',
        ),
        const SizedBox(height: 16),
        ConsistencyCard(
          userId: widget.userId ?? FirebaseAuth.instance.currentUser?.uid ?? '',
        ),
      ],
    ),
  );
}

// Add navigation to workout split setup

  Widget _buildNutritionTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Meal Log
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                title: const Text('Today\'s Meals'),
                trailing: IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _showMealForm(context),
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: _getMealsStream(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final meals = snapshot.data!.docs;
                  if (meals.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No meals logged today'),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: meals.length,
                    itemBuilder: (context, index) {
                      final meal = meals[index].data() as Map<String, dynamic>;
                      return _buildMealTile(meal, meals[index].id);
                    },
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        
        // Nutrition Goals Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nutrition Goals',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                _buildNutritionGoals(),
              ],
            ),
          ),
        ),
      ],
    );
  }
Widget _buildNutritionGoals() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final goals = userData['goals'] as Map<String, dynamic>? ?? {
          'calories': 2000,
          'protein': 150,
          'carbs': 200,
          'fat': 67,
        };

        return ListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildGoalRow('Calories', goals['calories'].toString(), 'kcal'),
            _buildGoalRow('Protein', goals['protein'].toString(), 'g'),
            _buildGoalRow('Carbs', goals['carbs'].toString(), 'g'),
            _buildGoalRow('Fat', goals['fat'].toString(), 'g'),
          ],
        );
      },
    );
  }

  Widget _buildGoalRow(String label, String value, String unit) {
    return ListTile(
      title: Text(label),
      trailing: Text('$value $unit'),
    );
  }

  void _resumeWorkout(String workoutId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ActiveWorkoutPage(
          userId: user!.uid,
          workoutId: workoutId,
          splitDay: 'Resumed Workout',
        ),
      ),
    );
  }

  void _editWorkoutSchedule() {
    // TODO: Implement workout schedule editor
    showDialog(
      context: context,
      builder: (context) => const AlertDialog(
        title: Text('Coming Soon'),
        content: Text('Workout schedule editor coming soon!'),
      ),
    );
  }

  Widget _buildWorkoutSchedule() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('workout_splits')
          .doc('current')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.data!.exists) {
          return const Center(
            child: Text('No workout schedule set'),
          );
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final schedule = data['schedule'] as Map<String, dynamic>? ?? {};

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 7,
          itemBuilder: (context, index) {
            final day = _getDayName(index);
            final workout = schedule[day.toLowerCase()] as Map<String, dynamic>?;
            
            return ListTile(
              title: Text(day),
              subtitle: Text(workout?['name'] ?? 'Rest Day'),
            );
          },
        );
      },
    );
  }

  String _getDayName(int index) {
    return [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][index];
  }

  void _showMeasurementForm() {
    // TODO: Implement measurement form
    showDialog(
      context: context,
      builder: (context) => const AlertDialog(
        title: Text('Coming Soon'),
        content: Text('Body measurement tracking coming soon!'),
      ),
    );
  }

  Widget _buildMeasurementsChart() {
    // TODO: Implement measurements chart
    return const Center(
      child: Text('Measurements chart coming soon!'),
    );
  }

  Future<void> _deleteMeal(String mealId) async {
    try {
      await FirebaseFirestore.instance
          .collection('food_entries')
          .doc(mealId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Meal deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting meal: $e')),
        );
      }
    }
  }

  void _showWorkoutDetails(Map<String, dynamic> workout) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workout['splitDay'] ?? 'Workout Details',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                _buildWorkoutStats(workout),
                const SizedBox(height: 16),
                _buildExerciseList(workout['exercises'] as List<dynamic>? ?? []),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWorkoutStats(Map<String, dynamic> workout) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStat(
              'Duration',
              '${workout['duration'] ?? 0} min',
              Icons.timer,
            ),
            _buildStat(
              'Calories',
              '${workout['caloriesBurned'] ?? 0}',
              Icons.local_fire_department,
            ),
            _buildStat(
              'Exercises',
              '${(workout['exercises'] as List?)?.length ?? 0}',
              Icons.fitness_center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _buildExerciseList(List<dynamic> exercises) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: exercises.length,
      itemBuilder: (context, index) {
        final exercise = exercises[index] as Map<String, dynamic>;
        return ListTile(
          title: Text(exercise['name'] ?? 'Unknown Exercise'),
          subtitle: Text(
            'Sets: ${exercise['sets']?.length ?? 0}',
          ),
        );
      },
    );
  }
  Widget _buildWorkoutsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Active Workout Card (if any)
        StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('active_workouts')
              .doc(user!.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasData && snapshot.data!.exists) {
              final activeWorkout = snapshot.data!.data() as Map<String, dynamic>;
              return Card(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.fitness_center),
                  ),
                  title: Text(activeWorkout['name'] ?? 'Current Workout'),
                  subtitle: Text('Started ${_formatDuration(
                    DateTime.now().difference(
                      (activeWorkout['startTime'] as Timestamp).toDate(),
                    ),
                  )} ago'),
                  trailing: ElevatedButton(
                    onPressed: () => _resumeWorkout(activeWorkout['id']),
                    child: const Text('Resume'),
                  ),
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),

        // Workout Schedule Card
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                title: const Text('Workout Schedule'),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _editWorkoutSchedule(),
                ),
              ),
              _buildWorkoutSchedule(),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Recent Workouts
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ListTile(
                title: Text('Recent Workouts'),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: _getWorkoutsStream(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final workouts = snapshot.data!.docs;
                  if (workouts.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No recent workouts'),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: workouts.length,
                    itemBuilder: (context, index) {
                      final workout = workouts[index].data() as Map<String, dynamic>;
                      return _buildWorkoutTile(workout);
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  

  Stream<QuerySnapshot> _getMealsStream() {
    return FirebaseFirestore.instance
        .collection('food_entries')
        .where('userId', isEqualTo: user!.uid)
        .where('date', isGreaterThanOrEqualTo: DateTime(
          selectedDate.year,
          selectedDate.month,
          selectedDate.day,
        ))
        .where('date', isLessThan: DateTime(
          selectedDate.year,
          selectedDate.month,
          selectedDate.day + 1,
        ))
        .snapshots();
  }

  Stream<QuerySnapshot> _getWorkoutsStream() {
    return FirebaseFirestore.instance
        .collection('workouts')
        .where('userId', isEqualTo: user!.uid)
        .orderBy('timestamp', descending: true)
        .limit(5)
        .snapshots();
  }

  Widget _buildMealTile(Map<String, dynamic> meal, String mealId) {
    return ListTile(
      title: Text(meal['name']),
      subtitle: Text(
        '${meal['calories']} cal • P: ${meal['protein']}g • '
        'C: ${meal['carbs']}g • F: ${meal['fat']}g',
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete),
        onPressed: () => _deleteMeal(mealId),
      ),
    );
  }

  Widget _buildWorkoutTile(Map<String, dynamic> workout) {
    final timestamp = (workout['timestamp'] as Timestamp).toDate();
    return ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.fitness_center),
      ),
      title: Text(workout['splitDay'] ?? 'Workout'),
      subtitle: Text(
        '${workout['duration']} min • ${workout['caloriesBurned']} cal',
      ),
      trailing: Text(
        _formatTimestamp(timestamp),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      onTap: () => _showWorkoutDetails(workout),
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Entry'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.restaurant),
              title: const Text('Log Meal'),
              onTap: () {
                Navigator.pop(context);
                _showMealForm(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.water_drop),
              title: const Text('Log Water'),
              onTap: () {
                Navigator.pop(context);
                _showWaterForm(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.fitness_center),
              title: const Text('Start Workout'),
              onTap: () {
                Navigator.pop(context);
                _startNewWorkout();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showMealForm(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FoodSearchPage(
          userId: user!.uid,
          initialDate: selectedDate,
          initialMealType: _getDefaultMealType(),
        ),
      ),
    );
  }

  void _showWaterForm(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => WaterTrackingDialog(userId: user!.uid),
    );
  }
void _startNewWorkout() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to start a workout')),
      );
    }
    return;
  }

  // First create the custom workout
  final workoutId = await Navigator.push<String>(
    context,
    MaterialPageRoute(
      builder: (context) => CustomWorkoutPage(
        userId: user.uid,  // Use user.uid instead of userId
      ),
    ),
  );

  // If workout was created successfully, start it
  if (workoutId != null && mounted) {
    Navigator.push(
      context, 
      MaterialPageRoute(
        builder: (context) => ActiveWorkoutPage(
          userId: user.uid,  // Use user.uid instead of userId
          workoutId: workoutId,
          splitDay: 'Custom Workout',
        ),
      ),
    );
  }
}
  String _getDefaultMealType() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Breakfast';
    if (hour < 15) return 'Lunch';
    if (hour < 18) return 'Snack';
    return 'Dinner';
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    if (timestamp.year == now.year &&
        timestamp.month == now.month &&
        timestamp.day == now.day) {
      return 'Today ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    }
    return '${timestamp.day}/${timestamp.month} ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    }
    return '${duration.inMinutes}m';
  }

  @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('Fitness Tracker'),
      bottom: TabBar(
        controller: _tabController,
        tabs: const [
          Tab(text: 'Overview'),
          Tab(text: 'Nutrition'),
          Tab(text: 'Workouts'),
          Tab(text: 'Progress'),
        ],
        isScrollable: false,  // This ensures tabs don't scroll
        labelColor: Colors.deepPurpleAccent,  // Makes selected tab text white
        unselectedLabelColor: Colors.deepPurpleAccent.withOpacity(0.7), // Makes unselected tabs slightly transparent
        indicatorColor: Colors.deepPurpleAccent, // Makes the selected tab indicator white
      ),
    ),
    body: TabBarView(
      controller: _tabController,
      physics: const NeverScrollableScrollPhysics(),  // Prevents swiping between tabs
      children: [
        _buildOverviewTab(),
        _buildNutritionTab(),
        _buildWorkoutsTab(), 
        _buildProgressTab(),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: () => _showAddDialog(context),
      child: const Icon(Icons.add),
    ),
  );
}

}
class CalorieSummaryWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '549 Remaining',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text('Remaining = Goal - Food + Exercise'),
        ],
      ),
    );
  }
}

class MacroBreakdownWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          MacroIndicator(
            label: 'Carbs',
            consumed: 244,
            goal: 276,
            color: Colors.blue,
          ),
          MacroIndicator(
            label: 'Fat',
            consumed: 25,
            goal: 73,
            color: Colors.purple,
          ),
          MacroIndicator(
            label: 'Protein',
            consumed: 61,
            goal: 111,
            color: Colors.orange,
          ),
        ],
      ),
    );
  }
}

class MacroIndicator extends StatelessWidget {
  final String label;
  final int consumed;
  final int goal;
  final Color color;

  MacroIndicator({
    required this.label,
    required this.consumed,
    required this.goal,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label),
        SizedBox(height: 8),
        CircularProgressIndicator(
          value: consumed / goal,
          color: color,
          backgroundColor: Colors.grey.shade300,
        ),
        SizedBox(height: 8),
        Text('$consumed/$goal g'),
      ],
    );
  }
}
