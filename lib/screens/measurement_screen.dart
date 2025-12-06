// lib/screens/measurement_screen.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/analysis_provider.dart';
import '../models/extraction_data.dart';
import '../widgets/magnifier_painter.dart';
import 'color_screen.dart';

class MeasurementScreen extends StatefulWidget {
  final String imagePath;

  const MeasurementScreen({Key? key, required this.imagePath})
    : super(key: key);

  @override
  State<MeasurementScreen> createState() => _MeasurementScreenState();
}

class _MeasurementScreenState extends State<MeasurementScreen> {
  // State variables
  double tubeDiameterMm = 15.0;
  double leftWallX = 100.0;
  double rightWallX = 300.0;
  double topLimitY = 150.0;
  double bottomLimitY = 500.0;
  double interfaceY = 325.0;
  double curveFactor = 0.0; // -1.0 to 1.0
  bool isOilFloating = true;

  ui.Image? _image;
  Size _imageSize = Size.zero;

  // Dragging state
  String? _activeLine;
  Offset? _magnifierPosition;
  final TransformationController _transformController =
      TransformationController();

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final file = File(widget.imagePath);
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();

    setState(() {
      _image = frame.image;
      _imageSize = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );

      // Initialize positions based on image size
      leftWallX = _imageSize.width * 0.25;
      rightWallX = _imageSize.width * 0.75;
      topLimitY = _imageSize.height * 0.2;
      bottomLimitY = _imageSize.height * 0.8;
      interfaceY = _imageSize.height * 0.5;
    });
  }

  void _handlePanStart(DragStartDetails details) {
    final localPos = details.localPosition;

    // Check which line is being touched (with 20px tolerance)
    const tolerance = 20.0;

    if ((localPos.x - leftWallX).abs() < tolerance) {
      setState(() => _activeLine = 'leftWall');
    } else if ((localPos.x - rightWallX).abs() < tolerance) {
      setState(() => _activeLine = 'rightWall');
    } else if ((localPos.y - topLimitY).abs() < tolerance) {
      setState(() => _activeLine = 'topLimit');
    } else if ((localPos.y - bottomLimitY).abs() < tolerance) {
      setState(() => _activeLine = 'bottomLimit');
    } else if ((localPos.y - interfaceY).abs() < tolerance) {
      setState(() => _activeLine = 'interface');
    }

    if (_activeLine != null) {
      setState(() => _magnifierPosition = localPos);
    }
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (_activeLine == null) return;

    final localPos = details.localPosition;
    setState(() {
      _magnifierPosition = localPos;

      switch (_activeLine) {
        case 'leftWall':
          leftWallX = localPos.x.clamp(0, rightWallX - 50);
          break;
        case 'rightWall':
          rightWallX = localPos.x.clamp(leftWallX + 50, _imageSize.width);
          break;
        case 'topLimit':
          topLimitY = localPos.y.clamp(0, bottomLimitY - 50);
          break;
        case 'bottomLimit':
          bottomLimitY = localPos.y.clamp(topLimitY + 50, _imageSize.height);
          break;
        case 'interface':
          interfaceY = localPos.y.clamp(topLimitY, bottomLimitY);
          break;
      }
    });
  }

  void _handlePanEnd(DragEndDetails details) {
    setState(() {
      _activeLine = null;
      _magnifierPosition = null;
    });
  }

  void _calculateAndNavigate() {
    // Calculate measurements
    final tubeWidthPixels = rightWallX - leftWallX;
    final pixelsPerMm = tubeWidthPixels / tubeDiameterMm;

    double oilHeightPixels;
    if (isOilFloating) {
      oilHeightPixels = (interfaceY - topLimitY).abs();
    } else {
      oilHeightPixels = (bottomLimitY - interfaceY).abs();
    }

    final oilHeightMm = oilHeightPixels / pixelsPerMm;

    // Create temporary data (volume will be calculated in math_calculator)
    final tempData = ExtractionData(
      tubeDiameter: tubeDiameterMm,
      pixelScale: pixelsPerMm,
      oilVolume: 0.0, // Will be calculated later
      detectedColor: Colors.amber, // Placeholder
      meniscusFactor: curveFactor,
      isOilFloating: isOilFloating,
    );

    // Navigate to color screen
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ColorScreen(
          imagePath: widget.imagePath,
          oilRegion: Rect.fromLTRB(
            leftWallX,
            isOilFloating ? topLimitY : interfaceY,
            rightWallX,
            isOilFloating ? interfaceY : bottomLimitY,
          ),
          measurementData: tempData,
          oilHeightMm: oilHeightMm,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_image == null) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Measurement Tool'),
        backgroundColor: Colors.black87,
      ),
      body: Column(
        children: [
          // Image with overlay
          Expanded(
            child: InteractiveViewer(
              transformationController: _transformController,
              minScale: 1.0,
              maxScale: 4.0,
              child: Stack(
                children: [
                  // Image
                  Center(child: Image.file(File(widget.imagePath))),

                  // Overlay with lines and curve
                  Positioned.fill(
                    child: GestureDetector(
                      onPanStart: _handlePanStart,
                      onPanUpdate: _handlePanUpdate,
                      onPanEnd: _handlePanEnd,
                      child: CustomPaint(
                        painter: MeasurementOverlayPainter(
                          leftWallX: leftWallX,
                          rightWallX: rightWallX,
                          topLimitY: topLimitY,
                          bottomLimitY: bottomLimitY,
                          interfaceY: interfaceY,
                          curveFactor: curveFactor,
                          activeLine: _activeLine,
                        ),
                      ),
                    ),
                  ),

                  // Magnifier
                  if (_magnifierPosition != null && _activeLine != null)
                    MagnifierWidget(
                      position: _magnifierPosition!,
                      image: _image,
                      zoom: 3.0,
                    ),
                ],
              ),
            ),
          ),

          // Control Panel
          Container(
            color: Colors.black87,
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                // Tube diameter input
                Row(
                  children: [
                    Text(
                      'Tube Diameter (mm):',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        style: TextStyle(color: Colors.white),
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: '15.0',
                          hintStyle: TextStyle(color: Colors.white54),
                          enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: Colors.cyan),
                          ),
                        ),
                        onChanged: (value) {
                          setState(() {
                            tubeDiameterMm = double.tryParse(value) ?? 15.0;
                          });
                        },
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 16),

                // Oil position toggle
                Row(
                  children: [
                    Text(
                      'Oil Position:',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(
                            value: true,
                            label: Text('Floating (Top)'),
                            icon: Icon(Icons.arrow_upward),
                          ),
                          ButtonSegment(
                            value: false,
                            label: Text('Sunk (Bottom)'),
                            icon: Icon(Icons.arrow_downward),
                          ),
                        ],
                        selected: {isOilFloating},
                        onSelectionChanged: (Set<bool> newSelection) {
                          setState(() {
                            isOilFloating = newSelection.first;
                          });
                        },
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 16),

                // Meniscus curvature slider
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Meniscus Curve: ${curveFactor.toStringAsFixed(2)}',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    Row(
                      children: [
                        Text(
                          'Concave',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Expanded(
                          child: Slider(
                            value: curveFactor,
                            min: -1.0,
                            max: 1.0,
                            divisions: 20,
                            activeColor: Colors.cyan,
                            onChanged: (value) {
                              setState(() => curveFactor = value);
                            },
                          ),
                        ),
                        Text(
                          'Convex',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),

                SizedBox(height: 16),

                // Next button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _calculateAndNavigate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyan,
                      padding: EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(
                      'Next: Color Analysis',
                      style: TextStyle(fontSize: 18, color: Colors.black),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }
}

// Custom Painter for measurement overlay
class MeasurementOverlayPainter extends CustomPainter {
  final double leftWallX, rightWallX;
  final double topLimitY, bottomLimitY, interfaceY;
  final double curveFactor;
  final String? activeLine;

  MeasurementOverlayPainter({
    required this.leftWallX,
    required this.rightWallX,
    required this.topLimitY,
    required this.bottomLimitY,
    required this.interfaceY,
    required this.curveFactor,
    this.activeLine,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.cyan
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final activePaint = Paint()
      ..color = Colors.yellow
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final handlePaint = Paint()
      ..color = Colors.cyan
      ..style = PaintingStyle.fill;

    // Draw vertical walls
    canvas.drawLine(
      Offset(leftWallX, 0),
      Offset(leftWallX, size.height),
      activeLine == 'leftWall' ? activePaint : linePaint,
    );
    canvas.drawLine(
      Offset(rightWallX, 0),
      Offset(rightWallX, size.height),
      activeLine == 'rightWall' ? activePaint : linePaint,
    );

    // Draw horizontal limits
    canvas.drawLine(
      Offset(0, topLimitY),
      Offset(size.width, topLimitY),
      activeLine == 'topLimit' ? activePaint : linePaint,
    );
    canvas.drawLine(
      Offset(0, bottomLimitY),
      Offset(size.width, bottomLimitY),
      activeLine == 'bottomLimit' ? activePaint : linePaint,
    );

    // Draw meniscus curve (Bezier curve)
    final curvePath = Path();
    final startX = leftWallX;
    final endX = rightWallX;
    final midX = (startX + endX) / 2;
    final controlY = interfaceY + (curveFactor * 50); // Adjust curve height

    curvePath.moveTo(startX, interfaceY);
    curvePath.quadraticBezierTo(midX, controlY, endX, interfaceY);

    canvas.drawPath(
      curvePath,
      activeLine == 'interface' ? activePaint : linePaint,
    );

    // Draw handles
    _drawHandle(canvas, Offset(leftWallX, size.height / 2), handlePaint);
    _drawHandle(canvas, Offset(rightWallX, size.height / 2), handlePaint);
    _drawHandle(canvas, Offset(size.width / 2, topLimitY), handlePaint);
    _drawHandle(canvas, Offset(size.width / 2, bottomLimitY), handlePaint);
    _drawHandle(canvas, Offset(midX, interfaceY), handlePaint);
  }

  void _drawHandle(Canvas canvas, Offset position, Paint paint) {
    canvas.drawCircle(position, 8, paint);
    canvas.drawCircle(
      position,
      8,
      Paint()
        ..color = Colors.black
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant MeasurementOverlayPainter oldDelegate) => true;
}
