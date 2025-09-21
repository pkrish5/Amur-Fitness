// lib/pages/workout/workout_analytics_page.dart

import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../services/workout_analytics_service.dart';
import '../../models/workout/strength_exercise.dart' as strength;

class WorkoutAnalyticsPage extends StatefulWidget {
  final String userId;

  const WorkoutAnalyticsPage({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  State<WorkoutAnalyticsPage> createState() => _WorkoutAnalyticsPageState();
}

class _WorkoutAnalyticsPageState extends State<WorkoutAnalyticsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _analyticsService = WorkoutAnalyticsService();
  Duration selectedPeriod = const Duration(days: 90);
  String? selectedExercise;
  List<strength.StrengthExercise> exercises = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadExercises();
  }

  Future<void> _loadExercises() async {
    setState(() => isLoading = true);
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('exercises')
          .where('userId', isEqualTo: widget.userId)
          .get();

      setState(() {
        exercises = querySnapshot.docs
            .map((doc) => strength.StrengthExercise.fromMap(doc.id, doc.data()))
            .toList();
        if (exercises.isNotEmpty) {
          selectedExercise = exercises.first.id;
        }
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      _showError('Error loading exercises: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout Analytics'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Progress'),
            Tab(text: 'Volume'),
            Tab(text: 'Insights'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildProgressTab(),
                _buildVolumeTab(),
                _buildInsightsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Time Period Selection
            DropdownButtonFormField<Duration>(
              value: selectedPeriod,
              decoration: const InputDecoration(
                labelText: 'Time Period',
                border: OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: const Duration(days: 30),
                  child: const Text('Last 30 Days'),
                ),
                DropdownMenuItem(
                  value: const Duration(days: 90),
                  child: const Text('Last 3 Months'),
                ),
                DropdownMenuItem(
                  value: const Duration(days: 180),
                  child: const Text('Last 6 Months'),
                ),
                DropdownMenuItem(
                  value: const Duration(days: 365),
                  child: const Text('Last Year'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedPeriod = value);
                }
              },
            ),
            const SizedBox(height: 16),
            // Exercise Selection (for Progress tab)
            if (_tabController.index == 1 && exercises.isNotEmpty)
              DropdownButtonFormField<String>(
                value: selectedExercise,
                decoration: const InputDecoration(
                  labelText: 'Exercise',
                  border: OutlineInputBorder(),
                ),
                items: exercises.map((exercise) {
                  return DropdownMenuItem(
                    value: exercise.id,
                    child: Text(exercise.name),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedExercise = value);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return FutureBuilder<WorkoutFrequency>(
      future: _analyticsService.getWorkoutFrequency(
        widget.userId,
        selectedPeriod,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final frequency = snapshot.data!;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildFrequencyCard(frequency),
            const SizedBox(height: 16),
            _buildWorkoutHeatmap(frequency.weeklyWorkouts),
          ],
        );
      },
    );
  }

  Widget _buildProgressTab() {
    if (selectedExercise == null) {
      return const Center(child: Text('No exercises found'));
    }

    return FutureBuilder<List<StrengthProgress>>(
      future: _analyticsService.getStrengthProgression(
        widget.userId,
        selectedExercise!,
        selectedPeriod,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final progress = snapshot.data!;
        if (progress.isEmpty) {
          return const Center(child: Text('No progress data available'));
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildOneRepMaxChart(progress),
            const SizedBox(height: 16),
            _buildProgressTable(progress),
          ],
        );
      },
    );
  }

  Widget _buildVolumeTab() {
    return FutureBuilder<List<WorkoutVolume>>(
      future: _analyticsService.getVolumeProgression(
        widget.userId,
        selectedPeriod,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final volumes = snapshot.data!;
        if (volumes.isEmpty) {
          return const Center(child: Text('No volume data available'));
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildVolumeChart(volumes),
            const SizedBox(height: 16),
            _buildVolumeStats(volumes),
          ],
        );
      },
    );
  }

  Widget _buildInsightsTab() {
    return FutureBuilder<List<WorkoutInsight>>(
      future: _analyticsService.generateInsights(
        widget.userId,
        selectedPeriod,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final insights = snapshot.data!;
        if (insights.isEmpty) {
          return const Center(
            child: Text('No insights available for this period'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: insights.length,
          itemBuilder: (context, index) => _buildInsightCard(insights[index]),
        );
      },
    );
  }

  Widget _buildFrequencyCard(WorkoutFrequency frequency) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Workout Frequency',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildFrequencyStat(
                  'Total\nWorkouts',
                  frequency.totalWorkouts.toString(),
                  Icons.fitness_center,
                ),
                _buildFrequencyStat(
                  'Workouts\nper Week',
                  frequency.workoutsPerWeek.toStringAsFixed(1),
                  Icons.calendar_today,
                ),
                _buildFrequencyStat(
                  'Consistency\nScore',
                  '${frequency.consistency.round()}%',
                  Icons.auto_graph,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFrequencyStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildWorkoutHeatmap(List<int> weeklyWorkouts) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly Activity',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 100,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: weeklyWorkouts.fold(0, (max, e) => e > max ? e : max).toDouble(),
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: weeklyWorkouts.asMap().entries.map((entry) {
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: entry.value.toDouble(),
                          color: _getWorkoutColor(entry.value),
                          width: 16,
                          borderRadius: BorderRadius.zero,
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 16,
                  height: 16,
                  color: Colors.red.shade200,
                ),
                const Text(' 0-1 '),
                Container(
                  width: 16,
                  height: 16,
                  color: Colors.yellow.shade200,
                ),
                const Text(' 2-3 '),
                Container(
                  width: 16,
                  height: 16,
                  color: Colors.green.shade200,
                ),
                const Text(' 4+ workouts'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getWorkoutColor(int workouts) {
    if (workouts <= 1) return Colors.red.shade200;
    if (workouts <= 3) return Colors.yellow.shade200;
    return Colors.green.shade200;
  }

  Widget _buildOneRepMaxChart(List<StrengthProgress> progress) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'One Rep Max Progression',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      tooltipBgColor: Theme.of(context).cardColor,
                      getTooltipItems: (spots) {
                        return spots.map((spot) {
                          return LineTooltipItem(
                            '${spot.y.toStringAsFixed(1)} kg\n',
                            const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                            children: [
                              TextSpan(
                                text: DateFormat.yMMMd().format(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    spot.x.toInt(),
                                  ),
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.normal,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          );
                        }).toList();
                      },
                    ),
                  ),
                  gridData: FlGridData(show: false),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final date = DateTime.fromMillisecondsSinceEpoch(
                            value.toInt(),
                          );
                          return Text(
                            DateFormat.MMMd().format(date),
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                        interval: (progress.last.date.millisecondsSinceEpoch -
                                progress.first.date.millisecondsSinceEpoch) /
                            5,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()} kg',
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.grey.shade300,
                      ),
                      left: BorderSide(
                        color: Colors.grey.shade300,
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: progress
                          .map((p) => FlSpot(
                                p.date.millisecondsSinceEpoch.toDouble(),
                                p.oneRepMax,
                              ))
                          .toList(),
                      isCurved: true,
                      dotData: FlDotData(show: true),
                      color: Theme.of(context).primaryColor,
                    ),
                  ],
                  minX: progress.first.date.millisecondsSinceEpoch.toDouble(),
                  maxX: progress.last.date.millisecondsSinceEpoch.toDouble(),
                  minY: progress.map((p) => p.oneRepMax).reduce(min),
                  maxY: progress.map((p) => p.oneRepMax).reduce(max),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressTable(List<StrengthProgress> progress) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progress History',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Weight')),
                  DataColumn(label: Text('Reps')),
                  DataColumn(label: Text('1RM')),
                ],
                rows: progress.map((p) {
                  return DataRow(cells: [
                    DataCell(Text(DateFormat.yMMMd().format(p.date))),
                    DataCell(Text('${p.weight} kg')),
                    DataCell(Text('${p.reps}')),
                    DataCell(Text('${p.oneRepMax.toStringAsFixed(1)} kg')),
                  ]);
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVolumeChart(List<WorkoutVolume> volumes) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Volume Progression',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      tooltipBgColor: Theme.of(context).cardColor,
                      getTooltipItems: (spots) {
                        return spots.map((spot) {
                          return LineTooltipItem(
                            '${spot.y.toStringAsFixed(0)} kg\n',
                            const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                            children: [
                              TextSpan(
                                text: DateFormat.yMMMd().format(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    spot.x.toInt(),
                                  ),
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.normal,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          );
                        }).toList();
                      },
                    ),
                  ),
                  gridData: FlGridData(show: false),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final date = DateTime.fromMillisecondsSinceEpoch(
                            value.toInt(),
                          );
                          return Text(
                            DateFormat.MMMd().format(date),
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                        interval: (volumes.last.date.millisecondsSinceEpoch -
                                volumes.first.date.millisecondsSinceEpoch) /
                            5,
                      ),
                    ),
                    // Continuing from the previous implementation...

  // Completing the titles data section for volume chart
  leftTitles: AxisTitles(
    sideTitles: SideTitles(
      showTitles: true,
      reservedSize: 40,
      getTitlesWidget: (value, meta) {
        return Text(
          '${value.toInt()} kg',
          style: const TextStyle(fontSize: 10),
        );
      },
    ),
  ),
  rightTitles: AxisTitles(
    sideTitles: SideTitles(showTitles: false),
  ),
  topTitles: AxisTitles(
    sideTitles: SideTitles(showTitles: false),
  ),
),
borderData: FlBorderData(
  show: true,
  border: Border(
    bottom: BorderSide(color: Colors.grey.shade300),
    left: BorderSide(color: Colors.grey.shade300),
  ),
),
lineBarsData: [
  LineChartBarData(
    spots: volumes
        .map((v) => FlSpot(
              v.date.millisecondsSinceEpoch.toDouble(),
              v.totalVolume,
            ))
        .toList(),
    isCurved: true,
    dotData: FlDotData(show: true),
    color: Theme.of(context).primaryColor,
  ),
],
minX: volumes.first.date.millisecondsSinceEpoch.toDouble(),
maxX: volumes.last.date.millisecondsSinceEpoch.toDouble(),
minY: volumes.map((v) => v.totalVolume).reduce(min),
maxY: volumes.map((v) => v.totalVolume).reduce(max),
),
),
),
],
),
),
);
}

Widget _buildVolumeStats(List<WorkoutVolume> volumes) {
  // Calculate volume stats
  final totalVolume = volumes.fold<double>(
    0,
    (sum, volume) => sum + volume.totalVolume,
  );
  final avgVolume = totalVolume / volumes.length;
  final maxVolume = volumes.map((v) => v.totalVolume).reduce(max);

  return Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Volume Statistics',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildVolumeStat(
                'Total Volume',
                '${totalVolume.toStringAsFixed(0)} kg',
                Icons.fitness_center,
              ),
              _buildVolumeStat(
                'Average Volume',
                '${avgVolume.toStringAsFixed(0)} kg',
                Icons.bar_chart,
              ),
              _buildVolumeStat(
                'Peak Volume',
                '${maxVolume.toStringAsFixed(0)} kg',
                Icons.trending_up,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _buildVolumeStat(String label, String value, IconData icon) {
  return Column(
    children: [
      Icon(icon, size: 32),
      const SizedBox(height: 8),
      Text(
        value,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      Text(
        label,
        style: Theme.of(context).textTheme.bodySmall,
        textAlign: TextAlign.center,
      ),
    ],
  );
}

Widget _buildInsightCard(WorkoutInsight insight) {
  return Card(
    child: ListTile(
      leading: Icon(
        _getInsightIcon(insight.type),
        color: _getInsightColor(insight.type),
      ),
      title: Text(insight.title),
      subtitle: Text(insight.description),
      trailing: insight.value != null
          ? Text(
              insight.value!,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            )
          : null,
    ),
  );
}

IconData _getInsightIcon(InsightType type) {
  switch (type) {
    case InsightType.progress:
      return Icons.trending_up;
    case InsightType.consistency:
      return Icons.calendar_today;
    case InsightType.volume:
      return Icons.fitness_center;
    case InsightType.suggestion:
      return Icons.lightbulb_outline;
    case InsightType.warning:
      return Icons.warning_amber;
  }
}

Color _getInsightColor(InsightType type) {
  switch (type) {
    case InsightType.progress:
      return Colors.green;
    case InsightType.consistency:
      return Colors.blue;
    case InsightType.volume:
      return Colors.purple;
    case InsightType.suggestion:
      return Colors.orange;
    case InsightType.warning:
      return Colors.red;
  }
}

@override
void dispose() {
  _tabController.dispose();
  super.dispose();
}
}