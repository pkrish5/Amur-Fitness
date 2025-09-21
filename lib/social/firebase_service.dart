// lib/services/firebase_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  static String? get currentUserId => _auth.currentUser?.uid;

  // Check if user is authenticated
  static bool get isAuthenticated => _auth.currentUser != null;

  // Get posts stream
  static Stream<QuerySnapshot> getPostsStream() {
    return _firestore
        .collection('posts')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Get user's posts
  static Stream<QuerySnapshot> getUserPosts(String userId) {
    return _firestore
        .collection('posts')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Create a new post
  static Future<void> createPost({
    required String text,
    required String community,
    String? imageUrl,
    List<String>? tags,
  }) async {
    if (!isAuthenticated) throw Exception('User not authenticated');

    await _firestore.collection('posts').add({
      'userId': currentUserId,
      'text': text,
      'community': community,
      'imageUrl': imageUrl,
      'tags': tags ?? [],
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // Get user data
  static Future<DocumentSnapshot> getUserData(String userId) {
    return _firestore.collection('users').doc(userId).get();
  }

  // Update user profile
  static Future<void> updateUserProfile({
    required String userId,
    String? username,
    String? profileImageUrl,
  }) {
    Map<String, dynamic> updates = {};
    if (username != null) updates['username'] = username;
    if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;
    
    return _firestore.collection('users').doc(userId).update(updates);
  }
}