import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';

class NewPostPage extends StatefulWidget {
  @override
  _NewPostPageState createState() => _NewPostPageState();
}

class _NewPostPageState extends State<NewPostPage> {
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _communityController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();
  XFile? _imageFile;
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  void _debugPrint(String message) {
    print('DEBUG: $message');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _createPost() async {
    // Validation
    if (_textController.text.isEmpty || _communityController.text.isEmpty) {
      _debugPrint('Please fill in required fields');
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      _debugPrint('Starting post creation...');
      
      // Check authentication
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Not authenticated');
      }
      _debugPrint('User authenticated: ${user.uid}');

      // Handle image upload
      String? imageUrl;
      if (_imageFile != null) {
        _debugPrint('Starting image upload...');
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        final Reference storageRef = FirebaseStorage.instance
            .ref()
            .child('post_images')
            .child(fileName);

        final UploadTask uploadTask = storageRef.putFile(File(_imageFile!.path));
        
        final TaskSnapshot uploadSnapshot = await uploadTask;
        imageUrl = await uploadSnapshot.ref.getDownloadURL();
        _debugPrint('Image uploaded successfully: $imageUrl');
      }

      // Get user data
      _debugPrint('Fetching user data...');
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!userDoc.exists) {
        _debugPrint('User document not found, creating basic profile...');
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'username': user.email?.split('@')[0] ?? 'Anonymous',
          'profileImageUrl': '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Prepare post data
      _debugPrint('Preparing post data...');
      final postData = {
        'userId': user.uid,
        'text': _textController.text.trim(),
        'community': _communityController.text.trim(),
        'imageUrl': imageUrl,
        'username': userDoc.data()?['username'] ?? user.email?.split('@')[0] ?? 'Anonymous',
        'profileImageUrl': userDoc.data()?['profileImageUrl'] ?? '',
        'tags': _tagsController.text
            .split(',')
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toList(),
        'timestamp': FieldValue.serverTimestamp(),
        'likes': 0,
        'comments': 0,
      };

      // Create post in Firestore
      _debugPrint('Creating post in Firestore...');
      DocumentReference postRef = await FirebaseFirestore.instance
          .collection('posts')
          .add(postData);
      
      _debugPrint('Post created successfully with ID: ${postRef.id}');

      // Update the community document to include the post
      _debugPrint('Updating community document...');
      await FirebaseFirestore.instance
          .collection('communities')
          .where('name', isEqualTo: _communityController.text.trim())
          .get()
          .then((querySnapshot) async {
            if (querySnapshot.docs.isNotEmpty) {
              await querySnapshot.docs.first.reference.update({
                'postCount': FieldValue.increment(1),
                'lastPostAt': FieldValue.serverTimestamp(),
              });
            }
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post created successfully!')),
        );
        Navigator.pop(context);
      }

    } catch (e, stackTrace) {
      _debugPrint('Error creating post: $e');
      print('Stack trace: $stackTrace');
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );
      setState(() {
        _imageFile = pickedFile;
      });
      _debugPrint('Image picked successfully');
    } catch (e) {
      _debugPrint('Error picking image: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Post'),
        actions: [
          if (!_isUploading)
            TextButton(
              onPressed: _createPost,
              child: const Text(
                'Post',
                style: TextStyle(
                  color: Color(0xFF7F4F24),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: _isUploading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Creating post...'),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _communityController,
                    decoration: const InputDecoration(
                      labelText: 'Community*',
                      border: OutlineInputBorder(),
                      hintText: 'Enter community name',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _textController,
                    decoration: const InputDecoration(
                      labelText: 'What\'s on your mind?*',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 5,
                    maxLength: 500,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _tagsController,
                    decoration: const InputDecoration(
                      labelText: 'Tags (comma-separated)',
                      border: OutlineInputBorder(),
                      hintText: 'fitness, motivation, progress',
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_imageFile == null)
                    OutlinedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.add_photo_alternate),
                      label: const Text('Add Photo'),
                    )
                  else
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(_imageFile!.path),
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _imageFile = null),
                          child: const Text('Remove Photo'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _communityController.dispose();
    _tagsController.dispose();
    super.dispose();
  }
}