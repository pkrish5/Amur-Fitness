// lib/widgets/daily_nutrition_card.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
//import 'package:fl_chart/fl_chart.dart';

class DailyNutritionCard extends StatelessWidget {
  final String userId;
  final DateTime selectedDate;

  const DailyNutritionCard({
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
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Card(
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final goals = userData['goals'] as Map<String, dynamic>? ?? {
          'calories': 2000,
          'protein': 150,
          'carbs': 200,
          'fat': 67,
        };

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Nutrition',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                _buildNutrientProgress(
                  context,
                  'Calories',
                  1500, // Replace with actual data
                  goals['calories'].toDouble(),
                  Colors.blue,
                ),
                const SizedBox(height: 8),
                _buildNutrientProgress(
                  context,
                  'Protein',
                  75, // Replace with actual data
                  goals['protein'].toDouble(),
                  Colors.green,
                  'g',
                ),
                const SizedBox(height: 8),
                _buildNutrientProgress(
                  context,
                  'Carbs',
                  150, // Replace with actual data
                  goals['carbs'].toDouble(),
                  Colors.orange,
                  'g',
                ),
                const SizedBox(height: 8),
                _buildNutrientProgress(
                  context,
                  'Fat',
                  45, // Replace with actual data
                  goals['fat'].toDouble(),
                  Colors.red,
                  'g',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNutrientProgress(
    BuildContext context,
    String label,
    double current,
    double goal,
    Color color, [
    String unit = '',
  ]) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text('$current/$goal$unit'),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: (current / goal).clamp(0.0, 1.0),
          backgroundColor: Colors.grey[200],
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ],
    );
  }
}