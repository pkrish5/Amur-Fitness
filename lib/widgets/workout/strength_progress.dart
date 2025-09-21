// lib/widgets/workout/strength_progress.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class StrengthProgressCard extends StatefulWidget {
  final String userId;
  final String? exerciseId;  // Optional - to filter for specific exercise

  const StrengthProgressCard({
    Key? key,
    required this.userId,
    this.exerciseId,
  }) : super(key: key);

  @override
  State<StrengthProgressCard> createState() => _StrengthProgressCardState();
}

class _StrengthProgressCardState extends State<StrengthProgressCard> {
  bool _isLoading = true;
  String? _error;
  List<FlSpot> _progressData = [];
  String _timeRange = '3M'; // Default to 3 months

  @override
  void initState() {
    super.initState();
    _loadProgressData();
  }

  Future<void> _loadProgressData() async {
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

      // Query exercises
      var query = FirebaseFirestore.instance
          .collection('exercise_sets')
          .where('userId', isEqualTo: widget.userId)
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .orderBy('timestamp');

      if (widget.exerciseId != null) {
        query = query.where('exerciseId', isEqualTo: widget.exerciseId);
      }

      final snapshot = await query.get();

      // Process data
      final progressByDate = <DateTime, double>{};
      
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final timestamp = (data['timestamp'] as Timestamp).toDate();
        final date = DateTime(timestamp.year, timestamp.month, timestamp.day);
        
        // Calculate one rep max using Brzycki formula
        final weight = (data['weight'] as num).toDouble();
        final reps = data['completedReps'] as int;
        final oneRepMax = weight * (36 / (37 - reps));

        // Keep highest 1RM for each day
        if (!progressByDate.containsKey(date) || 
            progressByDate[date]! < oneRepMax) {
          progressByDate[date] = oneRepMax;
        }
      }

      // Convert to chart data points
      _progressData = progressByDate.entries.map((e) => FlSpot(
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
        _error = 'Error loading progress data: $e';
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
                onPressed: _loadProgressData,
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Strength Progress',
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
                    _loadProgressData();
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
                      spots: _progressData,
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
                        interval: (_progressData.last.x - _progressData.first.x) / 5,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}kg',
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                        reservedSize: 40,
                      ),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 1,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.withOpacity(0.1),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.grey.withOpacity(0.2),
                      ),
                      left: BorderSide(
                        color: Colors.grey.withOpacity(0.2),
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    enabled: true,
                    touchTooltipData: LineTouchTooltipData(
                      tooltipBgColor: Theme.of(context).cardColor,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final date = DateTime.fromMillisecondsSinceEpoch(
                            spot.x.toInt(),
                          );
                          return LineTooltipItem(
                            '${DateFormat.yMMMd().format(date)}\n',
                            const TextStyle(fontSize: 12, color: Colors.grey),
                            children: [
                              TextSpan(
                                text: '${spot.y.toStringAsFixed(1)} kg',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(context).textTheme.bodyLarge?.color,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          );
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            ),
            if (_progressData.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildProgressStats(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProgressStats() {
    // Calculate stats
    final firstValue = _progressData.first.y;
    final lastValue = _progressData.last.y;
    final change = lastValue - firstValue;
    final percentChange = (change / firstValue * 100).abs();
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildStatCard(
          'Starting',
          '${firstValue.toStringAsFixed(1)}kg',
          Icons.flag,
        ),
        _buildStatCard(
          'Current',
          '${lastValue.toStringAsFixed(1)}kg',
          Icons.fitness_center,
        ),
        _buildStatCard(
          change >= 0 ? 'Increase' : 'Decrease',
          '${percentChange.toStringAsFixed(1)}%',
          change >= 0 ? Icons.trending_up : Icons.trending_down,
          color: change >= 0 ? Colors.green : Colors.red,
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, {Color? color}) {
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