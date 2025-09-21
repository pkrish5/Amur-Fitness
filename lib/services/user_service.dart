// lib/services/user_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Initialize user data when they first sign up or ensure it exists on login
  Future<void> initializeUserData(User user) async {
    final userDoc = await _firestore.collection('users').doc(user.uid).get();

    if (!userDoc.exists) {
      // Create default user data
      await _firestore.collection('users').doc(user.uid).set({
        'email': user.email,
        'username': user.email?.split('@')[0] ?? 'User',
        'createdAt': FieldValue.serverTimestamp(),
        'lastLogin': FieldValue.serverTimestamp(),
        'profileImageUrl': '',
        'goals': {
          'calories': 2000,
          'protein': 150,
          'carbs': 200,
          'fat': 67,
          'waterIntake': 2000,
        },
        'streak': 0,
        'weightProgress': 0.0,
        'settings': {
          'useMetric': true,
          'dailyReminders': true,
          'weeklyReports': true,
        }
      });
    } else {
      // Update last login time
      await _firestore.collection('users').doc(user.uid).update({
        'lastLogin': FieldValue.serverTimestamp(),
      });
    }
  }

  // Get user's daily nutrition data for specific date
  Stream<QuerySnapshot> getDailyNutrition(String userId, DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _firestore
        .collection('food_entries')
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('date', isLessThan: Timestamp.fromDate(endOfDay))
        .snapshots();
  }

  // Get user's goals
  Stream<DocumentSnapshot> getUserGoals(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots();
  }

  // Update user goals
  Future<void> updateUserGoals(String userId, Map<String, dynamic> goals) async {
    await _firestore.collection('users').doc(userId).update({
      'goals': goals,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  // Log food entry
  Future<void> logFoodEntry(String userId, Map<String, dynamic> foodData) async {
    await _firestore.collection('food_entries').add({
      'userId': userId,
      ...foodData,
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Update user's streak
    await _updateStreak(userId);
  }

  // Update user's streak
  Future<void> _updateStreak(String userId) async {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    
    final userDoc = await _firestore.collection('users').doc(userId).get();
    final lastActivity = userDoc.data()?['lastActivity'] as Timestamp?;

    if (lastActivity != null) {
      final lastActivityDate = lastActivity.toDate();
      if (lastActivityDate.day == yesterday.day &&
          lastActivityDate.month == yesterday.month &&
          lastActivityDate.year == yesterday.year) {
        // User logged activity on consecutive days, increment streak
        await _firestore.collection('users').doc(userId).update({
          'streak': FieldValue.increment(1),
          'lastActivity': Timestamp.now(),
        });
      } else if (lastActivityDate.day != now.day ||
                 lastActivityDate.month != now.month ||
                 lastActivityDate.year != now.year) {
        // Reset streak if user missed a day
        await _firestore.collection('users').doc(userId).update({
          'streak': 1,
          'lastActivity': Timestamp.now(),
        });
      }
    } else {
      // First activity, start streak
      await _firestore.collection('users').doc(userId).update({
        'streak': 1,
        'lastActivity': Timestamp.now(),
      });
    }
  }
}