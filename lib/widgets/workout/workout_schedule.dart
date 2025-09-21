// lib/widgets/workout/workout_schedule.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class WorkoutScheduleCard extends StatefulWidget {
  final String userId;
  final VoidCallback onEdit;

  const WorkoutScheduleCard({
    Key? key,
    required this.userId,
    required this.onEdit,
  }) : super(key: key);

  @override
  State<WorkoutScheduleCard> createState() => _WorkoutScheduleCardState();
}

class _WorkoutScheduleCardState extends State<WorkoutScheduleCard> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _schedule;

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    try {
      setState(() => _isLoading = true);

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('workout_splits')
          .doc('current')
          .get();

      if (!mounted) return;

      setState(() {
        _schedule = doc.data()?['schedule'] as Map<String, dynamic>?;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error loading schedule: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    if (_error != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Text(_error!, style: const TextStyle(color: Colors.red)),
              TextButton(
                onPressed: _loadSchedule,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final daysOfWeek = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 
      'Friday', 'Saturday', 'Sunday'
    ];
    final today = DateTime.now().weekday - 1; // 0 = Monday

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: const Text('Workout Schedule'),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: widget.onEdit,
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: daysOfWeek.length,
            itemBuilder: (context, index) {
              final day = daysOfWeek[index].toLowerCase();
              final workout = _schedule?[day];
              final isToday = index == today;

              return ListTile(
                leading: isToday 
                  ? const CircleAvatar(child: Icon(Icons.today))
                  : null,
                title: Text(daysOfWeek[index]),
                subtitle: Text(
                  workout?['name'] ?? 'Rest Day',
                  style: TextStyle(
                    color: workout != null 
                      ? Theme.of(context).primaryColor 
                      : Colors.grey,
                  ),
                ),
                tileColor: isToday 
                  ? Theme.of(context).primaryColor.withOpacity(0.1)
                  : null,
              );
            },
          ),
        ],
      ),
    );
  }
}