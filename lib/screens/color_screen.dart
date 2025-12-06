// lib/screens/color_screen.dart
import 'package:flutter/material.dart';
import 'dart:io';
import '../utils/image_helper.dart';
import '../utils/math_calculator.dart';
import '../models/extraction_data.dart';
import 'report_screen.dart';

class ColorScreen extends StatefulWidget {
  final String imagePath;
  final Rect oilRegion;
  final ExtractionData measurementData;
  final double oilHeightMm;

  const ColorScreen({
    Key? key,
    required this.imagePath,
    required this.oilRegion,
    required this.measurementData,
    required this.oilHeightMm,
  }) : super(key: key);

  @override
  State<ColorScreen> createState() => _ColorScreenState();
}

class _ColorScreenState extends State<ColorScreen> {
  Color? _detectedColor;
  Color? _selectedColor;
  bool _isLoading = true;

  // Standard oil colors
  final Map<String, Color> _standardColors = {
    'Pale Yellow': Color(0xFFFFF9C4),
    'Golden': Color(0xFFFFD54F),
    'Amber': Color(0xFFFFB300),
    'Orange': Color(0xFFFF8F00),
    'Dark Brown': Color(0xFF795548),
    'Black': Color(0xFF212121),
  };

  @override
  void initState() {
    super.initState();
    _extractColor();
  }

  Future<void> _extractColor() async {
    final color = await ImageHelper.extractColorFromRegion(
      imagePath: widget.imagePath,
      region: widget.oilRegion,
    );

    setState(() {
      _detectedColor = color;
      _selectedColor = color;
      _isLoading = false;
    });
  }

  void _proceedToReport() {
    final finalColor = _selectedColor ?? _detectedColor ?? Colors.amber;

    // Calculate final volume
    final volume = MathCalculator.calculateFinalVolume(
      tubeDiameter: widget.measurementData.tubeDiameter,
      oilHeight: widget.oilHeightMm,
      meniscusFactor: widget.measurementData.meniscusFactor,
    );

    // Create final extraction data
    final finalData = widget.measurementData.copyWith(
      detectedColor: finalColor,
      oilVolume: volume,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReportScreen(
          imagePath: widget.imagePath,
          extractionData: finalData,
          oilHeightMm: widget.oilHeightMm,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Color Analysis'),
        backgroundColor: Colors.black87,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Extracted region preview
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(
                              'Oil Sample Region',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 10),
                            Container(
                              height: 200,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                              ),
                              child: ClipRect(
                                child: Image.file(
                                  File(widget.imagePath),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: 24),

                    // Detected color
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(
                              'Detected Color',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 10),
                            Container(
                              height: 100,
                              decoration: BoxDecoration(
                                color: _detectedColor,
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            SizedBox(height: 10),
                            if (_detectedColor != null) ...[
                              Text(
                                'RGB: ${_detectedColor!.red}, ${_detectedColor!.green}, ${_detectedColor!.blue}',
                              ),
                              Text(
                                'HSV: ${MathCalculator.rgbToHsv(_detectedColor!.red, _detectedColor!.green, _detectedColor!.blue)['h']!.toStringAsFixed(1)}°, '
                                '${MathCalculator.rgbToHsv(_detectedColor!.red, _detectedColor!.green, _detectedColor!.blue)['s']!.toStringAsFixed(1)}%, '
                                '${MathCalculator.rgbToHsv(_detectedColor!.red, _detectedColor!.green, _detectedColor!.blue)['v']!.toStringAsFixed(1)}%',
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: 24),

                    // Manual color selection
                    Text(
                      'Manual Override (Optional)',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Tap a standard color if lighting affected detection',
                      style: TextStyle(color: Colors.grey),
                    ),
                    SizedBox(height: 10),

                    GridView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: _standardColors.length,
                      itemBuilder: (context, index) {
                        final entry = _standardColors.entries.elementAt(index);
                        final isSelected = _selectedColor == entry.value;

                        return GestureDetector(
                          onTap: () {
                            setState(() => _selectedColor = entry.value);
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: entry.value,
                              border: Border.all(
                                color: isSelected ? Colors.blue : Colors.grey,
                                width: isSelected ? 4 : 2,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.only(
                                      bottomLeft: Radius.circular(6),
                                      bottomRight: Radius.circular(6),
                                    ),
                                  ),
                                  child: Text(
                                    entry.key,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    SizedBox(height: 32),

                    // Proceed button
                    ElevatedButton(
                      onPressed: _proceedToReport,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        'Generate Report',
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
