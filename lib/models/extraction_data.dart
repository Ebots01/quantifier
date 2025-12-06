// lib/models/extraction_data.dart
import 'package:flutter/material.dart';

class ExtractionData {
  final double tubeDiameter; // in mm
  final double pixelScale; // pixels per mm
  final double oilVolume; // in mL
  final Color detectedColor;
  final double meniscusFactor; // -1.0 (concave) to 1.0 (convex)
  final bool isOilFloating;
  final DateTime timestamp;
  final String? batchId;

  ExtractionData({
    required this.tubeDiameter,
    required this.pixelScale,
    required this.oilVolume,
    required this.detectedColor,
    required this.meniscusFactor,
    required this.isOilFloating,
    DateTime? timestamp,
    this.batchId,
  }) : timestamp = timestamp ?? DateTime.now();

  // Copy with method for immutability
  ExtractionData copyWith({
    double? tubeDiameter,
    double? pixelScale,
    double? oilVolume,
    Color? detectedColor,
    double? meniscusFactor,
    bool? isOilFloating,
    DateTime? timestamp,
    String? batchId,
  }) {
    return ExtractionData(
      tubeDiameter: tubeDiameter ?? this.tubeDiameter,
      pixelScale: pixelScale ?? this.pixelScale,
      oilVolume: oilVolume ?? this.oilVolume,
      detectedColor: detectedColor ?? this.detectedColor,
      meniscusFactor: meniscusFactor ?? this.meniscusFactor,
      isOilFloating: isOilFloating ?? this.isOilFloating,
      timestamp: timestamp ?? this.timestamp,
      batchId: batchId ?? this.batchId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'tubeDiameter': tubeDiameter,
      'pixelScale': pixelScale,
      'oilVolume': oilVolume,
      'detectedColor': detectedColor.value,
      'meniscusFactor': meniscusFactor,
      'isOilFloating': isOilFloating,
      'timestamp': timestamp.toIso8601String(),
      'batchId': batchId,
    };
  }
}
