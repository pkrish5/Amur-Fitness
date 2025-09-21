// lib/services/water_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class WaterService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Add a water entry
  Future<void> logWater(String userId, double amount, {String? note}) async {
    try {
      // First, add the entry
      await _db.collection('water_entries').add({
        'userId': userId,
        'amount': amount,
        'timestamp': FieldValue.serverTimestamp(),
        'note': note,
      });

      // Then update the daily total
      final today = DateTime.now();
      final dateKey = '${today.year}-${today.month}-${today.day}';

      await _db.collection('users').doc(userId).set({
        'waterIntake': {
          dateKey: FieldValue.increment(amount)
        }
      }, SetOptions(merge: true));

      print('Water logged successfully: $amount ml'); // Debug print
    } catch (e) {
      print('Error logging water: $e'); // Debug print
      rethrow;
    }
  }

  // Get water entries for today
  Stream<QuerySnapshot> getWaterEntriesForDate(String userId, DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _db
        .collection('water_entries')
        .where('userId', isEqualTo: userId)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay))
        .snapshots();
  }

  // Get daily total
  Future<double> getDailyTotal(String userId) async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    try {
      final snapshot = await _db
          .collection('water_entries')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      double total = 0;
      for (var doc in snapshot.docs) {
        total += (doc.data()['amount'] as num).toDouble();
      }
      return total;
    } catch (e) {
      print('Error getting daily total: $e'); // Debug print
      return 0;
    }
  }
}