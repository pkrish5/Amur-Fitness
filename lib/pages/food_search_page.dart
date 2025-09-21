// lib/pages/food_search_page.dart

import 'package:amur/services/streak_services.dart';
import 'package:amur/widgets/barcode_scanner.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_model.dart';
import '../widgets/food_details_sheet.dart' as details;
import '../pages/custom_food_form.dart';

class FoodSearchPage extends StatefulWidget {
  final String userId;
  final DateTime? initialDate;
  final String? initialMealType;

  const FoodSearchPage({
    Key? key, 
    required this.userId,
    this.initialDate,
    this.initialMealType,
  }) : super(key: key);

  @override
  State<FoodSearchPage> createState() => _FoodSearchPageState();
}

class _FoodSearchPageState extends State<FoodSearchPage> {
  final _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  DateTime selectedDate = DateTime.now();
  String selectedMeal = 'Breakfast';
  List<Food> searchResults = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    selectedDate = widget.initialDate ?? DateTime.now();
    selectedMeal = widget.initialMealType ?? _getDefaultMealType();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _getDefaultMealType() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Breakfast';
    if (hour < 15) return 'Lunch';
    if (hour < 18) return 'Snack';
    return 'Dinner';
  }

  Future<void> _searchFood(String query) async {
    if (query.isEmpty) {
      setState(() {
        searchResults = [];
        isLoading = false;
      });
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final normalized = query.toLowerCase();
      final querySnapshot = await _firestore
          .collection('foods')
          .where('name', isGreaterThanOrEqualTo: normalized)
          .where('name', isLessThan: '${normalized}z')
          .limit(20)
          .get();

      final results = querySnapshot.docs.map((doc) => Food.fromMap({
            'id': doc.id,
            ...doc.data(),
          })).toList();

      if (mounted) {
        setState(() {
          searchResults = results;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error searching foods: $e')),
        );
      }
    }
  }

  Future<void> _addFoodEntry({
    required Food food,
    required DateTime date,
    required String mealType,
    required double servings,
  }) async {
    final entry = {
      'userId': widget.userId,
      'foodId': food.id,
      'name': food.name,
      'calories': food.calories * servings,
      'protein': food.protein * servings,
      'carbs': food.carbs * servings,
      'fat': food.fat * servings,
      'servings': servings,
      'mealType': mealType,
      'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
      'timestamp': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('food_entries').add(entry);
    await StreakService().updateActivityAndStreak(widget.userId);


  }

  void _showFoodDetails(Food food) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => details.FoodDetailsSheet(
        food: food,
        selectedDate: selectedDate,
        selectedMeal: selectedMeal,
        onSave: (food, servings, date, mealType) async {
          try {
            await _addFoodEntry(
              food: food,
              date: date,
              mealType: mealType,
              servings: servings,
            );
            
            if (mounted) {
              // Close the bottom sheet
              Navigator.pop(context);
              // Return to previous screen with success result
              Navigator.pop(context, true);
            }
          } catch (e) {
            rethrow; // Let the FoodDetailsSheet handle the error
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Food'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan Barcode'),
                      onPressed: () => _scanBarcode(context),
                    ),
                  ],
                ),
                // Date Selection
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date'),
                  trailing: TextButton(
                    child: Text(DateFormat.yMMMd().format(selectedDate)),
                    onPressed: () => _selectDate(context),
                  ),
                ),
                
                // Meal Type Selection
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Meal'),
                  trailing: DropdownButton<String>(
                    value: selectedMeal,
                    items: ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                        .map((meal) => DropdownMenuItem(
                              value: meal,
                              child: Text(meal),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          selectedMeal = value;
                        });
                      }
                    },
                  ),
                ),
                
                // Search Bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search for a food',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: _searchFood,
                ),
              ],
            ),
          ),

          // Search Results
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : searchResults.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('No results found'),
                            const SizedBox(height: 16),
                            TextButton.icon(
                              icon: const Icon(Icons.add),
                              label: const Text('Add Custom Food'),
                              onPressed: () => _showCustomFoodForm(),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: searchResults.length,
                        itemBuilder: (context, index) {
                          final food = searchResults[index];
                          return ListTile(
                            title: Text(food.name),
                            subtitle: Text(
                              '${food.calories} cal | '
                              'P: ${food.protein}g | '
                              'C: ${food.carbs}g | '
                              'F: ${food.fat}g',
                            ),
                            onTap: () => _showFoodDetails(food),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCustomFoodForm(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  void _showCustomFoodForm() async {
    final result = await Navigator.push<Food>(
      context,
      MaterialPageRoute(
        builder: (context) => CustomFoodForm(
          userId: widget.userId,
        ),
      ),
    );
    
    if (result != null && mounted) {
      _showFoodDetails(result);
    }
  }
  Future<void> _scanBarcode(BuildContext context) async {
  final result = await Navigator.push<String>(
    context,
    MaterialPageRoute(
      builder: (context) => BarcodeScannerWidget(
        onBarcodeDetected: (barcode) async {
          // Search for food with this barcode
          try {
            final querySnapshot = await FirebaseFirestore.instance
                .collection('foods')
                .where('barcode', isEqualTo: barcode)
                .limit(1)
                .get();

            if (querySnapshot.docs.isNotEmpty) {
              // Food found, show details
              final foodDoc = querySnapshot.docs.first;
              final food = Food.fromMap({
                'id': foodDoc.id,
                ...foodDoc.data(),
              });

              if (mounted) {
                _showFoodDetails(food);
              }
            } else {
              // No food found, create new
              if (mounted) {
                final result = await Navigator.push<Food>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CustomFoodForm(
                      userId: widget.userId,
                      initialBarcode: barcode,
                    ),
                  ),
                );
                
                if (result != null && mounted) {
                  _showFoodDetails(result);
                }
              }
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error processing barcode: $e')),
              );
            }
          }
        },
      ),
    ),
  );

  // Handle any additional post-scan logic here
  if (result != null) {
    // The barcode was processed in the onBarcodeDetected callback
  }
}
}