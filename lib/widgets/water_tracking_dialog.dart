// lib/widgets/water_tracking_dialog.dart

import 'package:flutter/material.dart';
import '../services/water_service.dart';

class WaterTrackingDialog extends StatefulWidget {
  final String userId;

  const WaterTrackingDialog({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  State<WaterTrackingDialog> createState() => _WaterTrackingDialogState();
}

class _WaterTrackingDialogState extends State<WaterTrackingDialog> {
  final WaterService _waterService = WaterService();
  double _amount = 1.0;
  bool _isSaving = false;

  Future<void> _logWater() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      // Convert cups to milliliters (1 cup = 236.588 ml)
      final milliliters = _amount * 236.588;
      print('Converting $_amount cups to $milliliters ml'); // Debug log
      
      await _waterService.logWater(widget.userId, milliliters);
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Water logged successfully!')),
        );
      }
    } catch (e) {
      print('Error in dialog: $e'); // Debug log
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error logging water: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.water_drop, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'Track Water Intake',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () {
                    if (_amount > 0.5) {
                      setState(() => _amount -= 0.5);
                    }
                  },
                ),
                const SizedBox(width: 16),
                Text(
                  '${_amount.toStringAsFixed(1)} Cups',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    setState(() => _amount += 0.5);
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: _isSaving ? null : _logWater,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Log Water',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}