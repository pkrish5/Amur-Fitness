// lib/services/streak_notification_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class StreakNotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  // Initialize notification settings
  Future<void> initialize() async {
    const initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initializationSettingsIOS = DarwinInitializationSettings();
    const initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );
    await _notifications.initialize(initializationSettings);
  }

  // Check all streaks and goals
  Future<void> checkAndUpdateAllStreaks(String userId) async {
    final userDoc = await _db.collection('users').doc(userId).get();
    if (!userDoc.exists) return;

    final userData = userDoc.data()!;
    final goals = userData['goals'] as Map<String, dynamic>? ?? {};
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    // Get today's entries
    final startOfDay = Timestamp.fromDate(today);
    final endOfDay = Timestamp.fromDate(today.add(const Duration(days: 1)));

    // Check water streak
    await _checkWaterStreak(userId, goals, startOfDay, endOfDay);

    // Check nutrition streaks
    await _checkNutritionStreak(userId, goals, startOfDay, endOfDay);

    // Future implementations:
    // await _checkStepStreak(userId, goals, startOfDay, endOfDay);
    // await _checkWorkoutStreak(userId, goals, startOfDay, endOfDay);
  }

  Future<void> _checkWaterStreak(
    String userId,
    Map<String, dynamic> goals,
    Timestamp startOfDay,
    Timestamp endOfDay,
  ) async {
    final waterGoal = goals['waterIntake'] ?? 2000.0; // Default 2L
    
    // Get today's water entries
    final waterEntries = await _db
        .collection('water_entries')
        .where('userId', isEqualTo: userId)
        .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
        .where('timestamp', isLessThan: endOfDay)
        .get();

    // Calculate total water intake
    double totalWater = 0;
    for (var entry in waterEntries.docs) {
      totalWater += entry['amount'];
    }

    // Check if close to end of day and goal not met
    final now = DateTime.now();
    if (now.hour >= 20 && totalWater < waterGoal) {
      final remaining = waterGoal - totalWater;
      await _scheduleNotification(
        'Water Goal Reminder',
        'Don\'t break your streak! You need ${(remaining / 1000).toStringAsFixed(1)}L more water today.',
      );
    }

    // Update water streak
    if (totalWater >= waterGoal) {
      await _updateStreak(userId, 'waterStreak');
    }
  }

  Future<void> _checkNutritionStreak(
    String userId,
    Map<String, dynamic> goals,
    Timestamp startOfDay,
    Timestamp endOfDay,
  ) async {
    // Get today's food entries
    final foodEntries = await _db
        .collection('food_entries')
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: startOfDay)
        .where('date', isLessThan: endOfDay)
        .get();

    // Calculate totals
    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    for (var entry in foodEntries.docs) {
      final data = entry.data();
      totalCalories += data['calories'] ?? 0;
      totalProtein += data['protein'] ?? 0;
      totalCarbs += data['carbs'] ?? 0;
      totalFat += data['fat'] ?? 0;
    }

    // Check goals
    final calorieGoal = goals['calories'] ?? 2000;
    final proteinGoal = goals['protein'] ?? 150;
    final carbsGoal = goals['carbs'] ?? 200;
    final fatGoal = goals['fat'] ?? 67;

    // Check if close to end of day and goals not met
    final now = DateTime.now();
    if (now.hour >= 20) {
      List<String> missedGoals = [];
      
      if (totalCalories < calorieGoal) {
        missedGoals.add('${(calorieGoal - totalCalories).round()} calories');
      }
      if (totalProtein < proteinGoal) {
        missedGoals.add('${(proteinGoal - totalProtein).round()}g protein');
      }
      
      if (missedGoals.isNotEmpty) {
        await _scheduleNotification(
          'Nutrition Goal Reminder',
          'Don\'t break your streak! You still need: ${missedGoals.join(', ')}',
        );
      }
    }

    // Update nutrition streaks
    if (totalCalories >= calorieGoal) {
      await _updateStreak(userId, 'calorieStreak');
    }
    if (totalProtein >= proteinGoal && totalCarbs >= carbsGoal && totalFat >= fatGoal) {
      await _updateStreak(userId, 'macroStreak');
    }
  }

  Future<void> _updateStreak(String userId, String streakType) async {
    final userDoc = await _db.collection('users').doc(userId).get();
    if (!userDoc.exists) return;

    final userData = userDoc.data()!;
    final lastUpdate = userData['${streakType}LastUpdate']?.toDate() ?? DateTime.now();
    final currentStreak = userData[streakType] ?? 0;

    final today = DateTime.now();
    final difference = today.difference(lastUpdate).inDays;

    int newStreak = currentStreak;
    if (difference == 0) {
      // Already updated today
      return;
    } else if (difference == 1) {
      // Yesterday was last update, increment streak
      newStreak++;
    } else {
      // More than one day gap, reset streak
      newStreak = 1;
    }

    await _db.collection('users').doc(userId).update({
      streakType: newStreak,
      '${streakType}LastUpdate': Timestamp.now(),
    });
  }

  Future<void> _scheduleNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'streak_channel',
      'Streak Notifications',
      importance: Importance.high,
      priority: Priority.high,
    );
    const iOSDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iOSDetails,
    );

    await _notifications.show(
      DateTime.now().millisecond, // Unique ID
      title,
      body,
      details,
    );
  }

  // Future implementations:
  // Future<void> _checkStepStreak(String userId, Map<String, dynamic> goals, 
  //     Timestamp startOfDay, Timestamp endOfDay) async {
  //   // Implement step tracking logic
  // }

  // Future<void> _checkWorkoutStreak(String userId, Map<String, dynamic> goals,
  //     Timestamp startOfDay, Timestamp endOfDay) async {
  //   // Implement workout tracking logic
  // }
}