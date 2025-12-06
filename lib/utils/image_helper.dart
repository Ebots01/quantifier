// lib/utils/image_helper.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

class ImageHelper {
  /// Extract average color from a region of an image
  static Future<Color> extractColorFromRegion({
    required String imagePath,
    required Rect region,
  }) async {
    try {
      // Load and decode image
      final file = File(imagePath);
      final bytes = await file.readAsBytes();
      final image = img.decodeImage(bytes);

      if (image == null) {
        return Colors.amber; // Fallback color
      }

      // Define sampling region (avoid edges by 10%)
      final margin = 0.1;
      final left = (region.left + (region.width * margin)).toInt();
      final top = (region.top + (region.height * margin)).toInt();
      final right = (region.right - (region.width * margin)).toInt();
      final bottom = (region.bottom - (region.height * margin)).toInt();

      // Sample pixels
      int totalR = 0, totalG = 0, totalB = 0;
      int sampleCount = 0;

      // Sample every 10th pixel for performance
      for (int y = top; y < bottom; y += 10) {
        for (int x = left; x < right; x += 10) {
          if (x >= 0 && x < image.width && y >= 0 && y < image.height) {
            final pixel = image.getPixel(x, y);
            totalR += pixel.r.toInt();
            totalG += pixel.g.toInt();
            totalB += pixel.b.toInt();
            sampleCount++;
          }
        }
      }

      if (sampleCount == 0) {
        return Colors.amber;
      }

      // Calculate average
      final avgR = totalR ~/ sampleCount;
      final avgG = totalG ~/ sampleCount;
      final avgB = totalB ~/ sampleCount;

      return Color.fromARGB(255, avgR, avgG, avgB);
    } catch (e) {
      print('Error extracting color: $e');
      return Colors.amber;
    }
  }

  /// Crop image to specific region
  static Future<File> cropImage({
    required String imagePath,
    required Rect region,
    required String outputPath,
  }) async {
    final file = File(imagePath);
    final bytes = await file.readAsBytes();
    final image = img.decodeImage(bytes);

    if (image == null) {
      throw Exception('Failed to decode image');
    }

    final cropped = img.copyCrop(
      image,
      x: region.left.toInt(),
      y: region.top.toInt(),
      width: region.width.toInt(),
      height: region.height.toInt(),
    );

    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(img.encodePng(cropped));

    return outputFile;
  }
}
