// lib/home_page.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'user_page.dart';
import 'new_post_page.dart';
import 'browse_communities_page.dart';
import 'comment_page.dart';
import 'fitness_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  final user = FirebaseAuth.instance.currentUser;

 Widget _buildMainFeed() {
  return Stack(
    children: [
      Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                var posts = snapshot.data!.docs;

                if (posts.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'No posts yet!',
                          style: TextStyle(fontSize: 18),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => _createNewPost(),
                          child: const Text('Create First Post'),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() {});
                  },
                  child: ListView.builder(
                    itemCount: posts.length,
                    itemBuilder: (context, index) {
                      var post = posts[index];
                      return _buildPostCard(post);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      Positioned(
        bottom: 16,
        right: 16,
        child: ElevatedButton.icon(
          onPressed: _createNewPost,
          icon: const Icon(Icons.add_box),
          label: const Text('New Post'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            elevation: 4,
          ),
        ),
      ),
    ],
  );
}
  Widget _buildPostCard(DocumentSnapshot post) {
    Map<String, dynamic> postData = post.data() as Map<String, dynamic>;
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundImage: postData['profileImageUrl'] != null && postData['profileImageUrl'].toString().isNotEmpty
                  ? NetworkImage(postData['profileImageUrl'])
                  : null,
              child: postData['profileImageUrl'] == null || postData['profileImageUrl'].toString().isEmpty
                  ? const Icon(Icons.person)
                  : null,
            ),
            title: Text('@${postData['username'] ?? 'Anonymous'}'),
            subtitle: Text(postData['community'] ?? ''),
            trailing: PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'report',
                  child: Text('Report'),
                ),
              ],
              onSelected: (value) {
                if (value == 'report') {
                  // Implement report functionality
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Post reported')),
                  );
                }
              },
            ),
          ),
          if (postData['imageUrl'] != null && postData['imageUrl'].toString().isNotEmpty)
            Container(
              constraints: const BoxConstraints(
                maxHeight: 400,
              ),
              width: double.infinity,
              child: Image.network(
                postData['imageUrl'],
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(Icons.error_outline, size: 50, color: Colors.red),
                  );
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                          : null,
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              postData['text'] ?? '',
              style: const TextStyle(fontSize: 16),
            ),
          ),
          if (postData['tags'] != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Wrap(
                spacing: 6.0,
                children: (postData['tags'] as List<dynamic>).map((tag) =>
                  Chip(
                    label: Text('#$tag'),
                    backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                  )
                ).toList(),
              ),
            ),
          ButtonBar(
            children: [
              TextButton.icon(
                icon: const Icon(Icons.comment),
                label: const Text('Comments'),
                onPressed: () => _navigateToComments(post.id),
              ),
              TextButton.icon(
                icon: const Icon(Icons.favorite_border),
                label: const Text('Like'),
                onPressed: () => _likePost(post.id),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _navigateToComments(String postId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CommentPage(postId: postId),
      ),
    );
  }

  void _likePost(String postId) {
    // Implement like functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Liking posts coming soon!')),
    );
  }

  void _createNewPost() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => NewPostPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Amur'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Friend requests coming soon!')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notifications coming soon!')),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildMainFeed(),
          BrowseCommunitiesPage(),
          const Center(child: Text('Inspiration Coming Soon')),
           FitnessPage( 
            userId: FirebaseAuth.instance.currentUser?.uid ?? '',
            ), // Add this lin
          UserPage(),
        ],
      ),
      
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.group),
            label: 'Communities',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.lightbulb),
            label: 'Inspiration',
          ),
            BottomNavigationBarItem(
           icon: Icon(Icons.fitness_center), // Add this item
           label: 'Fitness',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).primaryColor,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}