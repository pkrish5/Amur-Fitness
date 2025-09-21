// lib/models/food_model.dart

class Food {
  final String id;
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final String? barcode;
  final String? brand;
  final double servingSize;
  final String servingUnit;
  final bool isCustom;

  Food({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.barcode,
    this.brand,
    required this.servingSize,
    required this.servingUnit,
    this.isCustom = false,
  });

Map<String, dynamic> toFirestore() {
    return {
      'name': name.toLowerCase(), // Store lowercase for case-insensitive search
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'barcode': barcode,
      'brand': brand,
      'servingSize': servingSize,
      'servingUnit': servingUnit,
      'isCustom': isCustom,
      'searchTerms': _generateSearchTerms(), // For better search functionality
    };
  }

  List<String> _generateSearchTerms() {
    final terms = <String>{};
    final nameParts = name.toLowerCase().split(' ');
    
    // Add full name
    terms.add(name.toLowerCase());
    
    // Add each word of the name
    terms.addAll(nameParts);
    
    // Add brand terms if available
    if (brand != null && brand!.isNotEmpty) {
      terms.add(brand!.toLowerCase());
      terms.addAll(brand!.toLowerCase().split(' '));
    }

    return terms.toList();
  }
  factory Food.fromMap(Map<String, dynamic> map) {
    return Food(
      id: map['id'],
      name: map['name'],
      calories: map['calories'].toDouble(),
      protein: map['protein'].toDouble(),
      carbs: map['carbs'].toDouble(),
      fat: map['fat'].toDouble(),
      barcode: map['barcode'],
      brand: map['brand'],
      servingSize: map['servingSize'].toDouble(),
      servingUnit: map['servingUnit'],
      isCustom: map['isCustom'] ?? false,
    );
  }

  Food copyWith({
    String? id,
    String? name,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    String? barcode,
    String? brand,
    double? servingSize,
    String? servingUnit,
    bool? isCustom,
  }) {
    return Food(
      id: id ?? this.id,
      name: name ?? this.name,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      barcode: barcode ?? this.barcode,
      brand: brand ?? this.brand,
      servingSize: servingSize ?? this.servingSize,
      servingUnit: servingUnit ?? this.servingUnit,
      isCustom: isCustom ?? this.isCustom,
    );
  }
}