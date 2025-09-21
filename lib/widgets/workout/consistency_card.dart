// lib/widgets/workout/consistency_card.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
class ConsistencyCard extends StatefulWidget {
  final String userId;

  const ConsistencyCard({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  State<ConsistencyCard> createState() => _ConsistencyCardState();
}

class _ConsistencyCardState extends State<ConsistencyCard> {
  bool _isLoading = true;
  String? _error;
  Map<String, int> _weekdayStats = {};
  double _consistency = 0;
  int _currentStreak = 0;
  int _longestStreak = 0;

  @override
  void initState() {
    super.initState();
    _loadConsistencyData();
  }

  Future<void> _loadConsistencyData() async {
    try {
      setState(() => _isLoading = true);

      final now = DateTime.now();
      final startDate = now.subtract(const Duration(days: 90)); // Last 90 days

      final snapshot = await FirebaseFirestore.instance
          .collection('workouts')
          .where('userId', isEqualTo: widget.userId)
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .orderBy('timestamp')
          .get();

      // Initialize weekday stats
      _weekdayStats = {
        'Mon': 0, 'Tue': 0, 'Wed': 0, 'Thu': 0, 'Fri': 0, 'Sat': 0, 'Sun': 0,
      };

      // Process workout data
      final workoutDays = <DateTime>{};
      DateTime? lastWorkout;
      int currentStreak = 0;
      int longestStreak = 0;

      for (var doc in snapshot.docs) {
        final timestamp = (doc.data()['timestamp'] as Timestamp).toDate();
        final date = DateTime(timestamp.year, timestamp.month, timestamp.day);
        final weekday = DateFormat('E').format(date);
        
        workoutDays.add(date);
        _weekdayStats[weekday] = (_weekdayStats[weekday] ?? 0) + 1;

        // Calculate streaks
        if (lastWorkout != null) {
          final difference = date.difference(lastWorkout).inDays;
          if (difference == 1) {
            currentStreak++;
            longestStreak = currentStreak > longestStreak ? currentStreak : longestStreak;
          } else if (difference > 1) {
            currentStreak = 1;
          }
        } else {
          currentStreak = 1;
          longestStreak = 1;
        }
        lastWorkout = date;
      }

      // Calculate consistency (% of weeks with 3+ workouts)
      final totalWeeks = (now.difference(startDate).inDays / 7).ceil();
      final weeks = List.generate(totalWeeks, (index) {
        final weekStart = startDate.add(Duration(days: index * 7));
        final weekEnd = weekStart.add(const Duration(days: 7));
        return workoutDays.where((date) => 
          date.isAfter(weekStart) && date.isBefore(weekEnd)
        ).length;
      });
      
      final consistentWeeks = weeks.where((workouts) => workouts >= 3).length;
      _consistency = (consistentWeeks / totalWeeks) * 100;

      if (!mounted) return;
      setState(() {
        _currentStreak = currentStreak;
        _longestStreak = longestStreak;
        _isLoading = false;
        _error = null;
      });

    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error loading consistency data: $e';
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
                onPressed: _loadConsistencyData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Workout Consistency',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            _buildConsistencyStats(),
            const SizedBox(height: 24),
            _buildWeekdayHeatmap(),
          ],
        ),
      ),
    );
  }

  Widget _buildConsistencyStats() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStat(
          'Consistency',
          '${_consistency.round()}%',
          Icons.calendar_today,
        ),
        _buildStat(
          'Current Streak',
          '$_currentStreak days',
          Icons.local_fire_department,
          color: Colors.orange,
        ),
        _buildStat(
          'Longest Streak',
          '$_longestStreak days',
          Icons.emoji_events,
          color: Colors.amber,
        ),
      ],
    );
  }

  Widget _buildWeekdayHeatmap() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Most Active Days',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: _weekdayStats.entries.map((entry) {
            final intensity = entry.value / (_weekdayStats.values.reduce((a, b) => a > b ? a : b));
            return Column(
              children: [
                Text(entry.key,
style: Theme.of(context).textTheme.bodySmall,
),
const SizedBox(height: 8),
Container(
  width: 24,
  height: 80,
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(12),
    color: Theme.of(context).primaryColor.withOpacity(intensity),
  ),
),
const SizedBox(height: 8),
Text(
  '${entry.value}',
  style: Theme.of(context).textTheme.bodySmall,
),
                const SizedBox(height: 8),
                Container(
                  width: 24,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Theme.of(context).primaryColor.withOpacity(intensity),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${entry.value}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStat(String label, String value, IconData icon, {Color? color}) {
    return Column(
      children: [
        Icon(
          icon,
          color: color ?? Theme.of(context).primaryColor,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
                  