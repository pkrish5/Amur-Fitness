

/*
// lib/services/notification_handler.dart
import 'package:amur/friend_request.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationHandler {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String userId;

  NotificationHandler(this.userId);

  Stream<List<FriendRequest>> getPendingRequests() {
    return _db
        .collection('users')
        .doc(userId)
        .collection('friendRequests')
        .where('status', isEqualTo: 'pending')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => FriendRequest.fromMap(doc.id, doc.data()))
            .toList());
  }
}
*/