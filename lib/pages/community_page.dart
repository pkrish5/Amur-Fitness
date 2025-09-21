import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityPage extends StatelessWidget {
  final String communityId;

  CommunityPage({required this.communityId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Community Posts'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('posts')
            .where('communityId', isEqualTo: communityId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Center(child: CircularProgressIndicator());
          }
          var posts = snapshot.data!.docs;
          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              var post = posts[index];
              return Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundImage: NetworkImage(post['profileImageUrl']),
                      ),
                      title: Text('@${post['username']}'),
                      subtitle: Text(post['community']),
                    ),
                    if (post['imageUrl'] != null)
                      Image.network(post['imageUrl']),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(post['text']),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
