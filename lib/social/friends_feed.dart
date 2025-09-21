// lib/screens/social/friends_feed.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FriendsFeedPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text('Friends Feed'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .collection('friends')
            .snapshots(),
        builder: (context, friendsSnapshot) {
          if (!friendsSnapshot.hasData) {
            return Center(child: CircularProgressIndicator());
          }

          List<String> friendIds = friendsSnapshot.data!.docs
              .map((doc) => doc.id)
              .toList();

          if (friendIds.isEmpty) {
            return Center(
              child: Text('Add friends to see their updates!'),
            );
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('posts')
                .where('userId', whereIn: friendIds)
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, postsSnapshot) {
              if (!postsSnapshot.hasData) {
                return Center(child: CircularProgressIndicator());
              }

              return ListView.builder(
                itemCount: postsSnapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  var post = postsSnapshot.data!.docs[index];
                  return FriendPostCard(
                    userId: post['userId'],
                    text: post['text'],
                    imageUrl: post['imageUrl'],
                    timestamp: (post['timestamp'] as Timestamp).toDate(),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class FriendPostCard extends StatelessWidget {
  final String userId;
  final String text;
  final String? imageUrl;
  final DateTime timestamp;

  const FriendPostCard({
    required this.userId,
    required this.text,
    this.imageUrl,
    required this.timestamp,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Card(child: Center(child: CircularProgressIndicator()));
        }

        var userData = snapshot.data!.data() as Map<String, dynamic>;
        return Card(
          margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundImage: NetworkImage(userData['profileImageUrl']),
                ),
                title: Text('@${userData['username']}'),
                subtitle: Text(
                  '${timestamp.difference(DateTime.now()).inMinutes.abs()} minutes ago',
                ),
              ),
              if (imageUrl != null)
                Image.network(
                  imageUrl!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(text),
              ),
              ButtonBar(
                children: [
                  IconButton(
                    icon: Icon(Icons.favorite_border),
                    onPressed: () {
                      // Implement like functionality
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.comment),
                    onPressed: () {
                      // Navigate to comments
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

