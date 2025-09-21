// Updated version of workout_summary_card.dart with fixes
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../pages/workout/workout_split_manager.dart';
import './active_workout_page.dart';

class WorkoutSummaryCard extends StatelessWidget {
  final String userId;
  final DateTime selectedDate;

  const WorkoutSummaryCard({
    super.key,
    required this.userId,
    required this.selectedDate,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('workouts')
          .where('userId', isEqualTo: userId)
          .where('timestamp',
              isGreaterThanOrEqualTo: DateTime(
                selectedDate.year,
                selectedDate.month,
                selectedDate.day,
              ))
          .where('timestamp',
              isLessThan: DateTime(
                selectedDate.year,
                selectedDate.month,
                selectedDate.day + 1,
              ))
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Error loading workouts'),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final workouts = snapshot.data!.docs;

        return Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Workouts',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (workouts.isNotEmpty)
                          Text(
                            '${workouts.length} workout${workouts.length == 1 ? '' : 's'} today',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                    _buildStartWorkoutButton(context),
                  ],
                ),
              ),
              if (workouts.isNotEmpty)
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: workouts.length,
                  itemBuilder: (context, index) {
                    final workout = workouts[index].data() as Map<String, dynamic>;
                    return _buildWorkoutTile(context, workout);
                  },
                )
              else
                _buildWorkoutSchedule(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStartWorkoutButton(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('workout_splits')
          .doc('current')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final splitData = snapshot.data?.data() as Map<String, dynamic>?;
        if (splitData == null) {
          return ElevatedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Set Up Split'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => WorkoutSplitManagerPage(userId: userId),
              ),
            ).then((_) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Split updated successfully!')),
              );
            }),
          );
        }

        return ElevatedButton.icon(
          icon: const Icon(Icons.edit),
          label: const Text('Edit Split'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => WorkoutSplitManagerPage(userId: userId),
            ),
          ).then((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Split updated successfully!')),
            );
          }),
        );
      },
    );
  }

  Widget _buildWorkoutTile(BuildContext context, Map<String, dynamic> workout) {
    final duration = workout['duration'] as int;
    final caloriesBurned = workout['caloriesBurned'] as double;

    return ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.fitness_center),
      ),
      title: Text(workout['splitDay'] ?? 'Workout'),
      subtitle: Text(
        '${Duration(seconds: duration).inMinutes} min • ${caloriesBurned.round()} cal',
      ),
      trailing: Text(
        DateFormat.jm().format(
          (workout['timestamp'] as Timestamp).toDate(),
        ),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      onTap: () => _showWorkoutDetails(context, workout),
    );
  }

  Widget _buildWorkoutSchedule(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('workout_splits')
          .doc('current')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final splitData = snapshot.data?.data() as Map<String, dynamic>?;
        if (splitData == null) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text('No workout split configured'),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                splitData['name'] ?? 'Current Split',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Table(
                children: [
                  const TableRow(
                    children: [
                      TableCell(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Text('Day'),
                        ),
                      ),
                      TableCell(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Text('Workout'),
                        ),
                      ),
                    ],
                  ),
                  ...['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday']
                      .map((day) => TableRow(
                            children: [
                              TableCell(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Text(
                                    day.substring(0, 1).toUpperCase() +
                                        day.substring(1),
                                  ),
                                ),
                              ),
                              TableCell(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Text(
                                    splitData['schedule']?[day]?['name'] ??
                                        'Rest',
                                    style: TextStyle(
                                      color: splitData['schedule']?[day] != null
                                          ? Theme.of(context).primaryColor
                                          : Colors.grey,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ))
                      .toList(),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showWorkoutDetails(BuildContext context, Map<String, dynamic> workout) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => _WorkoutDetailsSheet(
          workout: workout,
          scrollController: scrollController,
        ),
      ),
    );
  }
}

class _WorkoutDetailsSheet extends StatelessWidget {
  final Map<String, dynamic> workout;
  final ScrollController scrollController;

  const _WorkoutDetailsSheet({
    required this.workout,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final duration = workout['duration'] as int;
    final caloriesBurned = workout['caloriesBurned'] as double;

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            workout['splitDay'] ?? 'Workout Details',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStat(
                    context,
                    icon: Icons.access_time,
                    value: '${Duration(seconds: duration).inMinutes}',
                    label: 'Minutes',
                  ),
                  _buildStat(
                    context,
                    icon: Icons.local_fire_department,
                    value: caloriesBurned.round().toString(),
                    label: 'Calories',
                  ),
                  _buildStat(
                    context,
                    icon: Icons.fitness_center,
                    value: (workout['exercises'] as List?)?.length.toString() ??
                        '0',
                    label: 'Exercises',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(BuildContext context, {
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Icon(icon, color: Theme.of(context).primaryColor),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
