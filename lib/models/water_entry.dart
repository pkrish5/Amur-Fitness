// lib/models/water_entry.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class WaterEntry {
  final String id;
  final String userId;
  final double amount; // Stored in milliliters
  final DateTime timestamp;
  final String? note;  // Optional note (e.g., "Morning bottle")

  WaterEntry({
    required this.id,
    required this.userId,
    required this.amount,
    required this.timestamp,
    this.note,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'amount': amount,
      'timestamp': Timestamp.fromDate(timestamp),
      'note': note,
    };
  }

  static WaterEntry fromMap(String id, Map<String, dynamic> map) {
    return WaterEntry(
      id: id,
      userId: map['userId'],
      amount: map['amount'].toDouble(),
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      note: map['note'],
    );
  }
}

class WaterPreset {
  final String id;
  final String userId;
  final String name;
  final double amount; // Stored in milliliters
  final int usageCount;
  final DateTime lastUsed;

  WaterPreset({
    required this.id,
    required this.userId,
    required this.name,
    required this.amount,
    required this.usageCount,
    required this.lastUsed,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'amount': amount,
      'usageCount': usageCount,
      'lastUsed': Timestamp.fromDate(lastUsed),
    };
  }

  static WaterPreset fromMap(String id, Map<String, dynamic> map) {
    return WaterPreset(
      id: id,
      userId: map['userId'],
      name: map['name'],
      amount: map['amount'].toDouble(),
      usageCount: map['usageCount'],
      lastUsed: (map['lastUsed'] as Timestamp).toDate(),
    );
  }

  WaterPreset copyWith({
    String? id,
    String? userId,
    String? name,
    double? amount,
    int? usageCount,
    DateTime? lastUsed,
  }) {
    return WaterPreset(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      usageCount: usageCount ?? this.usageCount,
      lastUsed: lastUsed ?? this.lastUsed,
    );
  }
}