// lib/screens/smart_camera_screen.dart
import 'dart:async';
import 'dart:io'; // ADD THIS LINE
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:provider/provider.dart';
import '../providers/analysis_provider.dart';
import '../widgets/level_bubble.dart';
import 'measurement_screen.dart';

class SmartCameraScreen extends StatefulWidget {
  final CameraDescription camera;

  const SmartCameraScreen({Key? key, required this.camera}) : super(key: key);

  @override
  State<SmartCameraScreen> createState() => _SmartCameraScreenState();
}

class _SmartCameraScreenState extends State<SmartCameraScreen> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;

  double _tiltX = 0.0;
  double _tiltY = 0.0;
  bool _isLevel = false;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _startAccelerometerListening();
  }

  void _initializeCamera() {
    _controller = CameraController(
      widget.camera,
      ResolutionPreset.high,
      enableAudio: false,
    );
    _initializeControllerFuture = _controller.initialize();
  }

  void _startAccelerometerListening() {
    _accelerometerSubscription = accelerometerEvents.listen((
      AccelerometerEvent event,
    ) {
      setState(() {
        _tiltX = event.x;
        _tiltY = event.y;
        // Check if phone is vertical (upright position)
        // When phone is vertical, X and Y should be near 0
        _isLevel = _tiltX.abs() < 0.8 && _tiltY.abs() < 0.8;
      });
    });
  }

  Future<void> _captureImage() async {
    if (!_isLevel || _isCapturing) return;
    setState(() => _isCapturing = true);

    try {
      await _initializeControllerFuture;
      final image = await _controller.takePicture();

      if (!mounted) return;

      final provider = Provider.of<AnalysisProvider>(context, listen: false);
      provider.setImage(File(image.path));

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => MeasurementScreen(imagePath: image.path),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error capturing image: $e')));
    } finally {
      setState(() => _isCapturing = false);
    }
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return Stack(
              fit: StackFit.expand,
              children: [
                // Camera Preview
                CameraPreview(_controller),
                // 3x3 Grid Overlay
                CustomPaint(painter: GridPainter(), child: Container()),
                // Top status bar
                Positioned(
                  top: MediaQuery.of(context).padding.top + 20,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      Text(
                        _isLevel ? 'READY TO CAPTURE' : 'LEVEL YOUR DEVICE',
                        style: TextStyle(
                          color: _isLevel ? Colors.green : Colors.orange,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(blurRadius: 10, color: Colors.black),
                          ],
                        ),
                      ),
                      SizedBox(height: 20),
                      LevelBubble(
                        tiltX: _tiltX,
                        tiltY: _tiltY,
                        isLevel: _isLevel,
                      ),
                    ],
                  ),
                ),
                // Capture Button
                Positioned(
                  bottom: 40,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      onTap: _captureImage,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isLevel
                              ? Colors.white
                              : Colors.grey.withOpacity(0.5),
                          border: Border.all(
                            color: _isLevel ? Colors.green : Colors.red,
                            width: 5,
                          ),
                        ),
                        child: _isCapturing
                            ? Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  color: Colors.green,
                                  strokeWidth: 3,
                                ),
                              )
                            : Icon(
                                Icons.camera_alt,
                                size: 40,
                                color: _isLevel ? Colors.black : Colors.grey,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          } else {
            return Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }
}

// Grid Painter for 3x3 overlay
class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..strokeWidth = 1.0;

    // Vertical lines
    for (int i = 1; i < 3; i++) {
      final x = size.width * i / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // Horizontal lines
    for (int i = 1; i < 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
