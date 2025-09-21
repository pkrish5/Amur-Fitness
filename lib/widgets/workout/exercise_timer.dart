// lib/widgets/workout/exercise_timer.dart

import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;

class ExerciseTimer extends StatefulWidget {
  final int duration; // in seconds
  final VoidCallback onComplete;
  final bool autoStart;
  final Color? color;

  const ExerciseTimer({
    Key? key,
    required this.duration,
    required this.onComplete,
    this.autoStart = true,
    this.color,
  }) : super(key: key);

  @override
  State<ExerciseTimer> createState() => _ExerciseTimerState();
}

class _ExerciseTimerState extends State<ExerciseTimer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool isPaused = false;
  Timer? _timer;
  int _secondsRemaining = 0;

  @override
  void initState() {
    super.initState();
    _secondsRemaining = widget.duration;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: widget.duration),
    );

    if (widget.autoStart) {
      _startTimer();
    }

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_secondsRemaining > 0) {
            _secondsRemaining--;
            _controller.value = 1 - (_secondsRemaining / widget.duration);
          } else {
            _timer?.cancel();
            widget.onComplete();
          }
        });
      }
    });
    _controller.forward(from: 0.0);
    setState(() => isPaused = false);
  }

  void _pauseTimer() {
    _timer?.cancel();
    _controller.stop();
    setState(() => isPaused = true);
  }

  void _resumeTimer() {
    _startTimer();
  }

  void _skipTimer() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 0);
    widget.onComplete();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  String get timerString {
    final minutes = (_secondsRemaining / 60).floor();
    final seconds = _secondsRemaining % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).primaryColor;
    
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Rest Timer',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              width: 200,
              child: Stack(
                children: [
                  // Progress Circle
                  AspectRatio(
                    aspectRatio: 1.0,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        return CustomPaint(
                          painter: TimerPainter(
                            animation: _controller,
                            backgroundColor: Colors.grey.shade200,
                            color: color,
                          ),
                        );
                      },
                    ),
                  ),
                  // Timer Text
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          timerString,
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'seconds',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Control Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  icon: Icon(isPaused ? Icons.play_arrow : Icons.pause),
                  onPressed: isPaused ? _resumeTimer : _pauseTimer,
                  iconSize: 32,
                  color: color,
                ),
                IconButton(
                  icon: const Icon(Icons.skip_next),
                  onPressed: _skipTimer,
                  iconSize: 32,
                  color: color,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TimerPainter extends CustomPainter {
  final Animation<double> animation;
  final Color backgroundColor;
  final Color color;

  TimerPainter({
    required this.animation,
    required this.backgroundColor,
    required this.color,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = backgroundColor
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - paint.strokeWidth / 2;

    // Draw background circle
    canvas.drawCircle(center, radius, paint);

    // Draw progress arc
    paint.color = color;
    double progress = animation.value * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start from top
      -progress, // Go clockwise
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(TimerPainter oldDelegate) {
    return animation.value != oldDelegate.animation.value ||
        color != oldDelegate.color ||
        backgroundColor != oldDelegate.backgroundColor;
  }
}