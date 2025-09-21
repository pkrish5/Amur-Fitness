// lib/models/friend_request.dart

import 'package:cloud_firestore/cloud_firestore.dart';
class FriendRequestHandler {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  Future<void> sendFriendRequest(String currentUserId, String receiverId) async {
    final request = FriendRequest(
      id: '', // Firestore will generate
      senderId: currentUserId,
      receiverId: receiverId,
      timestamp: DateTime.now(),
      status: 'pending'
    );
    
    await _db
      .collection('users')
      .doc(receiverId)
      .collection('friendRequests')
      .add(request.toMap());
  }

  Future<void> acceptFriendRequest(String requestId, String currentUserId, String senderId) async {
    // Add to friends collection for both users
    final batch = _db.batch();
    
    batch.set(
      _db.collection('users').doc(currentUserId).collection('friends').doc(senderId),
      {'timestamp': DateTime.now()}
    );
    
    batch.set(
      _db.collection('users').doc(senderId).collection('friends').doc(currentUserId),
      {'timestamp': DateTime.now()}
    );
    
    // Update request status
    batch.update(
      _db.collection('users').doc(currentUserId).collection('friendRequests').doc(requestId),
      {'status': 'accepted'}
    );
    
    await batch.commit();
  }
}

class FriendRequest {
  final String id;
  final String senderId;
  final String receiverId;
  final DateTime timestamp;
  final String status; // 'pending', 'accepted', 'rejected'

  FriendRequest({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.timestamp,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'timestamp': timestamp,
      'status': status,
    };
  }

  static FriendRequest fromMap(String id, Map<String, dynamic> map) {
    return FriendRequest(
      id: id,
      senderId: map['senderId'],
      receiverId: map['receiverId'],
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      status: map['status'],
    );
  }
}

