// lib/widgets/daily_overview_card.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class DailyOverviewCard extends StatefulWidget {
  final String userId;
  final DateTime selectedDate;
  final VoidCallback onDateSelect;

  const DailyOverviewCard({
    Key? key,
    required this.userId,
    required this.selectedDate,
    required this.onDateSelect,
  }) : super(key: key);

  @override
  State<DailyOverviewCard> createState() => _DailyOverviewCardState();
}

class _DailyOverviewCardState extends State<DailyOverviewCard> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _nutritionData;
  Map<String, dynamic>? _waterData;
  List<FlSpot> _hourlyCalories = [];

  @override
  void initState() {
    super.initState();
    _loadDailyData();
  }

  @override
  void didUpdateWidget(DailyOverviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate != widget.selectedDate) {
      _loadDailyData();
    }
  }

  Future<void> _loadDailyData() async {
    try {
      setState(() => _isLoading = true);

      // Get start and end of selected date
      final startOfDay = DateTime(
        widget.selectedDate.year,
        widget.selectedDate.month,
        widget.selectedDate.day,
      );
      final endOfDay = startOfDay.add(const Duration(days: 1));

      // Get user's goals
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();
      
      final goals = userDoc.data()?['goals'] as Map<String, dynamic>? ?? {
        'calories': 2000,
        'protein': 150,
        'carbs': 200,
        'fat': 67,
        'waterIntake': 2000,
      };

      // Get food entries for the day
      final foodEntries = await FirebaseFirestore.instance
          .collection('food_entries')
          .where('userId', isEqualTo: widget.userId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      // Calculate nutrition totals
      double totalCalories = 0;
      double totalProtein = 0;
      double totalCarbs = 0;
      double totalFat = 0;
      Map<int, double> caloriesByHour = {};

      for (var doc in foodEntries.docs) {
        final data = doc.data();
        totalCalories += (data['calories'] as num).toDouble();
        totalProtein += (data['protein'] as num).toDouble();
        totalCarbs += (data['carbs'] as num).toDouble();
        totalFat += (data['fat'] as num).toDouble();

        // Group calories by hour for graph
        final timestamp = (data['timestamp'] as Timestamp).toDate();
        final hour = timestamp.hour;
        caloriesByHour[hour] = (caloriesByHour[hour] ?? 0) + data['calories'];
      }

      // Get water entries for the day
      final waterEntries = await FirebaseFirestore.instance
          .collection('water_entries')
          .where('userId', isEqualTo: widget.userId)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      // Calculate water total
      double totalWater = 0;
      for (var doc in waterEntries.docs) {
        totalWater += (doc.data()['amount'] as num).toDouble();
      }

      // Create hourly calories graph data
      _hourlyCalories = List.generate(24, (hour) {
        return FlSpot(hour.toDouble(), caloriesByHour[hour] ?? 0);
      });

      // Update state with fetched data
      if (!mounted) return;
      setState(() {
        _nutritionData = {
          'current': {
            'calories': totalCalories,
            'protein': totalProtein,
            'carbs': totalCarbs,
            'fat': totalFat,
          },
          'goals': goals,
        };
        _waterData = {
          'current': totalWater,
          'goal': goals['waterIntake'],
        };
        _isLoading = false;
        _error = null;
      });

    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error loading daily data: $e';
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
                onPressed: _loadDailyData,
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
                  'Daily Overview',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: widget.onDateSelect,
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Calorie Graph
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  lineBarsData: [
                    LineChartBarData(
                      spots: _hourlyCalories,
                      isCurved: true,
                      dotData: FlDotData(show: false),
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
                          if (value % 6 == 0) {
                            return Text(
                              '${value.toInt()}:00',
                              style: const TextStyle(fontSize: 10),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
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
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Nutrition Progress
            ..._buildNutrientProgress(
              'Calories',
              _nutritionData!['current']['calories'],
              _nutritionData!['goals']['calories'].toDouble(),
              Colors.blue,
            ),
            const SizedBox(height: 8),
            ..._buildNutrientProgress(
              'Protein',
              _nutritionData!['current']['protein'],
              _nutritionData!['goals']['protein'].toDouble(),
              Colors.green,
              'g',
            ),
            const SizedBox(height: 8),
            ..._buildNutrientProgress(
              'Carbs',
              _nutritionData!['current']['carbs'],
              _nutritionData!['goals']['carbs'].toDouble(),
              Colors.orange,
              'g',
            ),
            const SizedBox(height: 8),
            ..._buildNutrientProgress(
              'Fat',
              _nutritionData!['current']['fat'],
              _nutritionData!['goals']['fat'].toDouble(),
              Colors.red,
              'g',
            ),
            const SizedBox(height: 16),

            // Water Progress
            Text(
              'Water Intake',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: _waterData!['current'] / _waterData!['goal'],
              minHeight: 10,
              backgroundColor: Colors.blue.withOpacity(0.1),
              color: Colors.blue,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_waterData!['current'].toInt()}ml',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Goal: ${_waterData!['goal'].toInt()}ml',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildNutrientProgress(
    String label,
    double current,
    double goal,
    Color color, [
    String unit = '',
  ]) {
    final progress = (current / goal).clamp(0.0, 1.0);
    
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text('${current.toInt()}/${goal.toInt()}$unit'),
        ],
      ),
      const SizedBox(height: 4),
      LinearProgressIndicator(
        value: progress,
        minHeight: 10,
        backgroundColor: color.withOpacity(0.1),
        color: color,
      ),
    ];
  }
}