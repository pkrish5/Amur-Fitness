// lib/services/streak_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class StreakService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> checkAndUpdateStreak(String userId) async {
    try {
      // Get user document
      final userDoc = await _db.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};
      
      final DateTime now = DateTime.now();
      final DateTime today = DateTime(now.year, now.month, now.day);
      
      final Timestamp? lastActivityTimestamp = userData['lastActivityDate'];
      final DateTime lastActivityDate = lastActivityTimestamp?.toDate() ?? today;
      final DateTime normalizedLastActivity = DateTime(
        lastActivityDate.year,
        lastActivityDate.month,
        lastActivityDate.day,
      );

      // Calculate difference in days
      final difference = today.difference(normalizedLastActivity).inDays;

      // Get current streak
      int currentStreak = userData['streak'] ?? 0;

      // Update streak based on the difference
      if (difference == 0) {
        // Already logged today, no change needed
        return;
      } else if (difference == 1) {
        // Yesterday was last activity, increment streak
        currentStreak++;
      } else {
        // More than one day gap, reset streak
        currentStreak = 1;
      }

      // Update user document
      await _db.collection('users').doc(userId).update({
        'streak': currentStreak,
        'lastActivityDate': Timestamp.fromDate(today),
      });
    } catch (e) {
      print('Error updating streak: $e');
    }
  }

  Future<void> updateActivityAndStreak(String userId) async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      // Check if user has already logged activity today
      final foodEntries = await _db
          .collection('food_entries')
          .where('userId', isEqualTo: userId)
          .where('date', isGreaterThanOrEqualTo: startOfDay)
          .where('date', isLessThan: endOfDay)
          .limit(1)
          .get();

      final workoutEntries = await _db
          .collection('workouts')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
          .where('timestamp', isLessThan: endOfDay)
          .limit(1)
          .get();

      if (foodEntries.docs.isNotEmpty || workoutEntries.docs.isNotEmpty) {
        await checkAndUpdateStreak(userId);
      }
    } catch (e) {
      print('Error updating activity and streak: $e');
    }
  }

  Future<double> calculateWeightProgress(String userId) async {
    try {
      // Get weight logs ordered by date
      final weightLogs = await _db
          .collection('users')
          .doc(userId)
          .collection('weight_logs')
          .orderBy('date', descending: true)
          .limit(2)  // Get latest two for comparison
          .get();

      if (weightLogs.docs.length < 2) return 0.0;

      // Get first (most recent) and last weight
      final latestWeight = weightLogs.docs.first.data()['weight'] as double;
      final previousWeight = weightLogs.docs.last.data()['weight'] as double;

      // Convert from kg to lbs
      final weightChangeLbs = (previousWeight - latestWeight) * 2.20462;

      return weightChangeLbs;
    } catch (e) {
      print('Error calculating weight progress: $e');
      return 0.0;
    }
  }
}