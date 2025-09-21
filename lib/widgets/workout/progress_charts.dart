import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'dart:math';

class WorkoutDataPoint {
  final DateTime date;
  final double value;
  
  const WorkoutDataPoint({
    required this.date, 
    required this.value
  });
}

class ProgressCharts extends StatefulWidget {
  final String userId;

  const ProgressCharts({
    super.key,
    required this.userId,
  });

  @override
  State<ProgressCharts> createState() => _ProgressChartsState();
}

class _ProgressChartsState extends State<ProgressCharts> {
  String selectedExercise = 'all';
  String selectedMuscleGroup = 'all';
  String timeRange = '3m'; 
  DateTime? touchedDate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFilters(),
        const SizedBox(height: 24),
        _buildStrengthChart(),
        const SizedBox(height: 32),
        _buildVolumeChart(),
        const SizedBox(height: 32),
        _buildConsistencyChart(),
      ],
    );
  }

  Widget _buildFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Progress Overview',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        _buildExerciseDropdown(),
        const SizedBox(height: 16),
        _buildTimeRangeSelector(),
      ],
    );
  }

  Widget _buildExerciseDropdown() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('exercises')
          .where('userId', isEqualTo: widget.userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const LinearProgressIndicator();
        }

        // Add const where possible
        final exercises = [
          const {'id': 'all', 'name': 'All Exercises'},
          ...snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return {
              'id': doc.id,
              'name': data['name'],
              'muscleGroup': data['muscleGroup'],
            };
          }),
        ];

        return DropdownButtonFormField<String>(
          value: selectedExercise,
          decoration: const InputDecoration(
            labelText: 'Exercise',
            border: OutlineInputBorder(),
          ),
          items: exercises.map((exercise) => DropdownMenuItem(
            value: exercise['id'] as String,
            child: Text(exercise['name'] as String),
          )).toList(),
          onChanged: (value) {
            setState(() => selectedExercise = value!);
          },
        );
      },
    );
  }

  Widget _buildTimeRangeSelector() {
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: '1m', label: Text('1M')),
        ButtonSegment(value: '3m', label: Text('3M')),
        ButtonSegment(value: '6m', label: Text('6M')), 
        ButtonSegment(value: '1y', label: Text('1Y')),
      ],
      selected: {timeRange},
      onSelectionChanged: (Set<String> newSelection) {
        setState(() => timeRange = newSelection.first);
      },
    );
  }


  Widget _buildStrengthChart() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getExerciseProgressStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorCard('Error loading strength data');
        }

        if (!snapshot.hasData) {
          return _buildLoadingCard();
        }

        final data = _processStrengthData(snapshot.data!.docs);
        if (data.isEmpty) {
          return _buildEmptyCard('No strength data available');
        }

        return _buildChartCard(
          title: 'Strength Progress',
          subtitle: 'One Rep Max (1RM)',
          chart: LineChart(
            _createStrengthChartData(data),
          ),
        );
      },
    );
  }

  Widget _buildVolumeChart() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getExerciseProgressStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorCard('Error loading volume data');
        }

        if (!snapshot.hasData) {
          return _buildLoadingCard();
        }

        final data = _processVolumeData(snapshot.data!.docs);
        if (data.isEmpty) {
          return _buildEmptyCard('No volume data available');
        }

        return _buildChartCard(
          title: 'Volume Progress',
          subtitle: 'Total Weight × Reps',
          chart: BarChart(
            _createVolumeChartData(data),
            swapAnimationDuration: const Duration(milliseconds: 250),
          ),
        );
      },
    );
  }

  Widget _buildConsistencyChart() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getWorkoutsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorCard('Error loading workout data');
        }

        if (!snapshot.hasData) {
          return _buildLoadingCard();
        }

        final data = _processConsistencyData(snapshot.data!.docs);
        if (data.isEmpty) {
          return _buildEmptyCard('No workout data available');
        }

        return _buildChartCard(
          title: 'Workout Consistency',
          subtitle: 'Workouts per Week',
          chart: BarChart(
            _createConsistencyChartData(data),
            swapAnimationDuration: const Duration(milliseconds: 250),
          ),
        );
      },
    );
  }

  Widget _buildChartCard({
    required String title,
    required String subtitle,
    required Widget chart,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: chart,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return const Card(
      child: SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Card(
      child: SizedBox(
        height: 200,
        child: Center(
          child: Text(message, style: const TextStyle(color: Colors.red)),
        ),
      ),
    );
  }

  Widget _buildEmptyCard(String message) {
    return Card(
      child: SizedBox(
        height: 200,
        child: Center(child: Text(message)),
      ),
    );
  }

  LineChartData _createStrengthChartData(List<WorkoutDataPoint> data) {
    if (data.isEmpty) return LineChartData();

    final spots = data.map((point) => FlSpot(
      point.date.millisecondsSinceEpoch.toDouble(),
      point.value,
    )).toList();

    double minY = spots.map((spot) => spot.y).reduce(min);
    double maxY = spots.map((spot) => spot.y).reduce(max);
    double padding = (maxY - minY) * 0.1;

    return LineChartData(
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          dotData: const FlDotData(show: true), // Fixed: Added const
          belowBarData: BarAreaData(
            show: true,
            color: Theme.of(context).primaryColor.withOpacity(0.1),
          ),
        ),
      ],
      minY: minY - padding,
      maxY: maxY + padding,
      titlesData: _createChartTitles(),
      gridData: _createGridData(),
      borderData: _createBorderData(),
      lineTouchData: _createLineTouchData(),
    );
  }

  BarChartData _createVolumeChartData(List<WorkoutDataPoint> data) {
    if (data.isEmpty) return BarChartData();

    final barGroups = data.asMap().entries.map((entry) {
      return BarChartGroupData(
        x: entry.value.date.millisecondsSinceEpoch,
        barRods: [
          BarChartRodData(
            toY: entry.value.value,
            width: 16,
            color: Theme.of(context).primaryColor,
          ),
        ],
      );
    }).toList();

    return BarChartData(
      barGroups: barGroups,
      titlesData: _createChartTitles(),
      gridData: _createGridData(),
      borderData: _createBorderData(),
      barTouchData: _createBarTouchData(),
    );
  }

  BarChartData _createConsistencyChartData(List<WorkoutDataPoint> data) {
    if (data.isEmpty) return BarChartData();

    final barGroups = data.asMap().entries.map((entry) {
      final isSelected = touchedDate?.difference(entry.value.date).inDays == 0;
      
      return BarChartGroupData(
        x: entry.value.date.millisecondsSinceEpoch,
        barRods: [
          BarChartRodData(
            toY: entry.value.value,
            width: 16,
            color: isSelected
                ? Theme.of(context).primaryColor
                : Theme.of(context).primaryColor.withOpacity(0.6),
          ),
        ],
      );
    }).toList();

    return BarChartData(
      barGroups: barGroups,
      titlesData: _createChartTitles(),
      gridData: _createGridData(),
      borderData: _createBorderData(),
      barTouchData: _createBarTouchData(),
    );
  }

  FlTitlesData _createChartTitles() {
    return FlTitlesData(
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
          reservedSize: 32,
        ),
      ),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          getTitlesWidget: (value, meta) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                _formatNumber(value),
                style: const TextStyle(fontSize: 10),
              ),
            );
          },
          reservedSize: 40,
        ),
      ),
      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
    );
  }

  FlGridData _createGridData() {
    return FlGridData(
      show: true,
      drawVerticalLine: false,
      horizontalInterval: 1,
      getDrawingHorizontalLine: (value) => FlLine(
        color: Colors.grey.withOpacity(0.1),
        strokeWidth: 1,
      ),
    );
  }

  FlBorderData _createBorderData() {
    return FlBorderData(
      show: true,
      border: Border(
        bottom: BorderSide(color: Colors.grey.withOpacity(0.2)),
        left: BorderSide(color: Colors.grey.withOpacity(0.2)),
      ),
    );
  }

  LineTouchData _createLineTouchData() {
    return LineTouchData(
      enabled: true,
      touchTooltipData: LineTouchTooltipData(
        tooltipBgColor: Theme.of(context).cardColor,
        getTooltipItems: (touchedSpots) {
          return touchedSpots.map((spot) {
            final date = DateTime.fromMillisecondsSinceEpoch(spot.x.toInt());
            return LineTooltipItem(
              '${DateFormat.yMMMd().format(date)}\n',
              const TextStyle(fontSize: 12, color: Colors.grey),
              children: [
                TextSpan(
                  text: _formatNumber(spot.y),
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
    );
  }

  BarTouchData _createBarTouchData() {
    return BarTouchData(
      enabled: true,
      touchTooltipData: BarTouchTooltipData(
        tooltipBgColor: Theme.of(context).cardColor,
        getTooltipItem: (group, groupIndex, rod, rodIndex) {
          final date = DateTime.fromMillisecondsSinceEpoch(group.x);
          return BarTooltipItem(
            '${DateFormat.yMMMd().format(date)}\n',
            const TextStyle(fontSize: 12, color: Colors.grey),
            children: [
              TextSpan(
                text: _formatNumber(rod.toY),
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          );
        },
      ),
      touchCallback: (event, response) {
        if (event.isInterestedForInteractions &&
            response != null &&
            response.spot != null) {
          setState(() {
            
            touchedDate = DateTime.fromMillisecondsSinceEpoch(
              response.spot!.spot.x.toInt(),
            );
          });
        }
      },
    );
  }

  Stream<QuerySnapshot> _getExerciseProgressStream() {
    final now = DateTime.now();
    final startDate = switch (timeRange) {
      '1m' => now.subtract(const Duration(days: 30)),
      '3m' => now.subtract(const Duration(days: 90)),
      '6m' => now.subtract(const Duration(days: 180)),
      '1y' => now.subtract(const Duration(days: 365)),
      _ => now.subtract(const Duration(days: 90)),
    };

    var query = FirebaseFirestore.instance
        .collection('exercise_sets')
        .where('userId', isEqualTo: widget.userId)
        .where('timestamp', isGreaterThanOrEqualTo: startDate)
        .orderBy('timestamp');

    if (selectedExercise != 'all') {
      query = query.where('exerciseId', isEqualTo: selectedExercise);
    }

    return query.snapshots();
  }

  Stream<QuerySnapshot> _getWorkoutsStream() {
    final now = DateTime.now();
    final startDate = switch (timeRange) {
      '1m' => now.subtract(const Duration(days: 30)),
      '3m' => now.subtract(const Duration(days: 90)),
      '6m' => now.subtract(const Duration(days: 180)),
      '1y' => now.subtract(const Duration(days: 365)),
      _ => now.subtract(const Duration(days: 90)),
    };

    return FirebaseFirestore.instance
        .collection('workouts')
        .where('userId', isEqualTo: widget.userId)
        .where('timestamp', isGreaterThanOrEqualTo: startDate)
        .orderBy('timestamp')
        .snapshots();
  }

  List<WorkoutDataPoint> _processStrengthData(List<QueryDocumentSnapshot> docs) {
    final strengthByDate = <DateTime, double>{};

    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final timestamp = data['timestamp'] as Timestamp;
      final date = DateTime(
        timestamp.toDate().year,
        timestamp.toDate().month,
        timestamp.toDate().day,
      );
      
      // Calculate one rep max using Brzycki formula
      final weight = (data['weight'] as num).toDouble();
      final reps = data['completedReps'] as int;
      final oneRepMax = weight * (36 / (37 - reps));

      // Keep highest 1RM for each day
      if (!strengthByDate.containsKey(date) || strengthByDate[date]! < oneRepMax) {
        strengthByDate[date] = oneRepMax;
      }
    }

    return strengthByDate.entries
        .map((e) => WorkoutDataPoint(date: e.key, value: e.value))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  List<WorkoutDataPoint> _processVolumeData(List<QueryDocumentSnapshot> docs) {
    final volumeByDate = <DateTime, double>{};

    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final timestamp = data['timestamp'] as Timestamp;
      final date = DateTime(
        timestamp.toDate().year,
        timestamp.toDate().month,
        timestamp.toDate().day,
      );

      // Calculate volume (weight × reps)
      final weight = (data['weight'] as num).toDouble();
      final reps = data['completedReps'] as int;
      final volume = weight * reps;

      volumeByDate[date] = (volumeByDate[date] ?? 0) + volume;
    }

    return volumeByDate.entries
        .map((e) => WorkoutDataPoint(date: e.key, value: e.value))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  List<WorkoutDataPoint> _processConsistencyData(List<QueryDocumentSnapshot> docs) {
    final workoutsByWeek = <DateTime, int>{};

    // Initialize all weeks with 0 workouts
    final weeks = _generateWeekRange();
    for (var week in weeks) {
      workoutsByWeek[week] = 0;
    }

    // Count workouts per week
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final timestamp = data['timestamp'] as Timestamp;
      final date = timestamp.toDate();
      
      // Get start of week (Monday)
      final weekStart = date.subtract(Duration(days: date.weekday - 1));
      final normalizedWeekStart = DateTime(
        weekStart.year,
        weekStart.month,
        weekStart.day,
      );

      workoutsByWeek[normalizedWeekStart] = (workoutsByWeek[normalizedWeekStart] ?? 0) + 1;
    }

    return workoutsByWeek.entries
        .map((e) => WorkoutDataPoint(date: e.key, value: e.value.toDouble()))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  List<DateTime> _generateWeekRange() {
    final now = DateTime.now();
    final weeks = <DateTime>[];
    
    var currentWeek = switch (timeRange) {
      '1m' => now.subtract(const Duration(days: 30)),
      '3m' => now.subtract(const Duration(days: 90)),
      '6m' => now.subtract(const Duration(days: 180)),
      '1y' => now.subtract(const Duration(days: 365)),
      _ => now.subtract(const Duration(days: 90)),
    };

    // Normalize to start of week (Monday)
    currentWeek = currentWeek.subtract(Duration(days: currentWeek.weekday - 1));
    currentWeek = DateTime(currentWeek.year, currentWeek.month, currentWeek.day);

    while (currentWeek.isBefore(now)) {
      weeks.add(currentWeek);
      currentWeek = currentWeek.add(const Duration(days: 7));
    }

    return weeks;
  }

  String _formatNumber(double value) {
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    return value.toStringAsFixed(1);
  }
}

// Optional tooltip widget for additional customization

class ChartTooltip extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final Color? color;

  const ChartTooltip({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            _buildValueRow(context),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildValueRow(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (color != null)
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}