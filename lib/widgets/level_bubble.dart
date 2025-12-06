// lib/widgets/level_bubble.dart
import 'package:flutter/material.dart';
import 'dart:math' as math;

class LevelBubble extends StatelessWidget {
  final double tiltX; // Accelerometer X (-10 to 10 range)
  final double tiltY; // Accelerometer Y
  final bool isLevel;

  const LevelBubble({
    Key? key,
    required this.tiltX,
    required this.tiltY,
    required this.isLevel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Clamp tilt values to reasonable range
    final clampedX = tiltX.clamp(-3.0, 3.0);
    final clampedY = tiltY.clamp(-3.0, 3.0);

    // Calculate bubble offset (inverse of tilt)
    final offsetX = -clampedX * 15.0;
    final offsetY = clampedY * 15.0;

    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isLevel ? Colors.green : Colors.red,
          width: 4,
        ),
        color: Colors.black.withOpacity(0.3),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Crosshairs
          Container(
            width: 2,
            height: 120,
            color: Colors.white.withOpacity(0.5),
          ),
          Container(
            width: 120,
            height: 2,
            color: Colors.white.withOpacity(0.5),
          ),
          // Moving bubble
          Transform.translate(
            offset: Offset(offsetX, offsetY),
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isLevel ? Colors.green : Colors.red,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
          // Level indicator text
          if (isLevel)
            Positioned(
              bottom: 10,
              child: Text(
                'LEVEL',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
