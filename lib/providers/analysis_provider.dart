// lib/providers/analysis_provider.dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/extraction_data.dart';

class AnalysisProvider extends ChangeNotifier {
  File? _imageFile;
  ExtractionData? _currentData;
  List<ExtractionData> _history = [];

  // Getters
  File? get imageFile => _imageFile;
  ExtractionData? get currentData => _currentData;
  List<ExtractionData> get history => List.unmodifiable(_history);

  // Set captured image
  void setImage(File file) {
    _imageFile = file;
    notifyListeners();
  }

  // Update measurement data
  void updateMeasurementData(ExtractionData data) {
    _currentData = data;
    _history.add(data);
    notifyListeners();
  }

  // Clear current session
  void clearSession() {
    _imageFile = null;
    _currentData = null;
    notifyListeners();
  }

  // Get recent extractions for graph
  List<ExtractionData> getRecentExtractions(int count) {
    if (_history.length <= count) return _history;
    return _history.sublist(_history.length - count);
  }
}
