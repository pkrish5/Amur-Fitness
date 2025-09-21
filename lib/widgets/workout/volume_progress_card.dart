// lib/widgets/workout/volume_progress_card.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class VolumeProgressCard extends StatefulWidget {
  final String userId;

  const VolumeProgressCard({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  State<VolumeProgressCard> createState() => _VolumeProgressCardState();
}

class _VolumeProgressCardState extends State<VolumeProgressCard> {
  bool _isLoading = true;
  String? _error;
  List<FlSpot> _volumeData = [];
  String _timeRange = '3M'; // Default to 3 months

  @override
  void initState() {
    super.initState();
    _loadVolumeData();
  }

  Future<void> _loadVolumeData() async {
    try {
      setState(() => _isLoading = true);

      // Calculate date range
      final now = DateTime.now();
      final startDate = switch (_timeRange) {
        '1M' => now.subtract(const Duration(days: 30)),
        '3M' => now.subtract(const Duration(days: 90)),
        '6M' => now.subtract(const Duration(days: 180)),
        '1Y' => now.subtract(const Duration(days: 365)),
        _ => now.subtract(const Duration(days: 90)),
      };

      // Get workout data
      final snapshot = await FirebaseFirestore.instance
          .collection('workouts')
          .where('userId', isEqualTo: widget.userId)
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .orderBy('timestamp')
          .get();

      // Process data
      final volumeByDate = <DateTime, double>{};
      
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final timestamp = (data['timestamp'] as Timestamp).toDate();
        final date = DateTime(timestamp.year, timestamp.month, timestamp.day);
        
        // Calculate total volume for the workout
        double workoutVolume = 0;
        final exercises = data['exercises'] as List<dynamic>? ?? [];
        
        for (final exercise in exercises) {
          final weight = exercise['weight'] as double? ?? 0;
          final reps = exercise['completedReps'] as int? ?? 0;
          final sets = exercise['sets'] as int? ?? 0;
          workoutVolume += weight * reps * sets;
        }

        volumeByDate[date] = (volumeByDate[date] ?? 0) + workoutVolume;
      }

      // Convert to chart data points
      _volumeData = volumeByDate.entries.map((e) => FlSpot(
        e.key.millisecondsSinceEpoch.toDouble(),
        e.value,
      )).toList()..sort((a, b) => a.x.compareTo(b.x));

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = null;
      });

    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error loading volume data: $e';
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
                onPressed: _loadVolumeData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_volumeData.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(
            child: Text('No workout volume data available'),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Volume Progress',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: '1M', label: Text('1M')),
                    ButtonSegment(value: '3M', label: Text('3M')),
                    ButtonSegment(value: '6M', label: Text('6M')),
                    ButtonSegment(value: '1Y', label: Text('1Y')),
                  ],
                  selected: {_timeRange},
                  onSelectionChanged: (Set<String> newSelection) {
                    setState(() => _timeRange = newSelection.first);
                    _loadVolumeData();
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  lineBarsData: [
                    LineChartBarData(
                      spots: _volumeData,
                      isCurved: true,
                      dotData: FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                      ),
                    ),
                  ],
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              DateFormat.MMMd().format(date),
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                        interval: (_volumeData.last.x - _volumeData.first.x) / 5,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            NumberFormat.compact().format(value),
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                        reservedSize: 40,
                      ),
                    ),
                  ),
                  gridData: FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildVolumeStats(),
          ],
        ),
      ),
    );
  }

  Widget _buildVolumeStats() {
    if (_volumeData.isEmpty) return const SizedBox.shrink();

    final volumes = _volumeData.map((spot) => spot.y).toList();
    final totalVolume = volumes.reduce((a, b) => a + b);
    final avgVolume = totalVolume / volumes.length;
    final maxVolume = volumes.reduce((a, b) => a > b ? a : b);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStat(
          'Total Volume',
          NumberFormat.compact().format(totalVolume),
          Icons.fitness_center,
        ),
        _buildStat(
          'Average',
          NumberFormat.compact().format(avgVolume),
          Icons.bar_chart,
        ),
        _buildStat(
          'Peak Volume',
          NumberFormat.compact().format(maxVolume),
          Icons.trending_up,
        ),
      ],
    );
  }

  Widget _buildStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
