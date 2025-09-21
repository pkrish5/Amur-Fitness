// lib/screens/social/inspiration_feed.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class InspirationFeedPage extends StatelessWidget {
  final List<String> _inspirationalTags = [
    'motivation',
    'weightloss',
    'transformation',
    'progress',
    'achievement'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Inspiration'),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(50),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: _inspirationalTags.map((tag) {
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text('#$tag'),
                    onSelected: (selected) {
                      // Implement tag filtering
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('posts')
            .where('tags', arrayContainsAny: _inspirationalTags)
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Center(child: CircularProgressIndicator());
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var post = snapshot.data!.docs[index];
              return InspirationPostCard(
                userId: post['userId'],
                text: post['text'],
                imageUrl: post['imageUrl'],
                tags: List<String>.from(post['tags']),
                timestamp: (post['timestamp'] as Timestamp).toDate(),
              );
            },
          );
        },
      ),
    );
  }
}

class InspirationPostCard extends StatelessWidget {
  final String userId;
  final String text;
  final String? imageUrl;
  final List<String> tags;
  final DateTime timestamp;

  const InspirationPostCard({
    required this.userId,
    required this.text,
    this.imageUrl,
    required this.tags,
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
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  children: tags.map((tag) {
                    return Chip(
                      label: Text('#$tag'),
                      backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                    );
                  }).toList(),
                ),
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
                    icon: Icon(Icons.bookmark_border),
                    onPressed: () {
                      // Implement save functionality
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