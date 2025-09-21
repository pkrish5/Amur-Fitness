// lib/widgets/daily_tracking.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class DailyTrackingCard extends StatelessWidget {
  final String userId;
  final DateTime selectedDate;

  const DailyTrackingCard({
    Key? key,
    required this.userId,
    required this.selectedDate,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, userSnapshot) {
        if (userSnapshot.hasError) {
          return const Center(child: Text('Error loading user data.'));
        }
        if (!userSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final userData = userSnapshot.data!.data() as Map<String, dynamic>;
        final dailyCalorieGoal = userData['dailyCalorieGoal'] ?? 2000;

        return StreamBuilder<QuerySnapshot>(
          stream: _getDailyMealsStream(),
          builder: (context, mealsSnapshot) {
            if (mealsSnapshot.hasError) {
              return Center(
                child: Text('Error loading meals: ${mealsSnapshot.error}'),
              );
            }
            if (!mealsSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final meals = mealsSnapshot.data!.docs;

            return StreamBuilder<QuerySnapshot>(
              stream: _getDailyWorkoutsStream(),
              builder: (context, workoutsSnapshot) {
                if (workoutsSnapshot.hasError) {
                  return Center(
                    child: Text('Error loading workouts: ${workoutsSnapshot.error}'),
                  );
                }
                if (!workoutsSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final workouts = workoutsSnapshot.data!.docs;

                // Calculate calories
                final caloriesConsumed = _calculateCaloriesConsumed(meals);
                final caloriesBurned = _calculateCaloriesBurned(workouts);
                final remainingCalories = dailyCalorieGoal - caloriesConsumed + caloriesBurned;

                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.all(8),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateFormat.yMMMd().format(selectedDate),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            IconButton(
                              icon: const Icon(Icons.calendar_today),
                              onPressed: () => _selectDate(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildProgressBar(
                          context,
                          caloriesConsumed,
                          caloriesBurned,
                          dailyCalorieGoal,
                        ),
                        const SizedBox(height: 16),
                        _buildCalorieStats(
                          context,
                          caloriesConsumed,
                          caloriesBurned,
                          remainingCalories,
                          dailyCalorieGoal,
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Stream<QuerySnapshot> _getDailyMealsStream() {
    final startOfDay = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    print('Fetching meals for user: $userId from $startOfDay to $endOfDay');

    return FirebaseFirestore.instance
        .collection('meals')
        .where('userId', isEqualTo: userId)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay))
        .snapshots();
  }

  Stream<QuerySnapshot> _getDailyWorkoutsStream() {
    final startOfDay = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return FirebaseFirestore.instance
        .collection('workouts')
        .where('userId', isEqualTo: userId)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay))
        .snapshots();
  }

  double _calculateCaloriesConsumed(List<QueryDocumentSnapshot> meals) {
    return meals.fold(0.0, (sum, meal) {
      final data = meal.data() as Map<String, dynamic>;
      return sum + (data['calories'] ?? 0);
    });
  }

  double _calculateCaloriesBurned(List<QueryDocumentSnapshot> workouts) {
    return workouts.fold(0.0, (sum, workout) {
      final data = workout.data() as Map<String, dynamic>;
      return sum + (data['caloriesBurned'] ?? 0);
    });
  }

  Widget _buildProgressBar(
    BuildContext context,
    double caloriesConsumed,
    double caloriesBurned,
    double goal,
  ) {
    final progress = caloriesConsumed / goal;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: LinearProgressIndicator(
        value: progress.clamp(0.0, 1.0),
        minHeight: 20,
        backgroundColor: Colors.grey[200],
        color: progress < 0.7 ? Colors.green : (progress < 0.9 ? Colors.orange : Colors.red),
      ),
    );
  }

  Widget _buildCalorieStats(
    BuildContext context,
    double caloriesConsumed,
    double caloriesBurned,
    double remaining,
    double goal,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatColumn(context, 'Consumed', caloriesConsumed.toInt(), Icons.restaurant),
        _buildStatColumn(context, 'Burned', caloriesBurned.toInt(), Icons.local_fire_department),
        _buildStatColumn(context, 'Remaining', remaining.toInt(), Icons.calculate),
      ],
    );
  }

  Widget _buildStatColumn(BuildContext context, String label, int value, IconData icon) {
    return Column(
      children: [
        Icon(icon),
        Text(label),
        Text('$value'),
      ],
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      // Handle date selection in parent widget
    }
  }
}
