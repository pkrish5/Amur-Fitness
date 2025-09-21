// lib/user_page.dart

import 'package:amur/widgets/editable_stats.dart';
import 'package:amur/widgets/profile_header.dart';
import 'package:amur/widgets/settings_section.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:logger/logger.dart' show Logger;
import 'get_started_survey.dart';

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  User? user;
  Map<String, dynamic> userData = {};
  File? _profileImage;
  bool isLoading = true;
  static final logger = Logger();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() {
      isLoading = true;
    });

    try {
      user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .get();

        if (doc.exists && doc.data() != null) {
          setState(() {
            userData = doc.data()!;
            isLoading = false;
          });
        } else {
          await _createDefaultUserData();
        }
      }
    } catch (e) {
      logger.e('Error loading user data: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      if (image == null) return;

      setState(() {
        _profileImage = File(image.path);
        isLoading = true;
      });

      // Upload to Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_images')
          .child(user!.uid)
          .child('profile.jpg');

      await storageRef.putFile(_profileImage!);
      final imageUrl = await storageRef.getDownloadURL();

      // Update Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .update({'profileImageUrl': imageUrl});

      await _loadUserData();
    } catch (e) {
      logger.e('Error uploading image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading profile picture: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _createDefaultUserData() async {
    final defaultData = {
      'username': user?.displayName ?? 'User',
      'email': user?.email ?? '',
      'profileImageUrl': user?.photoURL ?? '',
      'createdAt': FieldValue.serverTimestamp(),
      'weight': 0.0,
      'height': 0.0,
      'age': 0,
      'activityLevel': 'sedentary',
      'weightGoal': 'maintain',
      'dietPreference': 'none',
      'streak': 0,
      'weightLost': 0.0,
      'goals': {
        'calories': 2000,
        'protein': 150,
        'carbs': 200,
        'fat': 67,
        'waterIntake': 2000,
      }
    };

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .set(defaultData);

      setState(() {
        userData = defaultData;
        isLoading = false;
      });
    } catch (e) {
      logger.e('Error creating default user data: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to access your profile')),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          // Profile Header with Streak and Progress
          ProfileHeader(
            userId: user!.uid,
            userData: userData,
            onUpdate: _loadUserData,
          ),
          
          // Tabs
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Summary'),
              Tab(text: 'Goals'),
              Tab(text: 'Progress'),
            ],
            labelColor: Theme.of(context).primaryColor,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Theme.of(context).primaryColor,
          ),
          
          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSummaryTab(),
                _buildGoalsTab(),
                _buildProgressTab(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showGetStartedSurvey,
        label: const Text('Edit Profile'),
        icon: const Icon(Icons.edit),
      ),
    );
  }

  Widget _buildSummaryTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Current Stats Card
        EditableStats(
          userId: user!.uid,
          userData: userData,
          onUpdate: _loadUserData,
        ),
        const SizedBox(height: 16),
        const SettingsSection(),

        // Quick Actions Card
        Card(
          elevation: 2,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.stars, color: Colors.amber),
                title: const Text('Premium Features'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Navigate to premium features
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit Profile'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _showGetStartedSurvey,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.track_changes),
                title: const Text('Goals'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _tabController.animateTo(1),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGoalsTab() {
    final goals = userData['goals'] as Map<String, dynamic>? ?? {};
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Daily Goals',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: _showGetStartedSurvey,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildGoalRow('Calories', '${goals['calories'] ?? 0} cal'),
                _buildGoalRow('Protein', '${goals['protein'] ?? 0}g'),
                _buildGoalRow('Carbs', '${goals['carbs'] ?? 0}g'),
                _buildGoalRow('Fat', '${goals['fat'] ?? 0}g'),
                _buildGoalRow('Water', '${goals['waterIntake'] ?? 0}ml'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .collection('weight_logs')
          .orderBy('date', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final weightLogs = snapshot.data!.docs;
        if (weightLogs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('No weight data logged yet'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => _showWeightDialog(),
                  child: const Text('Log Weight'),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: weightLogs.length,
          itemBuilder: (context, index) {
            final log = weightLogs[index].data() as Map<String, dynamic>;
            final weightKg = log['weight'] as double;
            final weightLbs = weightKg * 2.20462; // Convert to pounds
            
            return Card(
              child: ListTile(
                title: Text('${weightLbs.toStringAsFixed(1)} lbs'),
                subtitle: Text(
                  DateFormat.yMMMd().format((log['date'] as Timestamp).toDate()),
                ),
                trailing: const Icon(Icons.trending_up),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGoalRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Future<void> _showWeightDialog() async {
    if (!mounted) return;
    
    final weightController = TextEditingController();
    bool useMetric = false; // Default to pounds
    
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Log Weight'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: weightController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Weight (${useMetric ? 'kg' : 'lbs'})',
                  hintText: 'Enter your current weight',
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Use Metric'),
                  Switch(
                    value: useMetric,
                    onChanged: (value) => setState(() => useMetric = value),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (weightController.text.isNotEmpty) {
                  try {
                    double weight = double.parse(weightController.text);
                    if (!useMetric) {
                      // Convert pounds to kg for storage
                      weight = weight * 0.453592;
                    }
                    if (mounted) {
                      await _logNewWeight(weight);
                      Navigator.pop(context, true);
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error logging weight: $e')),
                      );
                    }
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      await _loadUserData();
    }
  }

  

  Future<void> _logNewWeight(double weight) async {
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('weight_logs')
        .add({
      'weight': weight,
      'date': Timestamp.now(),
    });

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .update({'weight': weight});
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  

  Widget _buildStreakCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progress',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStreakItem(
                  'Streak',
                  '${userData['streak'] ?? 0}',
                  'days',
                  Icons.local_fire_department,
                ),
                _buildStreakItem(
                  'Weight Lost',
                  '${userData['weightLost'] ?? 0}',
                  'kg',
                  Icons.trending_down,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakItem(String label, String value, String unit, IconData icon) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(
          icon,
          size: 32,
          color: theme.primaryColor,
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: theme.primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '$label ($unit)',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  String _formatActivityLevel(String level) {
    final Map<String, String> levels = {
      'sedentary': 'Sedentary',
      'light': 'Lightly Active',
      'moderate': 'Moderately Active',
      'very': 'Very Active',
      'extra': 'Extra Active',
    };
    return levels[level] ?? level;
  }

  String _formatGoal(String goal) {
    final Map<String, String> goals = {
      'lose': 'Lose Weight',
      'maintain': 'Maintain Weight',
      'gain': 'Gain Weight',
    };
    return goals[goal] ?? goal;
  }

  String _formatDiet(String diet) {
    final Map<String, String> diets = {
      'none': 'No Specific Diet',
      'keto': 'Ketogenic',
      'paleo': 'Paleo',
      'vegetarian': 'Vegetarian',
      'vegan': 'Vegan',
      'mediterranean': 'Mediterranean',
    };
    return diets[diet] ?? diet;
  }

  Future<void> _showGetStartedSurvey() async {
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to update your profile')),
        );
      }
      return;
    }

    if (!mounted) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GetStartedSurvey(userId: user!.uid),
      ),
    );

    if (result == true) {
      await _loadUserData();
    }
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}