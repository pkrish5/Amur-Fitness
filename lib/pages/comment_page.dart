// lib/comment_page.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timeago/timeago.dart' as timeago;

class CommentPage extends StatefulWidget {
  final String postId;

  const CommentPage({
    Key? key,
    required this.postId,
  }) : super(key: key);

  @override
  _CommentPageState createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isPosting = false;
  DocumentSnapshot? _postData;

  @override
  void initState() {
    super.initState();
    _loadPostData();
  }

  // Load the original post data to display at the top of the comments
  Future<void> _loadPostData() async {
    try {
      final postDoc = await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .get();
      
      if (mounted) {
        setState(() {
          _postData = postDoc;
        });
      }
    } catch (e) {
      _showErrorSnackBar('Error loading post: $e');
    }
  }

  // Post a new comment
  Future<void> _postComment() async {
    final comment = _commentController.text.trim();
    if (comment.isEmpty || _isPosting) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showErrorSnackBar('Please sign in to comment');
      return;
    }

    setState(() {
      _isPosting = true;
    });

    try {
      // Get user data
      final userData = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      // Create the comment
      await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .add({
        'text': comment,
        'userId': user.uid,
        'username': userData['username'] ?? 'Anonymous',
        'profileImageUrl': userData['profileImageUrl'] ?? '',
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Update comment count on the post
      await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .update({
        'comments': FieldValue.increment(1),
      });

      // Clear the input field
      _commentController.clear();
      _focusNode.unfocus();
    } catch (e) {
      _showErrorSnackBar('Error posting comment: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isPosting = false;
        });
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Widget _buildOriginalPost() {
    if (_postData == null) {
      return const SizedBox.shrink();
    }

    final post = _postData!.data() as Map<String, dynamic>;
    return Card(
      margin: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundImage: post['profileImageUrl'] != null && post['profileImageUrl'].toString().isNotEmpty
                  ? NetworkImage(post['profileImageUrl'])
                  : null,
              child: post['profileImageUrl'] == null || post['profileImageUrl'].toString().isEmpty
                  ? const Icon(Icons.person)
                  : null,
            ),
            title: Text('@${post['username'] ?? 'Anonymous'}'),
            subtitle: Text(post['community'] ?? ''),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(post['text'] ?? ''),
          ),
          if (post['imageUrl'] != null && post['imageUrl'].toString().isNotEmpty)
            Image.network(
              post['imageUrl'],
              fit: BoxFit.cover,
              width: double.infinity,
              errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Comments'),
      ),
      body: Column(
        children: [
          // Original post
          _buildOriginalPost(),

          // Comments list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .doc(widget.postId)
                  .collection('comments')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final comments = snapshot.data!.docs;

                if (comments.isEmpty) {
                  return const Center(
                    child: Text('No comments yet. Be the first to comment!'),
                  );
                }

                return ListView.builder(
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    final comment = comments[index].data() as Map<String, dynamic>;
                    final timestamp = comment['timestamp'] as Timestamp?;
                    
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: comment['profileImageUrl'] != null &&
                                  comment['profileImageUrl'].toString().isNotEmpty
                              ? NetworkImage(comment['profileImageUrl'])
                              : null,
                          child: comment['profileImageUrl'] == null ||
                                  comment['profileImageUrl'].toString().isEmpty
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        title: Row(
                          children: [
                            Text(
                              '@${comment['username'] ?? 'Anonymous'}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            if (timestamp != null)
                              Text(
                                timeago.format(timestamp.toDate()),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(comment['text']),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Comment input
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    focusNode: _focusNode,
                    decoration: InputDecoration(
                      hintText: 'Add a comment...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _postComment(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _isPosting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  onPressed: _isPosting ? null : _postComment,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}