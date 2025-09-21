// lib/pages/custom_food_form.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_model.dart';


class CustomFoodForm extends StatefulWidget {
  final String userId;
  final String? initialBarcode; // Add this line

  const CustomFoodForm({
    Key? key,
    required this.userId,
    this.initialBarcode, // Add this line
  }) : super(key: key);

  @override
  State<CustomFoodForm> createState() => _CustomFoodFormState();
}

class _CustomFoodFormState extends State<CustomFoodForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController(); // Fixed: Added TextEditingController
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  final _servingSizeController = TextEditingController();
  final _barcodeController = TextEditingController();
  String _servingUnit = 'g';

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _servingSizeController.dispose();
    super.dispose();
  }
  @override
void initState() {
  super.initState();
  if (widget.initialBarcode != null) {
    // If barcode is provided, initialize the barcode field
    _barcodeController.text = widget.initialBarcode!;
  }
}

  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Custom Food'),
        actions: [
          TextButton(
            onPressed: _submitFood,
            child: const Text('Save'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Food Name',
                  hintText: 'e.g., Homemade Chicken Soup',
                ),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Please enter a food name' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _brandController, // Fixed: Using the controller
                decoration: const InputDecoration(
                  labelText: 'Brand (Optional)',
                  hintText: 'e.g., Homemade',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _servingSizeController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Serving Size',
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _servingUnit,
                      items: ['g', 'ml', 'oz', 'cup', 'piece']
                          .map((unit) => DropdownMenuItem(
                                value: unit,
                                child: Text(unit),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _servingUnit = value;
                          });
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Unit',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Nutrition Facts (per serving)',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _caloriesController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Calories',
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _proteinController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Protein (g)',
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _carbsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Carbs (g)',
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _fatController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Fat (g)',
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submitFood() async {
    if (_formKey.currentState?.validate() ?? false) {
      try {
        final foodData = {
          'name': _nameController.text,
          'brand': _brandController.text.isEmpty ? null : _brandController.text,
          'calories': double.parse(_caloriesController.text),
          'protein': double.parse(_proteinController.text),
          'carbs': double.parse(_carbsController.text),
          'fat': double.parse(_fatController.text),
          'servingSize': double.parse(_servingSizeController.text),
          'servingUnit': _servingUnit,
          'isCustom': true,
          'userId': widget.userId,
          'createdAt': FieldValue.serverTimestamp(),
        };

        final docRef = await FirebaseFirestore.instance
            .collection('foods')
            .add(foodData);

        if (mounted) {
          Navigator.pop(context, Food.fromMap({
            'id': docRef.id,
            ...foodData,
          }));
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding food: $e')),
        );
      }
    }
  }
}