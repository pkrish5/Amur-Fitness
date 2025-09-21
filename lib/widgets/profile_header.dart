// lib/widgets/profile_header.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class ProfileHeader extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;
  final VoidCallback onUpdate;

  const ProfileHeader({
    Key? key,
    required this.userId,
    required this.userData,
    required this.onUpdate,
  }) : super(key: key);

  @override
  State<ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<ProfileHeader> {
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      
      if (image == null) return;

      setState(() => _isUploading = true);

      // Create storage reference
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_images')
          .child(widget.userId)
          .child('profile.jpg');

      // Upload image
      await storageRef.putFile(File(image.path));

      // Get download URL
      final imageUrl = await storageRef.getDownloadURL();

      // Update user profile
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .update({'profileImageUrl': imageUrl});

      widget.onUpdate();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating profile image: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
      ),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: SafeArea(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Streak Column
                _buildStatColumn(
                  context,
                  'Streak',
                  '${widget.userData['streak'] ?? 0}',
                  'days',
                  Icons.local_fire_department,
                  Colors.orange,
                ),

                // Profile Image
                Column(
                  children: [
                    Stack(
                      children: [
                        GestureDetector(
                          onTap: _isUploading ? null : _pickAndUploadImage,
                          child: CircleAvatar(
                            radius: 40,
                            backgroundImage: widget.userData['profileImageUrl'] != null && 
                                           widget.userData['profileImageUrl'].toString().isNotEmpty
                                ? NetworkImage(widget.userData['profileImageUrl'])
                                : null,
                            child: _isUploading
                                ? const CircularProgressIndicator()
                                : (widget.userData['profileImageUrl'] == null || 
                                   widget.userData['profileImageUrl'].toString().isEmpty
                                    ? const Icon(Icons.person, size: 40, color: Colors.white)
                                    : null),
                          ),
                        ),
                        if (!_isUploading)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.edit,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.userData['username'] ?? 'User',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.userData['isPremium'] ?? false)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.stars, color: Colors.amber, size: 16),
                          SizedBox(width: 4),
                          Text(
                            'Premium',
                            style: TextStyle(
                              color: Colors.amber,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),

                // Progress Column
                _buildStatColumn(
                  context,
                  'Progress',
                  '${(widget.userData['weightProgress'] ?? 0.0).abs().toStringAsFixed(1)}',
                  'lbs lost',
                  Icons.trending_down,
                  Colors.green,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(
    BuildContext context,
    String label,
    String value,
    String unit,
    IconData icon,
    Color color,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        Text(
          unit,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}