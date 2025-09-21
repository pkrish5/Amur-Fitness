// lib/widgets/water_intake_card.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/water_service.dart';
import 'water_tracking_dialog.dart';

class WaterIntakeCard extends StatelessWidget {
  final String userId;

  const WaterIntakeCard({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final waterService = WaterService();

    return StreamBuilder<DocumentSnapshot>(
      // First get the user's goals
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
        final goals = userData?['goals'] as Map<String, dynamic>? ?? {};
        final waterGoal = (goals['waterIntake'] as num?)?.toDouble() ?? 2000.0;

        // Then get the water entries
        return StreamBuilder<QuerySnapshot>(
          stream: waterService.getWaterEntriesForDate(userId, DateTime.now()),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('Error: ${snapshot.error}');
            }

            // Calculate total water intake
            double totalIntake = 0;
            if (snapshot.hasData) {
              for (var doc in snapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                totalIntake += (data['amount'] as num).toDouble();
              }
            }

            return Column(
              children: [
                _buildNutrientProgress(
                  context,
                  'Water',
                  totalIntake,
                  waterGoal,
                  'ml',
                  Colors.blue,
                  onAdd: () => showDialog(
                    context: context,
                    builder: (context) => WaterTrackingDialog(userId: userId),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildNutrientProgress(
    BuildContext context,
    String label,
    double current,
    double goal,
    String unit,
    Color color, {
    VoidCallback? onAdd,
  }) {
    final progress = goal > 0 ? (current / goal).clamp(0.0, 1.0) : 0.0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text('${current.toInt()}/${goal.toInt()} $unit'),
          ],
        ),
        const SizedBox(height: 4),
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: color.withOpacity(0.2),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 8,
              ),
            ),
            if (onAdd != null)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    onPressed: onAdd,
                    splashRadius: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}