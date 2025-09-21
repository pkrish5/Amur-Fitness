// lib/widgets/food_details_sheet.dart

import 'package:flutter/material.dart';
import '../models/food_model.dart';

class FoodDetailsSheet extends StatefulWidget {
  final Food food;
  final DateTime selectedDate;
  final String selectedMeal;
  final Function(Food food, double servings, DateTime date, String mealType) onSave;

  const FoodDetailsSheet({
    Key? key,
    required this.food,
    required this.selectedDate,
    required this.selectedMeal,
    required this.onSave,
  }) : super(key: key);

  @override
  State<FoodDetailsSheet> createState() => _FoodDetailsSheetState();
}

class _FoodDetailsSheetState extends State<FoodDetailsSheet> {
  double servings = 1.0;
  late DateTime selectedDate;
  late String selectedMeal;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    selectedDate = widget.selectedDate;
    selectedMeal = widget.selectedMeal;
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await widget.onSave(
        widget.food,
        servings,
        selectedDate,
        selectedMeal,
      );
      
      // No need to pop here as it will be handled in the parent
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding food: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final calories = (widget.food.calories * servings).round();
    final protein = (widget.food.protein * servings).toStringAsFixed(1);
    final carbs = (widget.food.carbs * servings).toStringAsFixed(1);
    final fat = (widget.food.fat * servings).toStringAsFixed(1);

    return WillPopScope(
      onWillPop: () async => !_isSaving,
      child: SingleChildScrollView(
        child: Container(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.food.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (widget.food.brand != null)
                          Text(
                            widget.food.brand!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  if (!_isSaving)
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              
              // Date and Meal Type Selection
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      icon: const Icon(Icons.calendar_today),
                      label: Text(selectedDate.toString().split(' ')[0]),
                      onPressed: _isSaving ? null : () => _selectDate(context),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: _isSaving,
                      child: DropdownButtonFormField<String>(
                        value: selectedMeal,
                        decoration: const InputDecoration(
                          labelText: 'Meal',
                          border: OutlineInputBorder(),
                        ),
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
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Serving Size Selector
              Row(
                children: [
                  Text(
                    'Number of Servings',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: _isSaving
                        ? null
                        : () {
                            if (servings > 0.5) {
                              setState(() {
                                servings -= 0.5;
                              });
                            }
                          },
                  ),
                  Text(
                    servings.toString(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: _isSaving
                        ? null
                        : () {
                            setState(() {
                              servings += 0.5;
                            });
                          },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Nutrition Info
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nutrition Facts',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildNutrientInfo('Calories', calories.toString(), ''),
                          _buildNutrientInfo('Protein', protein, 'g'),
                          _buildNutrientInfo('Carbs', carbs, 'g'),
                          _buildNutrientInfo('Fat', fat, 'g'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Add Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSave,
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Add to Diary'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNutrientInfo(String label, String value, String unit) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$value$unit',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 7)),
    );
    if (picked != null && picked != selectedDate && mounted) {
      setState(() {
        selectedDate = picked;
      });
    }
  }
}