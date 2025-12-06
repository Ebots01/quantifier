// lib/widgets/magnifier_painter.dart
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

class MagnifierWidget extends StatelessWidget {
  final Offset position;
  final ui.Image? image;
  final double zoom;

  const MagnifierWidget({
    Key? key,
    required this.position,
    this.image,
    this.zoom = 3.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: position.dx - 60,
      top: position.dy - 120,
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.cyan, width: 3),
          boxShadow: [
            BoxShadow(color: Colors.black54, blurRadius: 10, spreadRadius: 2),
          ],
        ),
        child: ClipOval(
          child: image != null
              ? CustomPaint(
                  painter: MagnifierPainter(
                    image: image!,
                    focalPoint: position,
                    zoom: zoom,
                  ),
                )
              : Container(color: Colors.black26),
        ),
      ),
    );
  }
}

class MagnifierPainter extends CustomPainter {
  final ui.Image image;
  final Offset focalPoint;
  final double zoom;

  MagnifierPainter({
    required this.image,
    required this.focalPoint,
    required this.zoom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..filterQuality = FilterQuality.high;

    final srcRect = Rect.fromCenter(
      center: focalPoint,
      width: size.width / zoom,
      height: size.height / zoom,
    );

    final dstRect = Rect.fromLTWH(0, 0, size.width, size.height);

    canvas.drawImageRect(image, srcRect, dstRect, paint);

    // Draw crosshair
    final crossPaint = Paint()
      ..color = Colors.cyan
      ..strokeWidth = 1.5;

    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      crossPaint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      crossPaint,
    );
  }

  @override
  bool shouldRepaint(covariant MagnifierPainter oldDelegate) {
    return focalPoint != oldDelegate.focalPoint || zoom != oldDelegate.zoom;
  }
}
